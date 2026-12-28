import 'package:storeship/src/domain/entities/module_version_info.dart';
import 'package:storeship/src/domain/entities/storeship_config.dart';
import 'package:storeship/src/domain/entities/validation_report.dart';
import 'package:storeship/src/domain/policies/version_collision_validator.dart';
import 'package:storeship/src/domain/ports/pubspec_version_reader.dart';

/// Validates semantic versions and `versionCode` uniqueness across configured modules.
final class CheckVersionUseCase {
  /// Creates a [CheckVersionUseCase].
  const CheckVersionUseCase({
    required PubspecVersionReader versionReader,
    VersionCollisionValidator validator = const VersionCollisionValidator(),
  }) : _versionReader = versionReader,
       _validator = validator;

  final PubspecVersionReader _versionReader;
  final VersionCollisionValidator _validator;

  /// Reads versions from all configured modules in [config] and validates consistency.
  ValidationReport execute(StoreshipConfig config) {
    final play = config.play;
    if (play == null) {
      return ValidationReport(const [
        ValidationIssue(
          severity: ValidationSeverity.error,
          code: 'missing_play_target',
          message: 'No "play" target configuration found in storeship.yaml.',
        ),
      ]);
    }

    if (play.modules.isEmpty) {
      return ValidationReport(const [
        ValidationIssue(
          severity: ValidationSeverity.info,
          code: 'no_modules_configured',
          message: 'No modules configured under "play.modules"; skipping version check.',
        ),
      ]);
    }

    final modules = play.modules.values
        .map(
          (module) => ModuleVersionInfo(
            moduleName: module.name,
            packageName: play.packageName,
            pubspecPath: module.pubspecPath,
            version: _versionReader.readVersion(module.pubspecPath),
          ),
        )
        .toList(growable: false);

    return _validator.validate(modules, requireAlignedVersionName: play.requireAlignedVersionName);
  }
}
