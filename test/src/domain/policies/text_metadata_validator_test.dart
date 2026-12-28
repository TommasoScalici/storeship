import 'package:storeship/storeship.dart';
import 'package:test/test.dart';

void main() {
  group('TextMetadataValidator', () {
    const validator = TextMetadataValidator();

    test('passes when all fields are non-empty and within Play Store limits', () {
      final listing = StoreListing(
        locale: LocaleCode('it-IT'),
        title: 'AlNetto',
        shortDescription: 'Gestisci spese fisse e abbonamenti.',
        fullDescription: 'Descrizione completa dell app.',
      );

      final report = validator.validateListing(listing);
      expect(report.isValid, isTrue);
      expect(report.issues, isEmpty);
    });

    test('reports error when any field is empty or whitespace only', () {
      final listing = StoreListing(
        locale: LocaleCode('en-US'),
        title: '   ',
        shortDescription: 'Short',
        fullDescription: 'Full',
      );

      final report = validator.validateListing(listing);
      expect(report.isValid, isFalse);
      expect(report.errors.single.code, equals('text_empty'));
      expect(report.errors.single.scope, equals('en-US'));
    });

    test('counts UTF-16 surrogate pairs safely against Play Store limits', () {
      // 16 rocket emojis = 32 UTF-16 code units, exceeding the 30-char title limit.
      final emojiTitle = List.filled(16, '🚀').join();
      final report = validator.validateField(
        fieldName: 'title.txt',
        content: emojiTitle,
        maxLength: PlayStoreLimits.maxTitleChars,
        scope: 'en-US',
      );

      expect(report.isValid, isFalse);
      expect(report.errors.single.code, equals('text_exceeded'));
    });
  });
}
