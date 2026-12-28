import 'package:storeship/src/domain/entities/validation_report.dart';
import 'package:storeship/src/domain/policies/play_store_limits.dart';

/// Validates Google Play `whatsnew` release notes against length and header policies.
final class ReleaseNotesValidator {
  /// Creates a [ReleaseNotesValidator].
  const ReleaseNotesValidator();

  /// Validates [content] for [locale].
  ///
  /// When both [headerTemplate] and [expectedVersion] are non-null, verifies
  /// that the first non-empty line equals [headerTemplate] with `{version}`
  /// replaced by [expectedVersion].
  ValidationReport validate({
    required String content,
    required String locale,
    String? path,
    String? headerTemplate,
    String? expectedVersion,
  }) {
    final issues = <ValidationIssue>[];
    final charCount = PlayStoreLimits.countCharacters(content);

    if (charCount == 0 || content.trim().isEmpty) {
      issues.add(
        ValidationIssue(
          severity: ValidationSeverity.error,
          code: 'whatsnew_empty',
          message: 'Release notes for $locale are empty.',
          scope: locale,
          path: path,
        ),
      );
      return ValidationReport(issues);
    }

    if (headerTemplate != null && expectedVersion != null) {
      final expectedHeader = headerTemplate.replaceAll('{version}', expectedVersion).trim();
      final firstNonEmptyLine = content
          .split('\n')
          .map((line) => line.trim())
          .firstWhere((line) => line.isNotEmpty, orElse: () => '');

      if (firstNonEmptyLine != expectedHeader) {
        issues.add(
          ValidationIssue(
            severity: ValidationSeverity.error,
            code: 'whatsnew_version_mismatch',
            message:
                'First line "$firstNonEmptyLine" does not match expected header "$expectedHeader".',
            scope: locale,
            path: path,
          ),
        );
      }
    }

    if (charCount > PlayStoreLimits.maxWhatsNewChars) {
      issues.add(
        ValidationIssue(
          severity: ValidationSeverity.error,
          code: 'whatsnew_exceeded',
          message:
              'Release notes for $locale have $charCount chars '
              '(limit: ${PlayStoreLimits.maxWhatsNewChars}).',
          scope: locale,
          path: path,
        ),
      );
    } else if (charCount > PlayStoreLimits.whatsNewWarningThreshold) {
      issues.add(
        ValidationIssue(
          severity: ValidationSeverity.warning,
          code: 'whatsnew_approaching_limit',
          message:
              'Release notes for $locale have $charCount/${PlayStoreLimits.maxWhatsNewChars} chars '
              '(approaching limit).',
          scope: locale,
          path: path,
        ),
      );
    }

    return ValidationReport(issues);
  }
}
