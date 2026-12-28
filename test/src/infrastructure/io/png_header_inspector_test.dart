import 'dart:typed_data';

import 'package:file/memory.dart';
import 'package:storeship/storeship.dart';
import 'package:test/test.dart';

Uint8List _pngBytes({
  required int width,
  required int height,
  int bitDepth = 8,
  int colorType = 6,
}) => Uint8List.fromList([
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, // PNG signature
  0x00, 0x00, 0x00, 0x0D, // IHDR length
  0x49, 0x48, 0x44, 0x52, // IHDR tag
  (width >> 24) & 0xFF, (width >> 16) & 0xFF, (width >> 8) & 0xFF, width & 0xFF,
  (height >> 24) & 0xFF, (height >> 16) & 0xFF, (height >> 8) & 0xFF, height & 0xFF,
  bitDepth,
  colorType,
]);

void main() {
  group('PngHeaderInspector', () {
    const inspector = PngHeaderInspector();

    test('parses width, height, bitDepth, colorType, and alpha channel', () {
      final info = inspector.inspectBytes(_pngBytes(width: 1080, height: 1920), path: '01.png');

      expect(info.dimensions, equals(const ImageDimensions(width: 1080, height: 1920)));
      expect(info.bitDepth, equals(8));
      expect(info.colorType, equals(6));
      expect(info.hasAlphaChannel, isTrue);
      expect(info.path, equals('01.png'));
    });

    test('inspects PNG file from MemoryFileSystem', () {
      final fs = MemoryFileSystem();
      final file = fs.file('/icon.png')
        ..writeAsBytesSync(_pngBytes(width: 512, height: 512, colorType: 2));

      final info = inspector.inspectFile(file);
      expect(info.dimensions, equals(const ImageDimensions(width: 512, height: 512)));
      expect(info.hasAlphaChannel, isFalse);
    });

    test('throws StoreshipFormatException for truncated or non-PNG bytes', () {
      expect(
        () => inspector.inspectBytes(Uint8List.fromList([1, 2, 3])),
        throwsA(isA<StoreshipFormatException>()),
      );
      expect(() => inspector.inspectBytes(Uint8List(32)), throwsA(isA<StoreshipFormatException>()));
    });
  });
}
