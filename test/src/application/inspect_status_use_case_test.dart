import 'package:storeship/storeship.dart';
import 'package:test/test.dart';

final class _FakeSession implements StoreSession {
  const _FakeSession(this.id, this.packageName);

  @override
  final String id;

  @override
  final String packageName;
}

final class _FakeStatusGateway
    implements StoreSessionManager, StoreListingGateway, StoreReleaseGateway {
  int createdCount = 0;
  int deletedCount = 0;
  int committedCount = 0;

  @override
  Future<StoreSession> createSession(String packageName) async {
    createdCount++;
    return _FakeSession('edit-1', packageName);
  }

  @override
  Future<void> commitSession(StoreSession session, {bool changesNotSentForReview = false}) async {
    committedCount++;
  }

  @override
  Future<void> deleteSession(StoreSession session) async {
    deletedCount++;
  }

  @override
  Future<List<StoreListing>> getListings(StoreSession session) async => [
    StoreListing(
      locale: LocaleCode('it-IT'),
      title: 'Codice Fiscale',
      shortDescription: 'Calcolo rapido',
      fullDescription: 'Descrizione completa',
    ),
  ];

  @override
  Future<List<ReleaseTrackStatus>> getTracks(StoreSession session) async => const [
    ReleaseTrackStatus(
      track: 'wear:production',
      releases: [
        TrackReleaseInfo(status: 'completed', versionCodes: [66]),
      ],
    ),
  ];

  @override
  Future<void> updateListing(StoreSession session, StoreListing listing) =>
      throw UnimplementedError();

  @override
  Future<int> uploadBundle(StoreSession session, String aabPath) => throw UnimplementedError();

  @override
  Future<void> uploadDeobfuscationFile(
    StoreSession session, {
    required int versionCode,
    required String mappingPath,
  }) => throw UnimplementedError();

  @override
  Future<void> updateTrack(
    StoreSession session, {
    required String trackName,
    required List<int> versionCodes,
    required ReleaseStatus status,
    RolloutFraction? rollout,
    String? releaseName,
    Map<String, String> releaseNotesByLocale = const {},
  }) => throw UnimplementedError();
}

void main() {
  group('InspectStatusUseCase', () {
    test('returns listings and tracks and always deletes read-only session', () async {
      final gateway = _FakeStatusGateway();
      final useCase = InspectStatusUseCase(
        sessionManager: gateway,
        listingGateway: gateway,
        releaseGateway: gateway,
      );

      final config = StoreshipConfig(
        appName: 'Codice Fiscale',
        locales: [LocaleCode('it-IT')],
        play: const PlayTargetConfig(
          packageName: 'tommasoscalici.taxcode',
          distributionDir: '/repo/distribution/play_store',
        ),
      );

      final report = await useCase.execute(config);
      expect(report.packageName, equals('tommasoscalici.taxcode'));
      expect(report.listings.single.title, equals('Codice Fiscale'));
      expect(report.tracks.single.track, equals('wear:production'));
      expect(gateway.createdCount, equals(1));
      expect(gateway.deletedCount, equals(1));
      expect(gateway.committedCount, equals(0));
    });
  });
}
