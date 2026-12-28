import 'package:storeship/src/domain/entities/store_listing.dart';
import 'package:storeship/src/domain/entities/validation_report.dart';
import 'package:storeship/src/domain/policies/play_store_limits.dart';

/// Validates Play Store listing text fields against character limits.
final class TextMetadataValidator {
  /// Creates a [TextMetadataValidator].
  const TextMetadataValidator();

  /// Validates all fields of [listing], optionally attaching [filePaths] per field key.
  ValidationReport validateListing(
    StoreListing listing, {
    Map<String, String> filePaths = const {},
  }) {
    final issues = <ValidationIssue>[
      ..._validateField(
        fieldName: 'title.txt',
        content: listing.title,
        maxLength: PlayStoreLimits.maxTitleChars,
        scope: listing.locale.value,
        path: filePaths['title.txt'],
      ),
      ..._validateField(
        fieldName: 'short_description.txt',
        content: listing.shortDescription,
        maxLength: PlayStoreLimits.maxShortDescriptionChars,
        scope: listing.locale.value,
        path: filePaths['short_description.txt'],
      ),
      ..._validateField(
        fieldName: 'full_description.txt',
        content: listing.fullDescription,
        maxLength: PlayStoreLimits.maxFullDescriptionChars,
        scope: listing.locale.value,
        path: filePaths['full_description.txt'],
      ),
    ];

    return ValidationReport(issues);
  }

  /// Validates a single text [content] field named [fieldName] against [maxLength].
  ValidationReport validateField({
    required String fieldName,
    required String content,
    required int maxLength,
    String? scope,
    String? path,
  }) => ValidationReport(
    _validateField(
      fieldName: fieldName,
      content: content,
      maxLength: maxLength,
      scope: scope,
      path: path,
    ),
  );

  List<ValidationIssue> _validateField({
    required String fieldName,
    required String content,
    required int maxLength,
    String? scope,
    String? path,
  }) {
    final trimmed = content.trim();
    final charCount = PlayStoreLimits.countCharacters(trimmed);

    if (charCount == 0) {
      return [
        ValidationIssue(
          severity: ValidationSeverity.error,
          code: 'text_empty',
          message: '$fieldName is empty.',
          scope: scope,
          path: path,
        ),
      ];
    }

    if (charCount > maxLength) {
      return [
        ValidationIssue(
          severity: ValidationSeverity.error,
          code: 'text_exceeded',
          message: '$fieldName has $charCount chars (limit: $maxLength).',
          scope: scope,
          path: path,
        ),
      ];
    }

    return const [];
  }
}
