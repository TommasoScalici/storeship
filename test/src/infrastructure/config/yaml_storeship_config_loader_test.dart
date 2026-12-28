import 'package:file/memory.dart';
import 'package:storeship/storeship.dart';
import 'package:test/test.dart';

void main() {
  group('YamlStoreshipConfigLoader', () {
    test('parses single-module alnetto configuration and resolves relative paths', () {
      final fs = MemoryFileSystem();
      fs.file('/repo/storeship.yaml')
        ..createSync(recursive: true)
        ..writeAsStringSync('''
app_name: AlNetto
locales: [it-IT, en-US]
play:
  package_name: dev.tommasoscalici.alnetto
  distribution_dir: apps/alnetto/distribution/play_store
  whatsnew_dir: apps/alnetto/distribution/whatsnew
  whatsnew_header_template: "AlNetto v{version}:"
  credentials_paths:
    - apps/alnetto/android/play-store-credentials.json
  modules:
    mobile:
      pubspec: apps/alnetto/pubspec.yaml
      track_prefix: ""
      aab_path: apps/alnetto/build/app/outputs/bundle/release/app-release.aab
      mapping_path: apps/alnetto/build/app/outputs/mapping/release/mapping.txt
  assets:
    icon:
      dimensions: [512, 512]
    feature_graphic:
      dimensions: [1024, 500]
    screenshots:
      phoneScreenshots:
        dimensions: [1080, 1920]
        min_count: 2
    generate_commands:
      - working_dir: apps/alnetto
        command: flutter test test/store_assets/store_assets_generator_test.dart
''');

      final config = YamlStoreshipConfigLoader(fileSystem: fs).load('/repo/storeship.yaml');

      expect(config.appName, equals('AlNetto'));
      expect(config.locales, equals([LocaleCode('it-IT'), LocaleCode('en-US')]));
      expect(config.play?.packageName, equals('dev.tommasoscalici.alnetto'));
      expect(config.play?.distributionDir, equals('/repo/apps/alnetto/distribution/play_store'));
      expect(config.play?.modules['mobile']?.resolveTrack('internal'), equals('internal'));
      expect(config.play?.assets.screenshots[PlayImageType.phoneScreenshots]?.minCount, equals(2));
    });

    test(
      'parses multi-module tax_code_flutter config with wearScreenshots and source templates',
      () {
        final fs = MemoryFileSystem();
        fs.file('/repo/storeship.yaml')
          ..createSync(recursive: true)
          ..writeAsStringSync('''
app_name: Codice Fiscale
locales: [it-IT, en-US]
play:
  package_name: tommasoscalici.taxcode
  distribution_dir: distribution/play_store
  modules:
    mobile:
      pubspec: mobile/pubspec.yaml
      track_prefix: ""
      aab_path: mobile/app.aab
    wearable:
      pubspec: wearable/pubspec.yaml
      track_prefix: "wear:"
      aab_path: wearable/app.aab
  assets:
    icon:
      source: mobile/assets/images/play_store_icon.png
      dimensions: [512, 512]
    screenshots:
      wearScreenshots:
        source: screenshots/play_store/{language}/wear
        min_count: 1
''');

        final config = YamlStoreshipConfigLoader(fileSystem: fs).load('/repo/storeship.yaml');

        expect(
          config.play?.modules['wearable']?.resolveTrack('production'),
          equals('wear:production'),
        );
        expect(
          config.play?.assets.icon?.source,
          equals('/repo/mobile/assets/images/play_store_icon.png'),
        );
        expect(
          config.play?.assets.screenshots[PlayImageType.wearScreenshots]?.source,
          equals('/repo/screenshots/play_store/{language}/wear'),
        );
      },
    );

    test('throws StoreshipConfigException on invalid or missing fields', () {
      final fs = MemoryFileSystem();
      fs.file('/bad.yaml').writeAsStringSync('app_name: OnlyName\n');

      expect(
        () => YamlStoreshipConfigLoader(fileSystem: fs).load('/bad.yaml'),
        throwsA(isA<StoreshipConfigException>()),
      );
    });
  });
}
