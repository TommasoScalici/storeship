import 'package:storeship/src/domain/entities/module_version_info.dart';
import 'package:storeship/src/domain/entities/validation_report.dart';

/// Validates version consistency and `versionCode` uniqueness across modules.
final class VersionCollisionValidator {
  /// Creates a [VersionCollisionValidator].
  const VersionCollisionValidator();

  /// Validates [modules], checking explicit build numbers, `versionCode` collisions,
  /// and optionally aligned `versionName` values per `packageName`.
  ValidationReport validate(
    List<ModuleVersionInfo> modules, {
    bool requireAlignedVersionName = true,
  }) {
    final issues = <ValidationIssue>[];
    final byPackage = <String, List<ModuleVersionInfo>>{};

    for (final module in modules) {
      byPackage.putIfAbsent(module.packageName, () => []).add(module);
      if (!module.version.hasExplicitBuildNumber) {
        issues.add(
          ValidationIssue(
            severity: ValidationSeverity.error,
            code: 'missing_build_number',
            message:
                'Module "${module.moduleName}" (${module.version}) must declare an explicit '
                '+buildNumber.',
            scope: module.moduleName,
            path: module.pubspecPath,
          ),
        );
      }
    }

    for (final entry in byPackage.entries) {
      final packageName = entry.key;
      final group = entry.value;
      if (group.length < 2) continue;

      final seenCodes = <int, ModuleVersionInfo>{};
      for (final module in group) {
        final code = module.version.buildNumber;
        if (code == null) continue;
        final existing = seenCodes[code];
        if (existing != null) {
          issues.add(
            ValidationIssue(
              severity: ValidationSeverity.error,
              code: 'duplicate_version_code',
              message:
                  'Modules "${existing.moduleName}" and "${module.moduleName}" share '
                  'versionCode +$code for package "$packageName".',
              scope: module.moduleName,
              path: module.pubspecPath,
            ),
          );
        } else {
          seenCodes[code] = module;
        }
      }

      if (requireAlignedVersionName) {
        final expectedVersionName = group.first.version.versionName;
        for (final module in group.skip(1)) {
          if (module.version.versionName != expectedVersionName) {
            issues.add(
              ValidationIssue(
                severity: ValidationSeverity.error,
                code: 'version_name_mismatch',
                message:
                    'Module "${module.moduleName}" has versionName ${module.version.versionName}, '
                    'expected $expectedVersionName to match "${group.first.moduleName}".',
                scope: module.moduleName,
                path: module.pubspecPath,
              ),
            );
          }
        }
      }
    }

    return ValidationReport(issues);
  }
}
