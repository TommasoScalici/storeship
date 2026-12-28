import 'package:meta/meta.dart';
import 'package:storeship/src/domain/value_objects/semantic_version.dart';

/// Version metadata resolved from a module's `pubspec.yaml`.
@immutable
final class ModuleVersionInfo {
  /// Creates a [ModuleVersionInfo].
  const ModuleVersionInfo({
    required this.moduleName,
    required this.packageName,
    required this.pubspecPath,
    required this.version,
  });

  /// Logical module identifier (for example `mobile` or `wearable`).
  final String moduleName;

  /// Target store `packageName` / `applicationId`.
  final String packageName;

  /// Path to the module's `pubspec.yaml`.
  final String pubspecPath;

  /// Parsed semantic version and optional build number.
  final SemanticVersion version;
}
