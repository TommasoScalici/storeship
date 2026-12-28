import 'package:meta/meta.dart';
import 'package:storeship/src/domain/entities/release_track_status.dart';
import 'package:storeship/src/domain/entities/store_listing.dart';
import 'package:storeship/src/domain/entities/storeship_config.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';
import 'package:storeship/src/domain/ports/store_listing_gateway.dart';
import 'package:storeship/src/domain/ports/store_release_gateway.dart';
import 'package:storeship/src/domain/ports/store_session.dart';

/// Snapshot of live store listings and release tracks for a package.
@immutable
final class StoreStatusReport {
  /// Creates a [StoreStatusReport].
  const StoreStatusReport({
    required this.packageName,
    required this.listings,
    required this.tracks,
  });

  /// Target package name / application ID.
  final String packageName;

  /// Store listings currently configured on the remote store.
  final List<StoreListing> listings;

  /// Release tracks and active releases currently on the remote store.
  final List<ReleaseTrackStatus> tracks;
}

/// Fetches live store listings and release track status without mutating remote state.
final class InspectStatusUseCase {
  /// Creates an [InspectStatusUseCase].
  const InspectStatusUseCase({
    required StoreSessionManager sessionManager,
    required StoreListingGateway listingGateway,
    required StoreReleaseGateway releaseGateway,
  }) : _sessionManager = sessionManager,
       _listingGateway = listingGateway,
       _releaseGateway = releaseGateway;

  final StoreSessionManager _sessionManager;
  final StoreListingGateway _listingGateway;
  final StoreReleaseGateway _releaseGateway;

  /// Opens a read-only edit session for [config], fetches listings and tracks,
  /// and always discards the session afterwards.
  Future<StoreStatusReport> execute(StoreshipConfig config) async {
    final play = config.play;
    if (play == null) {
      throw const StoreshipConfigException(
        'No "play" target configuration found in storeship.yaml.',
      );
    }

    final session = await _sessionManager.createSession(play.packageName);
    try {
      final listings = await _listingGateway.getListings(session);
      final tracks = await _releaseGateway.getTracks(session);
      return StoreStatusReport(
        packageName: play.packageName,
        listings: List<StoreListing>.unmodifiable(listings),
        tracks: List<ReleaseTrackStatus>.unmodifiable(tracks),
      );
    } finally {
      try {
        await _sessionManager.deleteSession(session);
      } on Object {
        // Best-effort cleanup for read-only inspection session.
      }
    }
  }
}
