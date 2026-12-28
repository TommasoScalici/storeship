import 'dart:typed_data';

import 'package:file/file.dart';
import 'package:file/memory.dart';
import 'package:storeship/storeship.dart';
import 'package:test/test.dart';

Uint8List _pngBytes({required int width, required int height}) => Uint8List.fromList([
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  (width >> 24) & 0xFF,
  (width >> 16) & 0xFF,
  (width >> 8) & 0xFF,
  width & 0xFF,
  (height >> 24) & 0xFF,
  (height >> 16) & 0xFF,
  (height >> 8) & 0xFF,
  height & 0xFF,
  8,
  6,
]);

void _writeListing(FileSystem fs, String baseDir, String locale) {
  final p = fs.path;
  fs.file(p.join(baseDir, locale, 'title.txt'))
    ..createSync(recursive: true)
    ..writeAsStringSync('My App');
  fs.file(p.join(baseDir, locale, 'short_description.txt'))
    ..createSync(recursive: true)
    ..writeAsStringSync('Short summary');
  fs.file(p.join(baseDir, locale, 'full_description.txt'))
    ..createSync(recursive: true)
    ..writeAsStringSync('Full description');
}

void main() {
  group('ValidateAssetsUseCase', () {
    test('validates canonical layout and dimensions cleanly', () {
      final fs = MemoryFileSystem();
      const distDir = '/repo/distribution/play_store';
      _writeListing(fs, distDir, 'it-IT');
      fs.file('/repo/distribution/play_store/it-IT/images/icon.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(_pngBytes(width: 512, height: 512));
      fs.file('/repo/distribution/play_store/it-IT/images/phoneScreenshots/01.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync(_pngBytes(width: 1080, height: 1920));

      final config = StoreshipConfig(
        appName: 'Demo',
        locales: [LocaleCode('it-IT')],
        play: const PlayTargetConfig(
          packageName: 'com.example.demo',
          distributionDir: distDir,
          assets: PlayAssetsConfig(
            icon: SingleAssetConfig(dimensions: PlayStoreLimits.iconDimensions),
            screenshots: {
              PlayImageType.phoneScreenshots: ScreenshotTypeConfig(
                imageType: PlayImageType.phoneScreenshots,
                dimensions: ImageDimensions(width: 1080, height: 1920),
              ),
            },
          ),
        ),
      );

      final useCase = ValidateAssetsUseCase(
        distributionReader: FileDistributionReader(fileSystem: fs),
      );
      final report = useCase.execute(config);
      expect(report.isValid, isTrue);
    });

    test(
      'resolves custom source overrides with {language} and validates wearScreenshots on Windows',
      () {
        final fs = MemoryFileSystem(style: FileSystemStyle.windows);
        const distDir = r'C:\repo\distribution\play_store';
        _writeListing(fs, distDir, 'it-IT');

        fs.file(r'C:\repo\mobile\assets\icon.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(_pngBytes(width: 512, height: 512));
        fs.file(r'C:\repo\screenshots\it\wear\01_watch.png')
          ..createSync(recursive: true)
          ..writeAsBytesSync(_pngBytes(width: 450, height: 450));

        final config = StoreshipConfig(
          appName: 'Codice Fiscale',
          locales: [LocaleCode('it-IT')],
          play: const PlayTargetConfig(
            packageName: 'tommasoscalici.taxcode',
            distributionDir: distDir,
            assets: PlayAssetsConfig(
              icon: SingleAssetConfig(
                source: r'C:\repo\mobile\assets\icon.png',
                dimensions: PlayStoreLimits.iconDimensions,
              ),
              screenshots: {
                PlayImageType.wearScreenshots: ScreenshotTypeConfig(
                  imageType: PlayImageType.wearScreenshots,
                  source: r'C:\repo\screenshots\{language}\wear',
                  dimensions: ImageDimensions(width: 450, height: 450),
                ),
              },
            ),
          ),
        );

        final useCase = ValidateAssetsUseCase(
          distributionReader: FileDistributionReader(fileSystem: fs),
        );
        final report = useCase.execute(config);
        expect(report.isValid, isTrue);
      },
    );

    test('skips image validation when metadataOnly is true and reports corrupt PNGs otherwise', () {
      final fs = MemoryFileSystem();
      const distDir = '/repo/distribution/play_store';
      _writeListing(fs, distDir, 'en-US');
      fs.file('/repo/distribution/play_store/en-US/images/icon.png')
        ..createSync(recursive: true)
        ..writeAsBytesSync([0, 1, 2, 3]);

      final config = StoreshipConfig(
        appName: 'Demo',
        locales: [LocaleCode('en-US')],
        play: const PlayTargetConfig(
          packageName: 'com.example.demo',
          distributionDir: distDir,
          assets: PlayAssetsConfig(
            icon: SingleAssetConfig(dimensions: PlayStoreLimits.iconDimensions),
          ),
        ),
      );

      final useCase = ValidateAssetsUseCase(
        distributionReader: FileDistributionReader(fileSystem: fs),
      );

      expect(useCase.execute(config, metadataOnly: true).isValid, isTrue);
      final fullReport = useCase.execute(config);
      expect(fullReport.isValid, isFalse);
      expect(fullReport.errors.single.code, equals('invalid_png'));
    });
  });
}
