import 'package:storeship/src/domain/entities/storeship_config.dart';
import 'package:storeship/src/domain/entities/validation_report.dart';
import 'package:storeship/src/domain/policies/release_notes_validator.dart';
import 'package:storeship/src/domain/ports/distribution_reader.dart';
import 'package:storeship/src/domain/ports/pubspec_version_reader.dart';
import 'package:storeship/src/domain/value_objects/locale_code.dart';

/// Validates Google Play `whatsnew-<locale>` release notes files offline.
final class ValidateReleaseNotesUseCase {
  /// Creates a [ValidateReleaseNotesUseCase].
  const ValidateReleaseNotesUseCase({
    required DistributionReader distributionReader,
    required PubspecVersionReader versionReader,
    ReleaseNotesValidator validator = const ReleaseNotesValidator(),
  }) : _distributionReader = distributionReader,
       _versionReader = versionReader,
       _validator = validator;

  final DistributionReader _distributionReader;
  final PubspecVersionReader _versionReader;
  final ReleaseNotesValidator _validator;

  /// Validates release notes for [config].
  ///
  /// When [expectedVersion] is omitted and `play.whatsNewHeaderTemplate` is
  /// configured, the canonical `versionName` is read from the first module's
  /// `pubspec.yaml`.
  ValidationReport execute(
    StoreshipConfig config, {
    List<LocaleCode>? localesFilter,
    String? expectedVersion,
  }) {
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

    final whatsNewDir = play.whatsNewDir;
    if (whatsNewDir == null) {
      return ValidationReport(const [
        ValidationIssue(
          severity: ValidationSeverity.info,
          code: 'whatsnew_not_configured',
          message: 'No "whatsnew_dir" configured; skipping release notes validation.',
        ),
      ]);
    }

    var resolvedVersion = expectedVersion;
    if (resolvedVersion == null && play.whatsNewHeaderTemplate != null && play.modules.isNotEmpty) {
      final firstModule = play.modules.values.first;
      resolvedVersion = _versionReader.readVersion(firstModule.pubspecPath).versionName;
    }

    final targetLocales = localesFilter ?? config.locales;
    final issues = <ValidationIssue>[];

    for (final locale in targetLocales) {
      final filePath = _distributionReader.resolveWhatsNewFilePath(whatsNewDir, locale);
      final content = _distributionReader.readWhatsNewFile(whatsNewDir, locale);
      if (content == null) {
        issues.add(
          ValidationIssue(
            severity: ValidationSeverity.error,
            code: 'missing_whatsnew_file',
            message: 'Missing whatsnew-${locale.value} file.',
            scope: locale.value,
            path: filePath,
          ),
        );
        continue;
      }

      final report = _validator.validate(
        content: content,
        locale: locale.value,
        path: filePath,
        headerTemplate: play.whatsNewHeaderTemplate,
        expectedVersion: resolvedVersion,
      );
      issues.addAll(report.issues);
    }

    return ValidationReport(issues);
  }
}
