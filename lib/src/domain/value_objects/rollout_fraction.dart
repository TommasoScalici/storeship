import 'package:meta/meta.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';

/// Staged rollout fraction in the range `(0.0, 1.0]`.
@immutable
final class RolloutFraction {
  /// Creates a [RolloutFraction] ensuring [value] is strictly greater than `0.0` and at most `1.0`.
  factory RolloutFraction(double value) {
    if (value.isNaN || value <= 0.0 || value > 1.0) {
      throw StoreshipFormatException('Rollout fraction must be in (0.0, 1.0], got $value.');
    }
    return RolloutFraction._(value);
  }

  const RolloutFraction._(this.value);

  /// Full rollout fraction (`1.0`).
  static const RolloutFraction full = RolloutFraction._(1);

  /// Numeric fraction of users receiving the release.
  final double value;

  /// Whether this rollout targets only a subset of users (`value < 1.0`).
  bool get isPartial => value < 1.0;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || (other is RolloutFraction && other.value == value);

  @override
  int get hashCode => value.hashCode;

  @override
  String toString() => value.toString();
}
