import 'package:storeship/src/domain/errors/storeship_exception.dart';

/// Google Play Console image asset types supported by `androidpublisher v3`.
enum PlayImageType {
  /// High-resolution app icon (`icon`, 512x512 px).
  icon('icon', isScreenshotCollection: false),

  /// Store listing feature graphic (`featureGraphic`, 1024x500 px).
  featureGraphic('featureGraphic', isScreenshotCollection: false),

  /// Phone screenshots (`phoneScreenshots`).
  phoneScreenshots('phoneScreenshots', isScreenshotCollection: true),

  /// 7-inch tablet screenshots (`sevenInchScreenshots`).
  sevenInchScreenshots('sevenInchScreenshots', isScreenshotCollection: true),

  /// 10-inch tablet screenshots (`tenInchScreenshots`).
  tenInchScreenshots('tenInchScreenshots', isScreenshotCollection: true),

  /// Wear OS screenshots (`wearScreenshots`).
  wearScreenshots('wearScreenshots', isScreenshotCollection: true),

  /// Android TV screenshots (`tvScreenshots`).
  tvScreenshots('tvScreenshots', isScreenshotCollection: true),

  /// Android TV banner (`tvBanner`, 1280x720 px).
  tvBanner('tvBanner', isScreenshotCollection: false);

  const PlayImageType(this.apiName, {required this.isScreenshotCollection});

  /// Canonical Google Play Developer API `imageType` identifier.
  final String apiName;

  /// Whether this image type represents a multi-image screenshot collection.
  final bool isScreenshotCollection;

  /// Resolves a [PlayImageType] from its Google Play API [apiName].
  ///
  /// Throws a [StoreshipConfigException] if [apiName] is not recognized.
  static PlayImageType fromApiName(String apiName) {
    for (final value in PlayImageType.values) {
      if (value.apiName == apiName) {
        return value;
      }
    }
    throw StoreshipConfigException('Unsupported Google Play imageType "$apiName".');
  }
}
