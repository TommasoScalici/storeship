import 'package:file/memory.dart';
import 'package:storeship/storeship.dart';
import 'package:test/test.dart';

void main() {
  group('ValidateReleaseNotesUseCase', () {
    test('resolves expected version from module pubspec and validates whatsnew files', () {
      final fs = MemoryFileSystem();
      fs.file('/repo/pubspec.yaml')
        ..createSync(recursive: true)
        ..writeAsStringSync('name: app\nversion: 1.11.0+16\n');
      fs.file('/repo/whatsnew/whatsnew-it-IT')
        ..createSync(recursive: true)
        ..writeAsStringSync('AlNetto v1.11.0:\n- Bug fix.');

      final config = StoreshipConfig(
        appName: 'AlNetto',
        locales: [LocaleCode('it-IT')],
        play: const PlayTargetConfig(
          packageName: 'dev.tommasoscalici.alnetto',
          distributionDir: '/repo/play_store',
          whatsNewDir: '/repo/whatsnew',
          whatsNewHeaderTemplate: 'AlNetto v{version}:',
          modules: {
            'mobile': AppModuleConfig(
              name: 'mobile',
              pubspecPath: '/repo/pubspec.yaml',
              aabPath: '/repo/app.aab',
            ),
          },
        ),
      );

      final useCase = ValidateReleaseNotesUseCase(
        distributionReader: FileDistributionReader(fileSystem: fs),
        versionReader: FilePubspecVersionReader(fileSystem: fs),
      );

      expect(useCase.execute(config).isValid, isTrue);
    });

    test('reports missing whatsnew file', () {
      final fs = MemoryFileSystem();
      final config = StoreshipConfig(
        appName: 'Demo',
        locales: [LocaleCode('en-US')],
        play: const PlayTargetConfig(
          packageName: 'com.example.demo',
          distributionDir: '/repo/play_store',
          whatsNewDir: '/repo/whatsnew',
        ),
      );

      final useCase = ValidateReleaseNotesUseCase(
        distributionReader: FileDistributionReader(fileSystem: fs),
        versionReader: FilePubspecVersionReader(fileSystem: fs),
      );

      final report = useCase.execute(config);
      expect(report.isValid, isFalse);
      expect(report.errors.single.code, equals('missing_whatsnew_file'));
    });
  });
}
