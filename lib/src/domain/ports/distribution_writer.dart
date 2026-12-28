import 'package:storeship/src/domain/entities/store_listing.dart';

/// Port for writing localized store text listings to disk.
abstract interface class DistributionWriter {
  /// Writes `title.txt`, `short_description.txt`, and `full_description.txt`
  /// for [listing] under [distributionDir].
  void writeListing(String distributionDir, StoreListing listing);
}
