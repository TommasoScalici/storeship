import 'package:meta/meta.dart';
import 'package:storeship/src/application/validate_assets_use_case.dart';
import 'package:storeship/src/domain/entities/play_image_type.dart';
import 'package:storeship/src/domain/entities/store_listing.dart';
import 'package:storeship/src/domain/entities/storeship_config.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';
import 'package:storeship/src/domain/ports/distribution_reader.dart';
import 'package:storeship/src/domain/ports/store_listing_gateway.dart';
import 'package:storeship/src/domain/ports/store_media_gateway.dart';
import 'package:storeship/src/domain/ports/store_session.dart';
import 'package:storeship/src/domain/value_objects/locale_code.dart';

/// Result of synchronizing store listings and/or graphic assets.
@immutable
final class SyncMetadataResult {
  /// Creates a [SyncMetadataResult].
  const SyncMetadataResult({
    required this.packageName,
    required this.syncedListings,
    required this.uploadedImagesCount,
    required this.uploadedImageTypesByLocale,
    required this.dryRun,
    required this.committed,
  });

  /// Target package name / application ID.
  final String packageName;

  /// Locales whose text listings were synchronized (or planned in dry-run).
  final List<LocaleCode> syncedListings;

  /// Total number of image files uploaded (or planned in dry-run).
  final int uploadedImagesCount;

  /// Uploaded image types keyed by locale code.
  final Map<LocaleCode, List<PlayImageType>> uploadedImageTypesByLocale;

  /// Whether this run was simulated without mutating remote state.
  final bool dryRun;

  /// Whether the remote edit session was committed.
  final bool committed;
}

/// Validates and atomically synchronizes store text listings and graphics to Google Play.
final class SyncMetadataUseCase {
  /// Creates a [SyncMetadataUseCase].
  const SyncMetadataUseCase({
    required StoreSessionManager sessionManager,
    required StoreListingGateway listingGateway,
    required StoreMediaGateway mediaGateway,
    required DistributionReader distributionReader,
    required ValidateAssetsUseCase validateAssetsUseCase,
  }) : _sessionManager = sessionManager,
       _listingGateway = listingGateway,
       _mediaGateway = mediaGateway,
       _distributionReader = distributionReader,
       _validateAssetsUseCase = validateAssetsUseCase;

  final StoreSessionManager _sessionManager;
  final StoreListingGateway _listingGateway;
  final StoreMediaGateway _mediaGateway;
  final DistributionReader _distributionReader;
  final ValidateAssetsUseCase _validateAssetsUseCase;

  /// Synchronizes listings and/or graphics for [config] in a single atomic session.
  Future<SyncMetadataResult> execute(
    StoreshipConfig config, {
    bool syncListings = true,
    bool syncImages = true,
    bool dryRun = false,
    bool changesNotSentForReview = false,
    List<LocaleCode>? localesFilter,
  }) async {
    final play = config.play;
    if (play == null) {
      throw const StoreshipConfigException(
        'No "play" target configuration found in storeship.yaml.',
      );
    }
    if (!syncListings && !syncImages) {
      throw const StoreshipConfigException(
        'At least one of syncListings or syncImages must be enabled.',
      );
    }

    final report = _validateAssetsUseCase.execute(
      config,
      metadataOnly: !syncImages,
      localesFilter: localesFilter,
    );
    if (!report.isValid) {
      throw StoreshipValidationException(report);
    }

    final targetLocales = localesFilter ?? config.locales;
    final plannedListings = <StoreListing>[];
    final plannedImages = <({LocaleCode locale, PlayImageType imageType, List<String> files})>[];

    for (final locale in targetLocales) {
      if (syncListings) {
        plannedListings.add(_readListing(play, locale));
      }
      if (syncImages) {
        plannedImages.addAll(_planLocaleImages(play, locale));
      }
    }

    final imageTypesByLocale = <LocaleCode, List<PlayImageType>>{};
    var totalImages = 0;
    for (final item in plannedImages) {
      imageTypesByLocale.putIfAbsent(item.locale, () => []).add(item.imageType);
      totalImages += item.files.length;
    }

    if (dryRun) {
      return SyncMetadataResult(
        packageName: play.packageName,
        syncedListings: plannedListings.map((l) => l.locale).toList(growable: false),
        uploadedImagesCount: totalImages,
        uploadedImageTypesByLocale: imageTypesByLocale.map(
          (key, value) => MapEntry(key, List<PlayImageType>.unmodifiable(value)),
        ),
        dryRun: true,
        committed: false,
      );
    }

    final session = await _sessionManager.createSession(play.packageName);
    try {
      for (final listing in plannedListings) {
        await _listingGateway.updateListing(session, listing);
      }

      for (final item in plannedImages) {
        await _mediaGateway.deleteAllImages(
          session,
          locale: item.locale,
          imageType: item.imageType,
        );
        for (final filePath in item.files) {
          await _mediaGateway.uploadImage(
            session,
            locale: item.locale,
            imageType: item.imageType,
            filePath: filePath,
          );
        }
      }

      await _sessionManager.commitSession(
        session,
        changesNotSentForReview: changesNotSentForReview,
      );
    } on Object {
      try {
        await _sessionManager.deleteSession(session);
      } on Object {
        // Preserve original exception when rollback delete fails.
      }
      rethrow;
    }

    return SyncMetadataResult(
      packageName: play.packageName,
      syncedListings: plannedListings.map((l) => l.locale).toList(growable: false),
      uploadedImagesCount: totalImages,
      uploadedImageTypesByLocale: imageTypesByLocale.map(
        (key, value) => MapEntry(key, List<PlayImageType>.unmodifiable(value)),
      ),
      dryRun: false,
      committed: true,
    );
  }

  StoreListing _readListing(PlayTargetConfig play, LocaleCode locale) {
    final title = _distributionReader.readTextFile(play.distributionDir, locale, 'title.txt')!;
    final shortDesc = _distributionReader.readTextFile(
      play.distributionDir,
      locale,
      'short_description.txt',
    )!;
    final fullDesc = _distributionReader.readTextFile(
      play.distributionDir,
      locale,
      'full_description.txt',
    )!;

    return StoreListing(
      locale: locale,
      title: title.trim(),
      shortDescription: shortDesc.trim(),
      fullDescription: fullDesc.trim(),
    );
  }

  List<({LocaleCode locale, PlayImageType imageType, List<String> files})> _planLocaleImages(
    PlayTargetConfig play,
    LocaleCode locale,
  ) {
    final items = <({LocaleCode locale, PlayImageType imageType, List<String> files})>[];

    final icon = play.assets.icon;
    if (icon != null) {
      final path = _distributionReader.resolveSingleAssetPath(
        playConfig: play,
        locale: locale,
        imageType: PlayImageType.icon,
        assetConfig: icon,
      );
      if (_distributionReader.fileExists(path)) {
        items.add((locale: locale, imageType: PlayImageType.icon, files: [path]));
      }
    }

    final featureGraphic = play.assets.featureGraphic;
    if (featureGraphic != null) {
      final path = _distributionReader.resolveSingleAssetPath(
        playConfig: play,
        locale: locale,
        imageType: PlayImageType.featureGraphic,
        assetConfig: featureGraphic,
      );
      if (_distributionReader.fileExists(path)) {
        items.add((locale: locale, imageType: PlayImageType.featureGraphic, files: [path]));
      }
    }

    for (final screenshotConfig in play.assets.screenshots.values) {
      final entries = _distributionReader.listScreenshots(
        playConfig: play,
        locale: locale,
        screenshotConfig: screenshotConfig,
      );
      if (entries == null || entries.isEmpty) continue;
      items.add((
        locale: locale,
        imageType: screenshotConfig.imageType,
        files: entries.map((entry) => entry.path).toList(growable: false),
      ));
    }

    return items;
  }
}
