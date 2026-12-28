import 'dart:typed_data';

import 'package:file/file.dart';
import 'package:storeship/src/domain/entities/png_image_info.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';
import 'package:storeship/src/domain/value_objects/image_dimensions.dart';

/// Reads image dimensions and header metadata directly from PNG binary bytes.
final class PngHeaderInspector {
  /// Creates a [PngHeaderInspector].
  const PngHeaderInspector();

  static const List<int> _pngSignature = [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A];
  static const List<int> _ihdrTag = [0x49, 0x48, 0x44, 0x52];
  static const int _minHeaderLength = 26;

  /// Inspects PNG header metadata from raw [bytes].
  ///
  /// Throws a [StoreshipFormatException] if [bytes] is not a valid PNG header.
  PngImageInfo inspectBytes(Uint8List bytes, {String path = '<memory>'}) {
    if (bytes.length < _minHeaderLength) {
      throw StoreshipFormatException(
        'File is too short (${bytes.length} bytes) to be a valid PNG.',
        path: path,
      );
    }

    for (var i = 0; i < _pngSignature.length; i++) {
      if (bytes[i] != _pngSignature[i]) {
        throw StoreshipFormatException('Invalid PNG file signature.', path: path);
      }
    }

    for (var i = 0; i < _ihdrTag.length; i++) {
      if (bytes[12 + i] != _ihdrTag[i]) {
        throw StoreshipFormatException('Missing IHDR chunk in PNG header.', path: path);
      }
    }

    final width = (bytes[16] << 24) | (bytes[17] << 16) | (bytes[18] << 8) | bytes[19];
    final height = (bytes[20] << 24) | (bytes[21] << 16) | (bytes[22] << 8) | bytes[23];
    if (width <= 0 || height <= 0) {
      throw StoreshipFormatException('Invalid PNG dimensions ${width}x$height.', path: path);
    }

    return PngImageInfo(
      path: path,
      dimensions: ImageDimensions(width: width, height: height),
      bitDepth: bytes[24],
      colorType: bytes[25],
      fileSizeBytes: bytes.length,
    );
  }

  /// Inspects PNG header metadata from a [file].
  ///
  /// Throws a [StoreshipFormatException] if [file] does not exist or is invalid.
  PngImageInfo inspectFile(File file) {
    if (!file.existsSync()) {
      throw StoreshipFormatException('PNG file does not exist.', path: file.path);
    }
    final bytes = file.readAsBytesSync();
    return inspectBytes(bytes, path: file.path);
  }
}
