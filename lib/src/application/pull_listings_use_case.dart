import 'package:meta/meta.dart';
import 'package:storeship/src/domain/entities/storeship_config.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';
import 'package:storeship/src/domain/ports/distribution_writer.dart';
import 'package:storeship/src/domain/ports/store_listing_gateway.dart';
import 'package:storeship/src/domain/ports/store_session.dart';
import 'package:storeship/src/domain/value_objects/locale_code.dart';

/// Result of pulling live store listings into the local distribution directory.
@immutable
final class PullListingsResult {
  /// Creates a [PullListingsResult].
  const PullListingsResult({
    required this.packageName,
    required this.pulledLocales,
    required this.skippedRemoteLocales,
  });

  /// Target package name / application ID.
  final String packageName;

  /// Locales written to disk.
  final List<LocaleCode> pulledLocales;

  /// Remote locales skipped because they did not match the requested filter.
  final List<LocaleCode> skippedRemoteLocales;
}

/// Downloads live localized store listings into `distribution_dir`.
final class PullListingsUseCase {
  /// Creates a [PullListingsUseCase].
  const PullListingsUseCase({
    required StoreSessionManager sessionManager,
    required StoreListingGateway listingGateway,
    required DistributionWriter distributionWriter,
  }) : _sessionManager = sessionManager,
       _listingGateway = listingGateway,
       _distributionWriter = distributionWriter;

  final StoreSessionManager _sessionManager;
  final StoreListingGateway _listingGateway;
  final DistributionWriter _distributionWriter;

  /// Pulls live listings for [config] and writes matching [localesFilter] entries to disk.
  Future<PullListingsResult> execute(
    StoreshipConfig config, {
    List<LocaleCode>? localesFilter,
  }) async {
    final play = config.play;
    if (play == null) {
      throw const StoreshipConfigException(
        'No "play" target configuration found in storeship.yaml.',
      );
    }

    final filterSet = localesFilter?.toSet();
    final session = await _sessionManager.createSession(play.packageName);
    final pulled = <LocaleCode>[];
    final skipped = <LocaleCode>[];

    try {
      final remoteListings = await _listingGateway.getListings(session);
      for (final listing in remoteListings) {
        if (filterSet != null && !filterSet.contains(listing.locale)) {
          skipped.add(listing.locale);
          continue;
        }
        _distributionWriter.writeListing(play.distributionDir, listing);
        pulled.add(listing.locale);
      }
    } finally {
      try {
        await _sessionManager.deleteSession(session);
      } on Object {
        // Best-effort cleanup for read-only pull session.
      }
    }

    return PullListingsResult(
      packageName: play.packageName,
      pulledLocales: List<LocaleCode>.unmodifiable(pulled),
      skippedRemoteLocales: List<LocaleCode>.unmodifiable(skipped),
    );
  }
}
