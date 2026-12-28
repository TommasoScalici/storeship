import 'package:meta/meta.dart';

/// Summary of a single release entry on a store track.
@immutable
final class TrackReleaseInfo {
  /// Creates a [TrackReleaseInfo].
  const TrackReleaseInfo({
    required this.status,
    required this.versionCodes,
    this.name,
    this.userFraction,
  });

  /// Release status (`completed`, `inProgress`, `draft`, `halted`).
  final String status;

  /// Android `versionCode` values included in this release.
  final List<int> versionCodes;

  /// Optional release name displayed in Play Console.
  final String? name;

  /// Optional staged rollout fraction if [status] is `inProgress`.
  final double? userFraction;
}

/// Current state of a single release [track] on the store.
@immutable
final class ReleaseTrackStatus {
  /// Creates a [ReleaseTrackStatus].
  const ReleaseTrackStatus({required this.track, required this.releases});

  /// Full track identifier (for example `internal` or `wear:production`).
  final String track;

  /// Active or draft releases currently on [track].
  final List<TrackReleaseInfo> releases;
}
