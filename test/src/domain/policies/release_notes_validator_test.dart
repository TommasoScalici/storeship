import 'package:storeship/storeship.dart';
import 'package:test/test.dart';

void main() {
  group('ReleaseNotesValidator', () {
    const validator = ReleaseNotesValidator();

    test('passes valid release notes matching header template', () {
      final report = validator.validate(
        content: 'AlNetto v1.11.0:\n- Miglioramenti di stabilità e prestazioni.',
        locale: 'it-IT',
        headerTemplate: 'AlNetto v{version}:',
        expectedVersion: '1.11.0',
      );

      expect(report.isValid, isTrue);
      expect(report.hasWarnings, isFalse);
    });

    test('emits warning when approaching 500 character limit', () {
      final content = 'AlNetto v1.11.0:\n${'a' * 450}';
      final report = validator.validate(
        content: content,
        locale: 'en-US',
        headerTemplate: 'AlNetto v{version}:',
        expectedVersion: '1.11.0',
      );

      expect(report.isValid, isTrue);
      expect(report.warnings.single.code, equals('whatsnew_approaching_limit'));
    });

    test('reports errors for empty, exceeded, and mismatched header', () {
      final emptyReport = validator.validate(content: '  ', locale: 'it-IT');
      expect(emptyReport.errors.single.code, equals('whatsnew_empty'));

      final mismatchAndExceeded = validator.validate(
        content: 'Wrong header:\n${'x' * 500}',
        locale: 'it-IT',
        headerTemplate: 'AlNetto v{version}:',
        expectedVersion: '1.11.0',
      );
      expect(
        mismatchAndExceeded.errors.map((e) => e.code),
        containsAll(['whatsnew_version_mismatch', 'whatsnew_exceeded']),
      );
    });
  });
}
