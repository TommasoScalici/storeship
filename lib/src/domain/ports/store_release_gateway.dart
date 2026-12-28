import 'package:storeship/src/domain/entities/release_spec.dart';
import 'package:storeship/src/domain/entities/release_track_status.dart';
import 'package:storeship/src/domain/ports/store_session.dart';
import 'package:storeship/src/domain/value_objects/rollout_fraction.dart';

/// Port for inspecting release tracks, uploading bundles, and publishing releases.
abstract interface class StoreReleaseGateway {
  /// Fetches all release tracks within [session].
  Future<List<ReleaseTrackStatus>> getTracks(StoreSession session);

  /// Uploads an Android App Bundle at [aabPath] and returns its assigned `versionCode`.
  Future<int> uploadBundle(StoreSession session, String aabPath);

  /// Uploads a ProGuard/R8 deobfuscation mapping file for [versionCode].
  Future<void> uploadDeobfuscationFile(
    StoreSession session, {
    required int versionCode,
    required String mappingPath,
  });

  /// Updates [trackName] with [versionCodes], [status], optional [rollout],
  /// [releaseName], and [releaseNotesByLocale].
  Future<void> updateTrack(
    StoreSession session, {
    required String trackName,
    required List<int> versionCodes,
    required ReleaseStatus status,
    RolloutFraction? rollout,
    String? releaseName,
    Map<String, String> releaseNotesByLocale = const {},
  });
}
