import 'package:file/memory.dart';
import 'package:storeship/storeship.dart';
import 'package:test/test.dart';

void main() {
  group('ManageVersionUseCase', () {
    late MemoryFileSystem fs;
    late ManageVersionUseCase useCase;
    late StoreshipConfig config;

    setUp(() {
      fs = MemoryFileSystem();
      fs.file('/repo/mobile/pubspec.yaml')
        ..createSync(recursive: true)
        ..writeAsStringSync('name: mobile\nversion: 2.2.1+65\n');
      fs.file('/repo/wearable/pubspec.yaml')
        ..createSync(recursive: true)
        ..writeAsStringSync('name: wearable\nversion: 2.2.1+66\n');

      useCase = ManageVersionUseCase(
        versionReader: FilePubspecVersionReader(fileSystem: fs),
        versionWriter: FilePubspecVersionWriter(fileSystem: fs),
      );
      config = StoreshipConfig(
        appName: 'Codice Fiscale',
        locales: [LocaleCode('it-IT')],
        play: const PlayTargetConfig(
          packageName: 'tommasoscalici.taxcode',
          distributionDir: '/repo/dist',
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
    });

    test('bumps versionName and assigns sequential non-colliding build numbers', () {
      final updated = useCase.bumpVersions(config, versionName: '2.3.0');

      expect(updated.map((m) => m.version.toString()), equals(['2.3.0+67', '2.3.0+68']));
      expect(
        FilePubspecVersionReader(fileSystem: fs).readVersion('/repo/mobile/pubspec.yaml'),
        equals(SemanticVersion.parse('2.3.0+67')),
      );
      expect(
        FilePubspecVersionReader(fileSystem: fs).readVersion('/repo/wearable/pubspec.yaml'),
        equals(SemanticVersion.parse('2.3.0+68')),
      );
    });

    test('requires --module when multiple modules are configured', () {
      expect(() => useCase.readModuleVersion(config), throwsA(isA<StoreshipConfigException>()));
      expect(
        useCase.readModuleVersion(config, moduleName: 'wearable').version.buildNumber,
        equals(66),
      );
    });
  });
}
