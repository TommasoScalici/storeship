import 'package:meta/meta.dart';

/// Configuration for a single releasable Android module (for example `mobile` or `wearable`).
@immutable
final class AppModuleConfig {
  /// Creates an [AppModuleConfig].
  const AppModuleConfig({
    required this.name,
    required this.pubspecPath,
    required this.aabPath,
    this.trackPrefix = '',
    this.mappingPath,
  });

  /// Logical module identifier in `storeship.yaml` (for example `mobile` or `wearable`).
  final String name;

  /// Path to the module's `pubspec.yaml` serving as its version SSOT.
  final String pubspecPath;

  /// Prefix prepended to release tracks (for example `wear:` for Wear OS modules).
  final String trackPrefix;

  /// Path to the compiled Android App Bundle (`.aab`).
  final String aabPath;

  /// Optional path to the ProGuard/R8 `mapping.txt` deobfuscation file.
  final String? mappingPath;

  /// Resolves the full Google Play track name for the given base [track].
  String resolveTrack(String track) => '$trackPrefix$track';
}
