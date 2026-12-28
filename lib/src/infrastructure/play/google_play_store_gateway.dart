import 'package:meta/meta.dart';
import 'package:storeship/src/domain/entities/play_image_type.dart';
import 'package:storeship/src/domain/entities/release_spec.dart';
import 'package:storeship/src/domain/entities/release_track_status.dart';
import 'package:storeship/src/domain/entities/store_listing.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';
import 'package:storeship/src/domain/ports/store_listing_gateway.dart';
import 'package:storeship/src/domain/ports/store_media_gateway.dart';
import 'package:storeship/src/domain/ports/store_release_gateway.dart';
import 'package:storeship/src/domain/ports/store_session.dart';
import 'package:storeship/src/domain/value_objects/locale_code.dart';
import 'package:storeship/src/domain/value_objects/rollout_fraction.dart';
import 'package:storeship/src/infrastructure/play/google_play_publisher_client.dart';

/// Active Google Play edit session handle.
@immutable
final class GooglePlaySession implements StoreSession {
  /// Creates a [GooglePlaySession].
  const GooglePlaySession({required this.id, required this.packageName});

  @override
  final String id;

  @override
  final String packageName;
}

/// Google Play Console implementation of `storeship` session, listing, media, and release ports.
final class GooglePlayStoreGateway
    implements StoreSessionManager, StoreListingGateway, StoreMediaGateway, StoreReleaseGateway {
  /// Creates a [GooglePlayStoreGateway] backed by [client].
  const GooglePlayStoreGateway({required GooglePlayPublisherClient client}) : _client = client;

  final GooglePlayPublisherClient _client;

  @override
  Future<StoreSession> createSession(String packageName) async {
    _assertPackageMatches(packageName);
    final editId = await _client.createEdit();
    return GooglePlaySession(id: editId, packageName: packageName);
  }

  @override
  Future<void> commitSession(StoreSession session, {bool changesNotSentForReview = false}) async {
    _assertPackageMatches(session.packageName);
    await _client.commitEdit(session.id, changesNotSentForReview: changesNotSentForReview);
  }

  @override
  Future<void> deleteSession(StoreSession session) async {
    _assertPackageMatches(session.packageName);
    await _client.deleteEdit(session.id);
  }

  @override
  Future<List<StoreListing>> getListings(StoreSession session) async {
    _assertPackageMatches(session.packageName);
    final listings = await _client.getListings(session.id);
    final result = <StoreListing>[];

    for (final listing in listings) {
      final language = listing.language;
      if (language == null || language.trim().isEmpty) continue;
      result.add(
        StoreListing(
          locale: LocaleCode(language),
          title: listing.title ?? '',
          shortDescription: listing.shortDescription ?? '',
          fullDescription: listing.fullDescription ?? '',
        ),
      );
    }

    return List<StoreListing>.unmodifiable(result);
  }

  @override
  Future<void> updateListing(StoreSession session, StoreListing listing) async {
    _assertPackageMatches(session.packageName);
    await _client.updateListing(
      editId: session.id,
      language: listing.locale.value,
      title: listing.title,
      shortDescription: listing.shortDescription,
      fullDescription: listing.fullDescription,
    );
  }

  @override
  Future<void> deleteAllImages(
    StoreSession session, {
    required LocaleCode locale,
    required PlayImageType imageType,
  }) async {
    _assertPackageMatches(session.packageName);
    await _client.deleteAllImages(
      editId: session.id,
      language: locale.value,
      imageType: imageType.apiName,
    );
  }

  @override
  Future<void> uploadImage(
    StoreSession session, {
    required LocaleCode locale,
    required PlayImageType imageType,
    required String filePath,
  }) async {
    _assertPackageMatches(session.packageName);
    await _client.uploadImage(
      editId: session.id,
      language: locale.value,
      imageType: imageType.apiName,
      filePath: filePath,
    );
  }

  @override
  Future<List<ReleaseTrackStatus>> getTracks(StoreSession session) async {
    _assertPackageMatches(session.packageName);
    final tracks = await _client.getTracks(session.id);
    return tracks
        .map(
          (track) => ReleaseTrackStatus(
            track: track.track ?? 'unknown',
            releases: (track.releases ?? const [])
                .map(
                  (release) => TrackReleaseInfo(
                    name: release.name,
                    status: release.status ?? 'unknown',
                    versionCodes: (release.versionCodes ?? const [])
                        .map(int.tryParse)
                        .whereType<int>()
                        .toList(growable: false),
                    userFraction: release.userFraction,
                  ),
                )
                .toList(growable: false),
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<int> uploadBundle(StoreSession session, String aabPath) async {
    _assertPackageMatches(session.packageName);
    final bundle = await _client.uploadBundle(editId: session.id, aabPath: aabPath);
    final versionCode = bundle.versionCode;
    if (versionCode == null) {
      throw const StoreshipApiException('Google Play API did not return a bundle versionCode.');
    }
    return versionCode;
  }

  @override
  Future<void> uploadDeobfuscationFile(
    StoreSession session, {
    required int versionCode,
    required String mappingPath,
  }) async {
    _assertPackageMatches(session.packageName);
    await _client.uploadDeobfuscationFile(
      editId: session.id,
      versionCode: versionCode,
      mappingPath: mappingPath,
    );
  }

  @override
  Future<void> updateTrack(
    StoreSession session, {
    required String trackName,
    required List<int> versionCodes,
    required ReleaseStatus status,
    RolloutFraction? rollout,
    String? releaseName,
    Map<String, String> releaseNotesByLocale = const {},
  }) async {
    _assertPackageMatches(session.packageName);
    await _client.updateTrack(
      editId: session.id,
      trackName: trackName,
      versionCodes: versionCodes,
      status: status.apiName,
      userFraction: rollout?.value,
      releaseName: releaseName,
      releaseNotesByLocale: releaseNotesByLocale,
    );
  }

  void _assertPackageMatches(String packageName) {
    if (packageName != _client.packageName) {
      throw StoreshipConfigException(
        'Session package "$packageName" does not match client package "${_client.packageName}".',
      );
    }
  }
}
