import 'package:meta/meta.dart';
import 'package:storeship/src/domain/entities/asset_spec.dart';
import 'package:storeship/src/domain/entities/play_image_type.dart';
import 'package:storeship/src/domain/entities/png_image_info.dart';
import 'package:storeship/src/domain/entities/storeship_config.dart';
import 'package:storeship/src/domain/value_objects/locale_code.dart';

/// Inspected local PNG screenshot file entry.
@immutable
final class LocalScreenshotEntry {
  /// Creates a [LocalScreenshotEntry].
  const LocalScreenshotEntry({
    required this.fileName,
    required this.path,
    this.imageInfo,
    this.formatError,
  });

  /// Base file name including extension (for example `01_home.png`).
  final String fileName;

  /// Full file path on disk.
  final String path;

  /// Parsed PNG header info, or `null` if [formatError] is set.
  final PngImageInfo? imageInfo;

  /// Error message if the PNG header could not be parsed.
  final String? formatError;
}

/// Port for reading localized distribution text, release notes, and PNG assets.
abstract interface class DistributionReader {
  /// Whether a file exists at [path].
  bool fileExists(String path);

  /// Whether the localized directory for [locale] exists inside [distributionDir].
  bool localeDirectoryExists(String distributionDir, LocaleCode locale);

  /// Reads a localized text file named [fileName] (for example `title.txt`), or `null` if missing.
  String? readTextFile(String distributionDir, LocaleCode locale, String fileName);

  /// Resolves the path to a localized text file named [fileName].
  String resolveTextFilePath(String distributionDir, LocaleCode locale, String fileName);

  /// Reads `whatsnew-<locale>` inside [whatsNewDir], or `null` if missing.
  String? readWhatsNewFile(String whatsNewDir, LocaleCode locale);

  /// Resolves the path to `whatsnew-<locale>` inside [whatsNewDir].
  String resolveWhatsNewFilePath(String whatsNewDir, LocaleCode locale);

  /// Resolves the path to a single graphic asset (`icon` or `featureGraphic`).
  String resolveSingleAssetPath({
    required PlayTargetConfig playConfig,
    required LocaleCode locale,
    required PlayImageType imageType,
    required SingleAssetConfig assetConfig,
  });

  /// Inspects a PNG file at [path], returning `null` if the file does not exist.
  ///
  /// Throws a `StoreshipFormatException` if the file exists but is not a valid PNG.
  PngImageInfo? readPngInfo(String path);

  /// Resolves the directory path for a screenshot collection.
  String resolveScreenshotDirectoryPath({
    required PlayTargetConfig playConfig,
    required LocaleCode locale,
    required ScreenshotTypeConfig screenshotConfig,
  });

  /// Lists and inspects all PNG files in the resolved screenshot directory, or `null` if missing.
  List<LocalScreenshotEntry>? listScreenshots({
    required PlayTargetConfig playConfig,
    required LocaleCode locale,
    required ScreenshotTypeConfig screenshotConfig,
  });
}
