import 'package:storeship/src/domain/entities/store_listing.dart';
import 'package:storeship/src/domain/ports/store_session.dart';

/// Port for reading and updating localized store text listings.
abstract interface class StoreListingGateway {
  /// Fetches all configured localized listings within [session].
  Future<List<StoreListing>> getListings(StoreSession session);

  /// Updates the localized [listing] within [session].
  Future<void> updateListing(StoreSession session, StoreListing listing);
}
