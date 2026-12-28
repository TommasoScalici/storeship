import 'package:file/file.dart';
import 'package:file/local.dart';
import 'package:storeship/src/domain/entities/asset_spec.dart';
import 'package:storeship/src/domain/entities/play_image_type.dart';
import 'package:storeship/src/domain/entities/png_image_info.dart';
import 'package:storeship/src/domain/entities/storeship_config.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';
import 'package:storeship/src/domain/ports/distribution_reader.dart';
import 'package:storeship/src/domain/value_objects/locale_code.dart';
import 'package:storeship/src/infrastructure/io/png_header_inspector.dart';

/// File-backed [DistributionReader] using `package:file` and [PngHeaderInspector].
final class FileDistributionReader implements DistributionReader {
  /// Creates a [FileDistributionReader].
  const FileDistributionReader({
    FileSystem fileSystem = const LocalFileSystem(),
    PngHeaderInspector pngInspector = const PngHeaderInspector(),
  }) : _fileSystem = fileSystem,
       _pngInspector = pngInspector;

  final FileSystem _fileSystem;
  final PngHeaderInspector _pngInspector;

  @override
  bool fileExists(String path) => _fileSystem.file(path).existsSync();

  @override
  bool localeDirectoryExists(String distributionDir, LocaleCode locale) {
    final pathContext = _fileSystem.path;
    return _fileSystem.directory(pathContext.join(distributionDir, locale.value)).existsSync();
  }

  @override
  String resolveTextFilePath(String distributionDir, LocaleCode locale, String fileName) {
    final pathContext = _fileSystem.path;
    return pathContext.join(distributionDir, locale.value, fileName);
  }

  @override
  String? readTextFile(String distributionDir, LocaleCode locale, String fileName) {
    final file = _fileSystem.file(resolveTextFilePath(distributionDir, locale, fileName));
    if (!file.existsSync()) return null;
    return file.readAsStringSync();
  }

  @override
  String resolveWhatsNewFilePath(String whatsNewDir, LocaleCode locale) {
    final pathContext = _fileSystem.path;
    return pathContext.join(whatsNewDir, 'whatsnew-${locale.value}');
  }

  @override
  String? readWhatsNewFile(String whatsNewDir, LocaleCode locale) {
    final file = _fileSystem.file(resolveWhatsNewFilePath(whatsNewDir, locale));
    if (!file.existsSync()) return null;
    return file.readAsStringSync();
  }

  @override
  String resolveSingleAssetPath({
    required PlayTargetConfig playConfig,
    required LocaleCode locale,
    required PlayImageType imageType,
    required SingleAssetConfig assetConfig,
  }) {
    final pathContext = _fileSystem.path;
    final customSource = assetConfig.source;
    if (customSource != null) {
      return _expandPlaceholders(customSource, locale);
    }
    return pathContext.join(
      playConfig.distributionDir,
      locale.value,
      'images',
      '${imageType.apiName}.png',
    );
  }

  @override
  PngImageInfo? readPngInfo(String path) {
    final file = _fileSystem.file(path);
    if (!file.existsSync()) return null;
    return _pngInspector.inspectFile(file);
  }

  @override
  String resolveScreenshotDirectoryPath({
    required PlayTargetConfig playConfig,
    required LocaleCode locale,
    required ScreenshotTypeConfig screenshotConfig,
  }) {
    final pathContext = _fileSystem.path;
    final customSource = screenshotConfig.source;
    if (customSource != null) {
      return _expandPlaceholders(customSource, locale);
    }
    return pathContext.join(
      playConfig.distributionDir,
      locale.value,
      'images',
      screenshotConfig.imageType.apiName,
    );
  }

  @override
  List<LocalScreenshotEntry>? listScreenshots({
    required PlayTargetConfig playConfig,
    required LocaleCode locale,
    required ScreenshotTypeConfig screenshotConfig,
  }) {
    final pathContext = _fileSystem.path;
    final dirPath = resolveScreenshotDirectoryPath(
      playConfig: playConfig,
      locale: locale,
      screenshotConfig: screenshotConfig,
    );
    final dir = _fileSystem.directory(dirPath);
    if (!dir.existsSync()) return null;

    final pngFiles =
        dir
            .listSync()
            .whereType<File>()
            .where((file) => pathContext.extension(file.path).toLowerCase() == '.png')
            .toList()
          ..sort((a, b) => pathContext.basename(a.path).compareTo(pathContext.basename(b.path)));

    return pngFiles
        .map((file) {
          final fileName = pathContext.basename(file.path);
          try {
            final info = _pngInspector.inspectFile(file);
            return LocalScreenshotEntry(fileName: fileName, path: file.path, imageInfo: info);
          } on StoreshipFormatException catch (error) {
            return LocalScreenshotEntry(
              fileName: fileName,
              path: file.path,
              formatError: error.message,
            );
          }
        })
        .toList(growable: false);
  }

  String _expandPlaceholders(String template, LocaleCode locale) =>
      template.replaceAll('{locale}', locale.value).replaceAll('{language}', locale.languageCode);
}
