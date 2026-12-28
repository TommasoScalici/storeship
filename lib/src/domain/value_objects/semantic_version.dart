import 'package:meta/meta.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';

/// Semantic version (`X.Y.Z`) with an optional positive build number (`+N`).
@immutable
final class SemanticVersion implements Comparable<SemanticVersion> {
  /// Creates a [SemanticVersion] with non-negative [major], [minor], [patch], and optional [buildNumber].
  SemanticVersion({
    required this.major,
    required this.minor,
    required this.patch,
    this.buildNumber,
  }) {
    if (major < 0 || minor < 0 || patch < 0) {
      throw const StoreshipFormatException('Semantic version numbers must be non-negative.');
    }
    if (buildNumber != null && buildNumber! <= 0) {
      throw const StoreshipFormatException('Build number (+N) must be greater than zero.');
    }
  }

  /// Parses [input] in the form `X.Y.Z` or `X.Y.Z+N`.
  ///
  /// Throws a [StoreshipFormatException] if [input] is not a valid version string.
  factory SemanticVersion.parse(String input) {
    final parsed = tryParse(input);
    if (parsed == null) {
      throw StoreshipFormatException(
        'Invalid semantic version "$input". Expected X.Y.Z or X.Y.Z+N.',
      );
    }
    return parsed;
  }

  static final RegExp _pattern = RegExp(r'^([0-9]+)\.([0-9]+)\.([0-9]+)(?:\+([1-9][0-9]*))?$');

  /// Parses [input] in the form `X.Y.Z` or `X.Y.Z+N`, returning `null` if invalid.
  static SemanticVersion? tryParse(String input) {
    final normalized = input.trim();
    final match = _pattern.firstMatch(normalized);
    if (match == null) return null;

    final major = int.tryParse(match.group(1)!);
    final minor = int.tryParse(match.group(2)!);
    final patch = int.tryParse(match.group(3)!);
    final rawBuild = match.group(4);
    final buildNumber = rawBuild == null ? null : int.tryParse(rawBuild);

    if (major == null || minor == null || patch == null) return null;
    if (rawBuild != null && buildNumber == null) return null;

    return SemanticVersion(major: major, minor: minor, patch: patch, buildNumber: buildNumber);
  }

  /// Major version component.
  final int major;

  /// Minor version component.
  final int minor;

  /// Patch version component.
  final int patch;

  /// Optional Android `versionCode` or build number (`+N`).
  final int? buildNumber;

  /// Canonical `X.Y.Z` version name without the build number suffix.
  String get versionName => '$major.$minor.$patch';

  /// Whether an explicit positive [buildNumber] is present.
  bool get hasExplicitBuildNumber => buildNumber != null && buildNumber! > 0;

  @override
  int compareTo(SemanticVersion other) {
    final majorCmp = major.compareTo(other.major);
    if (majorCmp != 0) return majorCmp;
    final minorCmp = minor.compareTo(other.minor);
    if (minorCmp != 0) return minorCmp;
    final patchCmp = patch.compareTo(other.patch);
    if (patchCmp != 0) return patchCmp;
    return (buildNumber ?? 0).compareTo(other.buildNumber ?? 0);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SemanticVersion &&
          other.major == major &&
          other.minor == minor &&
          other.patch == patch &&
          other.buildNumber == buildNumber);

  @override
  int get hashCode => Object.hash(major, minor, patch, buildNumber);

  @override
  String toString() => buildNumber == null ? versionName : '$versionName+$buildNumber';
}
