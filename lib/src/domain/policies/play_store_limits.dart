import 'dart:math' as math;

import 'package:storeship/src/domain/value_objects/image_dimensions.dart';

/// Canonical Google Play Store character and asset limits.
abstract final class PlayStoreLimits {
  /// Maximum character count for `title.txt`.
  static const int maxTitleChars = 30;

  /// Maximum character count for `short_description.txt`.
  static const int maxShortDescriptionChars = 80;

  /// Maximum character count for `full_description.txt`.
  static const int maxFullDescriptionChars = 4000;

  /// Maximum character count for `whatsnew-<locale>` release notes.
  static const int maxWhatsNewChars = 500;

  /// Soft warning threshold for `whatsnew-<locale>` release notes.
  static const int whatsNewWarningThreshold = 450;

  /// Maximum number of screenshots accepted per Google Play image type.
  static const int maxScreenshotsPerType = 8;

  /// Standard Google Play app icon dimensions (`512x512`).
  static const ImageDimensions iconDimensions = ImageDimensions(width: 512, height: 512);

  /// Standard Google Play feature graphic dimensions (`1024x500`).
  static const ImageDimensions featureGraphicDimensions = ImageDimensions(width: 1024, height: 500);

  /// Computes Google Play's effective character count for [text].
  ///
  /// Uses `max(text.length, text.runes.length)` so UTF-16 surrogate pairs
  /// (such as emojis) are counted safely against Play Store limits.
  static int countCharacters(String text) => math.max(text.length, text.runes.length);
}
