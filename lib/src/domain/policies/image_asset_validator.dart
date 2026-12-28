import 'package:storeship/src/domain/entities/asset_spec.dart';
import 'package:storeship/src/domain/entities/png_image_info.dart';
import 'package:storeship/src/domain/entities/validation_report.dart';
import 'package:storeship/src/domain/ports/distribution_reader.dart';
import 'package:storeship/src/domain/value_objects/image_dimensions.dart';

/// Validates PNG store graphics and screenshot collections against configured rules.
final class ImageAssetValidator {
  /// Creates an [ImageAssetValidator].
  const ImageAssetValidator();

  /// Validates a single [imageInfo] against [expectedDimensions].
  ValidationReport validateSingleImage({
    required PngImageInfo imageInfo,
    required String assetName,
    required String scope,
    ImageDimensions? expectedDimensions,
  }) {
    if (expectedDimensions != null && imageInfo.dimensions != expectedDimensions) {
      return ValidationReport([
        ValidationIssue(
          severity: ValidationSeverity.error,
          code: 'image_dimension_mismatch',
          message: '$assetName is ${imageInfo.dimensions} (expected $expectedDimensions).',
          scope: scope,
          path: imageInfo.path,
        ),
      ]);
    }
    return ValidationReport.empty;
  }

  /// Validates a collection of [entries] against [config] for [scope].
  ValidationReport validateScreenshots({
    required ScreenshotTypeConfig config,
    required List<LocalScreenshotEntry> entries,
    required String scope,
    required String directoryPath,
  }) {
    final issues = <ValidationIssue>[];
    final typeName = config.imageType.apiName;

    if (entries.length < config.minCount) {
      issues.add(
        ValidationIssue(
          severity: ValidationSeverity.error,
          code: 'screenshots_below_minimum',
          message: '$typeName has ${entries.length} screenshot(s) (minimum: ${config.minCount}).',
          scope: scope,
          path: directoryPath,
        ),
      );
    }

    if (entries.length > config.maxCount) {
      issues.add(
        ValidationIssue(
          severity: ValidationSeverity.error,
          code: 'screenshots_above_maximum',
          message: '$typeName has ${entries.length} screenshot(s) (maximum: ${config.maxCount}).',
          scope: scope,
          path: directoryPath,
        ),
      );
    }

    final presentNames = entries.map((entry) => entry.fileName).toSet();
    for (final requiredName in config.requiredFileNames) {
      if (!presentNames.contains(requiredName)) {
        issues.add(
          ValidationIssue(
            severity: ValidationSeverity.error,
            code: 'screenshot_missing_required',
            message: 'Missing required screenshot $typeName/$requiredName.',
            scope: scope,
            path: directoryPath,
          ),
        );
      }
    }

    for (final entry in entries) {
      if (entry.formatError != null) {
        issues.add(
          ValidationIssue(
            severity: ValidationSeverity.error,
            code: 'invalid_png',
            message: 'Invalid PNG in $typeName/${entry.fileName}: ${entry.formatError}',
            scope: scope,
            path: entry.path,
          ),
        );
        continue;
      }

      final info = entry.imageInfo;
      if (info != null && config.dimensions != null && info.dimensions != config.dimensions) {
        issues.add(
          ValidationIssue(
            severity: ValidationSeverity.error,
            code: 'image_dimension_mismatch',
            message:
                '$typeName/${entry.fileName} is ${info.dimensions} '
                '(expected ${config.dimensions}).',
            scope: scope,
            path: entry.path,
          ),
        );
      }
    }

    return ValidationReport(issues);
  }
}
