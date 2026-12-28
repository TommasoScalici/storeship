import 'package:meta/meta.dart';
import 'package:storeship/src/domain/value_objects/image_dimensions.dart';

/// Metadata extracted from a PNG file's binary header (`IHDR` chunk).
@immutable
final class PngImageInfo {
  /// Creates a [PngImageInfo].
  const PngImageInfo({
    required this.path,
    required this.dimensions,
    required this.bitDepth,
    required this.colorType,
    required this.fileSizeBytes,
  });

  /// File path of the inspected PNG image.
  final String path;

  /// Pixel width and height decoded from the `IHDR` chunk.
  final ImageDimensions dimensions;

  /// PNG bit depth per sample.
  final int bitDepth;

  /// PNG color type (`0` grayscale, `2` RGB, `3` indexed, `4` grayscale+alpha, `6` RGBA).
  final int colorType;

  /// File size in bytes.
  final int fileSizeBytes;

  /// Whether the PNG color type includes an alpha channel (`4` or `6`).
  bool get hasAlphaChannel => colorType == 4 || colorType == 6;
}
