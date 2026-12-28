import 'package:meta/meta.dart';
import 'package:storeship/src/domain/value_objects/locale_code.dart';

/// Localized store listing text fields for a single [locale].
@immutable
final class StoreListing {
  /// Creates a [StoreListing].
  const StoreListing({
    required this.locale,
    required this.title,
    required this.shortDescription,
    required this.fullDescription,
  });

  /// Target locale of this listing.
  final LocaleCode locale;

  /// Store listing title (`title.txt`).
  final String title;

  /// Store listing short description (`short_description.txt`).
  final String shortDescription;

  /// Store listing full description (`full_description.txt`).
  final String fullDescription;
}
