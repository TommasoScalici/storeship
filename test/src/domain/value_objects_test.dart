import 'package:storeship/storeship.dart';
import 'package:test/test.dart';

void main() {
  group('LocaleCode', () {
    test('parses valid BCP-47 locale codes and extracts languageCode', () {
      final it = LocaleCode('it-IT');
      final en = LocaleCode('en-US');
      final bare = LocaleCode('fr');

      expect(it.value, equals('it-IT'));
      expect(it.languageCode, equals('it'));
      expect(en.languageCode, equals('en'));
      expect(bare.languageCode, equals('fr'));
      expect(LocaleCode('it-IT'), equals(it));
    });

    test('throws StoreshipFormatException for invalid locale codes', () {
      expect(() => LocaleCode(''), throwsA(isA<StoreshipFormatException>()));
      expect(() => LocaleCode('IT-it'), throwsA(isA<StoreshipFormatException>()));
      expect(() => LocaleCode('it_IT'), throwsA(isA<StoreshipFormatException>()));
    });
  });

  group('SemanticVersion', () {
    test('parses X.Y.Z and X.Y.Z+N versions', () {
      final withoutBuild = SemanticVersion.parse('2.2.1');
      final withBuild = SemanticVersion.parse('2.2.1+65');

      expect(withoutBuild.versionName, equals('2.2.1'));
      expect(withoutBuild.buildNumber, isNull);
      expect(withoutBuild.hasExplicitBuildNumber, isFalse);

      expect(withBuild.versionName, equals('2.2.1'));
      expect(withBuild.buildNumber, equals(65));
      expect(withBuild.hasExplicitBuildNumber, isTrue);
      expect(withBuild.toString(), equals('2.2.1+65'));
      expect(withBuild.compareTo(withoutBuild), greaterThan(0));
    });

    test('throws StoreshipFormatException for invalid or zero build number', () {
      expect(() => SemanticVersion.parse('1.2'), throwsA(isA<StoreshipFormatException>()));
      expect(() => SemanticVersion.parse('1.2.3+0'), throwsA(isA<StoreshipFormatException>()));
      expect(() => SemanticVersion.parse('v1.2.3'), throwsA(isA<StoreshipFormatException>()));
    });
  });

  group('RolloutFraction', () {
    test('accepts values in (0.0, 1.0]', () {
      final partial = RolloutFraction(0.2);
      expect(partial.value, equals(0.2));
      expect(partial.isPartial, isTrue);
      expect(RolloutFraction.full.isPartial, isFalse);
    });

    test('rejects zero, negative, NaN, and > 1.0 values', () {
      expect(() => RolloutFraction(0), throwsA(isA<StoreshipFormatException>()));
      expect(() => RolloutFraction(-0.1), throwsA(isA<StoreshipFormatException>()));
      expect(() => RolloutFraction(1.1), throwsA(isA<StoreshipFormatException>()));
      expect(() => RolloutFraction(double.nan), throwsA(isA<StoreshipFormatException>()));
    });
  });

  group('ImageDimensions', () {
    test('computes aspectRatio and validates positive values', () {
      const dims = ImageDimensions(width: 1024, height: 500);
      expect(dims.aspectRatio, closeTo(2.048, 0.001));
      expect(dims.toString(), equals('1024x500'));
      expect(
        () => ImageDimensions.validated(width: 0, height: 500),
        throwsA(isA<StoreshipFormatException>()),
      );
    });
  });
}
