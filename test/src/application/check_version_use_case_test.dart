import 'package:file/memory.dart';
import 'package:storeship/storeship.dart';
import 'package:test/test.dart';

void main() {
  group('CheckVersionUseCase', () {
    test('reads all configured module pubspecs and validates versionCode uniqueness', () {
      final fs = MemoryFileSystem();
      fs.file('/repo/mobile/pubspec.yaml')
        ..createSync(recursive: true)
        ..writeAsStringSync('name: mobile\nversion: 2.2.1+65\n');
      fs.file('/repo/wearable/pubspec.yaml')
        ..createSync(recursive: true)
        ..writeAsStringSync('name: wearable\nversion: 2.2.1+66\n');

      final config = StoreshipConfig(
        appName: 'Codice Fiscale',
        locales: [LocaleCode('it-IT')],
        play: const PlayTargetConfig(
          packageName: 'tommasoscalici.taxcode',
          distributionDir: '/repo/distribution/play_store',
          modules: {
            'mobile': AppModuleConfig(
              name: 'mobile',
              pubspecPath: '/repo/mobile/pubspec.yaml',
              aabPath: '/repo/mobile/app.aab',
            ),
            'wearable': AppModuleConfig(
              name: 'wearable',
              pubspecPath: '/repo/wearable/pubspec.yaml',
              trackPrefix: 'wear:',
              aabPath: '/repo/wearable/app.aab',
            ),
          },
        ),
      );

      final useCase = CheckVersionUseCase(versionReader: FilePubspecVersionReader(fileSystem: fs));

      expect(useCase.execute(config).isValid, isTrue);
    });
  });
}
