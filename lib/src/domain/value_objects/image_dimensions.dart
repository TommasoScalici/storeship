import 'package:meta/meta.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';

/// Pixel dimensions (`width` x `height`) of a raster image asset.
@immutable
final class ImageDimensions {
  /// Creates [ImageDimensions] with positive [width] and [height].
  const ImageDimensions({required this.width, required this.height})
    : assert(width > 0 && height > 0, 'Dimensions must be positive.');

  /// Creates validated [ImageDimensions], throwing [StoreshipFormatException] if non-positive.
  factory ImageDimensions.validated({required int width, required int height}) {
    if (width <= 0 || height <= 0) {
      throw StoreshipFormatException('Image dimensions must be positive, got ${width}x$height.');
    }
    return ImageDimensions(width: width, height: height);
  }

  /// Image width in pixels.
  final int width;

  /// Image height in pixels.
  final int height;

  /// Width-to-height aspect ratio.
  double get aspectRatio => width / height;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ImageDimensions && other.width == width && other.height == height);

  @override
  int get hashCode => Object.hash(width, height);

  @override
  String toString() => '${width}x$height';
}
