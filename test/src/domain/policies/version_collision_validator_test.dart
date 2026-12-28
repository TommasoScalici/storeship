import 'package:storeship/storeship.dart';
import 'package:test/test.dart';

void main() {
  group('VersionCollisionValidator', () {
    const validator = VersionCollisionValidator();

    test('passes multi-module apps with aligned versionName and distinct versionCode', () {
      final report = validator.validate([
        ModuleVersionInfo(
          moduleName: 'mobile',
          packageName: 'tommasoscalici.taxcode',
          pubspecPath: 'mobile/pubspec.yaml',
          version: SemanticVersion.parse('2.2.1+65'),
        ),
        ModuleVersionInfo(
          moduleName: 'wearable',
          packageName: 'tommasoscalici.taxcode',
          pubspecPath: 'wearable/pubspec.yaml',
          version: SemanticVersion.parse('2.2.1+66'),
        ),
      ]);

      expect(report.isValid, isTrue);
    });

    test('reports duplicate versionCode for same packageName', () {
      final report = validator.validate([
        ModuleVersionInfo(
          moduleName: 'mobile',
          packageName: 'tommasoscalici.taxcode',
          pubspecPath: 'mobile/pubspec.yaml',
          version: SemanticVersion.parse('2.2.1+65'),
        ),
        ModuleVersionInfo(
          moduleName: 'wearable',
          packageName: 'tommasoscalici.taxcode',
          pubspecPath: 'wearable/pubspec.yaml',
          version: SemanticVersion.parse('2.2.1+65'),
        ),
      ]);

      expect(report.isValid, isFalse);
      expect(report.errors.single.code, equals('duplicate_version_code'));
    });

    test('reports missing buildNumber and versionName mismatch when enabled', () {
      final report = validator.validate([
        ModuleVersionInfo(
          moduleName: 'mobile',
          packageName: 'tommasoscalici.taxcode',
          pubspecPath: 'mobile/pubspec.yaml',
          version: SemanticVersion.parse('2.2.1'),
        ),
        ModuleVersionInfo(
          moduleName: 'wearable',
          packageName: 'tommasoscalici.taxcode',
          pubspecPath: 'wearable/pubspec.yaml',
          version: SemanticVersion.parse('2.2.2+66'),
        ),
      ]);

      expect(
        report.errors.map((e) => e.code),
        containsAll(['missing_build_number', 'version_name_mismatch']),
      );
    });
  });
}
