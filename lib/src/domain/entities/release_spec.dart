import 'package:meta/meta.dart';
import 'package:storeship/src/domain/value_objects/rollout_fraction.dart';

/// Google Play track release lifecycle status.
enum ReleaseStatus {
  /// Release is live to all users on the track.
  completed('completed'),

  /// Release is saved as a draft and not yet published.
  draft('draft'),

  /// Staged rollout has been halted.
  halted('halted'),

  /// Staged rollout is actively in progress.
  inProgress('inProgress');

  const ReleaseStatus(this.apiName);

  /// Canonical Google Play API status value.
  final String apiName;
}

/// Specification describing a binary deployment operation.
@immutable
final class ReleaseSpec {
  /// Creates a [ReleaseSpec].
  const ReleaseSpec({
    required this.track,
    this.moduleNames = const [],
    this.rollout = RolloutFraction.full,
    this.isDraft = false,
    this.changesNotSentForReview = false,
    this.dryRun = false,
  });

  /// Base track name (`internal`, `alpha`, `beta`, `production`).
  final String track;

  /// Selected module names to deploy; empty means all configured modules.
  final List<String> moduleNames;

  /// Staged rollout fraction (`1.0` for full rollout).
  final RolloutFraction rollout;

  /// Whether to upload the release in `draft` status.
  final bool isDraft;

  /// Whether to pass `changesNotSentForReview` when committing the edit.
  final bool changesNotSentForReview;

  /// Whether to simulate the deployment without committing remote changes.
  final bool dryRun;
}
