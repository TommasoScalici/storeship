import 'package:storeship/src/domain/entities/asset_spec.dart';
import 'package:storeship/src/domain/entities/play_image_type.dart';
import 'package:storeship/src/domain/entities/store_listing.dart';
import 'package:storeship/src/domain/entities/storeship_config.dart';
import 'package:storeship/src/domain/entities/validation_report.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';
import 'package:storeship/src/domain/policies/image_asset_validator.dart';
import 'package:storeship/src/domain/policies/text_metadata_validator.dart';
import 'package:storeship/src/domain/ports/distribution_reader.dart';
import 'package:storeship/src/domain/value_objects/locale_code.dart';

/// Validates localized store text listings and PNG graphic assets offline.
final class ValidateAssetsUseCase {
  /// Creates a [ValidateAssetsUseCase].
  const ValidateAssetsUseCase({
    required DistributionReader distributionReader,
    TextMetadataValidator textValidator = const TextMetadataValidator(),
    ImageAssetValidator imageValidator = const ImageAssetValidator(),
  }) : _distributionReader = distributionReader,
       _textValidator = textValidator,
       _imageValidator = imageValidator;

  final DistributionReader _distributionReader;
  final TextMetadataValidator _textValidator;
  final ImageAssetValidator _imageValidator;

  /// Runs offline validation for [config], optionally skipping images when [metadataOnly] is `true`.
  ValidationReport execute(
    StoreshipConfig config, {
    bool metadataOnly = false,
    List<LocaleCode>? localesFilter,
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

    final targetLocales = localesFilter ?? config.locales;
    final issues = <ValidationIssue>[];

    for (final locale in targetLocales) {
      if (!_distributionReader.localeDirectoryExists(play.distributionDir, locale)) {
        issues.add(
          ValidationIssue(
            severity: ValidationSeverity.error,
            code: 'missing_locale_directory',
            message: 'Missing locale directory for ${locale.value}.',
            scope: locale.value,
            path: play.distributionDir,
          ),
        );
        continue;
      }

      issues.addAll(_validateTextListing(play, locale));

      if (!metadataOnly) {
        issues
          ..addAll(_validateSingleAssets(play, locale))
          ..addAll(_validateScreenshots(play, locale));
      }
    }

    return ValidationReport(issues);
  }

  List<ValidationIssue> _validateTextListing(PlayTargetConfig play, LocaleCode locale) {
    final issues = <ValidationIssue>[];
    final titlePath = _distributionReader.resolveTextFilePath(
      play.distributionDir,
      locale,
      'title.txt',
    );
    final shortPath = _distributionReader.resolveTextFilePath(
      play.distributionDir,
      locale,
      'short_description.txt',
    );
    final fullPath = _distributionReader.resolveTextFilePath(
      play.distributionDir,
      locale,
      'full_description.txt',
    );

    final title = _distributionReader.readTextFile(play.distributionDir, locale, 'title.txt');
    final shortDesc = _distributionReader.readTextFile(
      play.distributionDir,
      locale,
      'short_description.txt',
    );
    final fullDesc = _distributionReader.readTextFile(
      play.distributionDir,
      locale,
      'full_description.txt',
    );

    if (title == null) {
      issues.add(
        ValidationIssue(
          severity: ValidationSeverity.error,
          code: 'missing_text_file',
          message: 'Missing title.txt for ${locale.value}.',
          scope: locale.value,
          path: titlePath,
        ),
      );
    }
    if (shortDesc == null) {
      issues.add(
        ValidationIssue(
          severity: ValidationSeverity.error,
          code: 'missing_text_file',
          message: 'Missing short_description.txt for ${locale.value}.',
          scope: locale.value,
          path: shortPath,
        ),
      );
    }
    if (fullDesc == null) {
      issues.add(
        ValidationIssue(
          severity: ValidationSeverity.error,
          code: 'missing_text_file',
          message: 'Missing full_description.txt for ${locale.value}.',
          scope: locale.value,
          path: fullPath,
        ),
      );
    }

    if (title != null && shortDesc != null && fullDesc != null) {
      final report = _textValidator.validateListing(
        StoreListing(
          locale: locale,
          title: title,
          shortDescription: shortDesc,
          fullDescription: fullDesc,
        ),
        filePaths: {
          'title.txt': titlePath,
          'short_description.txt': shortPath,
          'full_description.txt': fullPath,
        },
      );
      issues.addAll(report.issues);
    }

    return issues;
  }

  List<ValidationIssue> _validateSingleAssets(PlayTargetConfig play, LocaleCode locale) {
    final issues = <ValidationIssue>[];
    final icon = play.assets.icon;
    if (icon != null) {
      issues.addAll(
        _validateSingleAsset(
          play: play,
          locale: locale,
          imageType: PlayImageType.icon,
          assetConfig: icon,
        ),
      );
    }

    final featureGraphic = play.assets.featureGraphic;
    if (featureGraphic != null) {
      issues.addAll(
        _validateSingleAsset(
          play: play,
          locale: locale,
          imageType: PlayImageType.featureGraphic,
          assetConfig: featureGraphic,
        ),
      );
    }
    return issues;
  }

  List<ValidationIssue> _validateSingleAsset({
    required PlayTargetConfig play,
    required LocaleCode locale,
    required PlayImageType imageType,
    required SingleAssetConfig assetConfig,
  }) {
    final path = _distributionReader.resolveSingleAssetPath(
      playConfig: play,
      locale: locale,
      imageType: imageType,
      assetConfig: assetConfig,
    );

    try {
      final info = _distributionReader.readPngInfo(path);
      if (info == null) {
        if (!assetConfig.required) return const [];
        return [
          ValidationIssue(
            severity: ValidationSeverity.error,
            code: 'missing_image',
            message: 'Missing ${imageType.apiName} image for ${locale.value}.',
            scope: locale.value,
            path: path,
          ),
        ];
      }

      return _imageValidator
          .validateSingleImage(
            imageInfo: info,
            assetName: '${imageType.apiName}.png',
            scope: locale.value,
            expectedDimensions: assetConfig.dimensions,
          )
          .issues;
    } on StoreshipFormatException catch (error) {
      return [
        ValidationIssue(
          severity: ValidationSeverity.error,
          code: 'invalid_png',
          message: 'Invalid ${imageType.apiName} PNG for ${locale.value}: ${error.message}',
          scope: locale.value,
          path: path,
        ),
      ];
    }
  }

  List<ValidationIssue> _validateScreenshots(PlayTargetConfig play, LocaleCode locale) {
    final issues = <ValidationIssue>[];
    for (final screenshotConfig in play.assets.screenshots.values) {
      final dirPath = _distributionReader.resolveScreenshotDirectoryPath(
        playConfig: play,
        locale: locale,
        screenshotConfig: screenshotConfig,
      );
      final entries = _distributionReader.listScreenshots(
        playConfig: play,
        locale: locale,
        screenshotConfig: screenshotConfig,
      );

      if (entries == null) {
        if (screenshotConfig.minCount > 0 || screenshotConfig.requiredFileNames.isNotEmpty) {
          issues.add(
            ValidationIssue(
              severity: ValidationSeverity.error,
              code: 'missing_screenshots_directory',
              message:
                  'Missing ${screenshotConfig.imageType.apiName} directory for ${locale.value}.',
              scope: locale.value,
              path: dirPath,
            ),
          );
        }
        continue;
      }

      final report = _imageValidator.validateScreenshots(
        config: screenshotConfig,
        entries: entries,
        scope: locale.value,
        directoryPath: dirPath,
      );
      issues.addAll(report.issues);
    }
    return issues;
  }
}
