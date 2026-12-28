import 'package:storeship/src/domain/entities/play_image_type.dart';
import 'package:storeship/src/domain/ports/store_session.dart';
import 'package:storeship/src/domain/value_objects/locale_code.dart';

/// Port for uploading and replacing store graphic assets.
abstract interface class StoreMediaGateway {
  /// Removes all existing images of [imageType] for [locale] within [session].
  Future<void> deleteAllImages(
    StoreSession session, {
    required LocaleCode locale,
    required PlayImageType imageType,
  });

  /// Uploads the image file at [filePath] as [imageType] for [locale] within [session].
  Future<void> uploadImage(
    StoreSession session, {
    required LocaleCode locale,
    required PlayImageType imageType,
    required String filePath,
  });
}
