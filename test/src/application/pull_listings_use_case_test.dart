import 'package:file/memory.dart';
import 'package:storeship/storeship.dart';
import 'package:test/test.dart';

final class _FakeSession implements StoreSession {
  const _FakeSession(this.id, this.packageName);

  @override
  final String id;

  @override
  final String packageName;
}

final class _FakePullGateway implements StoreSessionManager, StoreListingGateway {
  int deletedCount = 0;

  @override
  Future<StoreSession> createSession(String packageName) async =>
      _FakeSession('edit-pull', packageName);

  @override
  Future<void> commitSession(StoreSession session, {bool changesNotSentForReview = false}) async {}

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
      fullDescription: 'Descrizione IT',
    ),
    StoreListing(
      locale: LocaleCode('en-US'),
      title: 'Tax Code',
      shortDescription: 'Fast calculation',
      fullDescription: 'Description EN',
    ),
  ];

  @override
  Future<void> updateListing(StoreSession session, StoreListing listing) =>
      throw UnimplementedError();
}

void main() {
  group('PullListingsUseCase', () {
    test('pulls filtered locales to disk and deletes session', () async {
      final fs = MemoryFileSystem();
      final gateway = _FakePullGateway();
      final useCase = PullListingsUseCase(
        sessionManager: gateway,
        listingGateway: gateway,
        distributionWriter: FileDistributionWriter(fileSystem: fs),
      );

      final config = StoreshipConfig(
        appName: 'Codice Fiscale',
        locales: [LocaleCode('it-IT'), LocaleCode('en-US')],
        play: const PlayTargetConfig(
          packageName: 'tommasoscalici.taxcode',
          distributionDir: '/repo/distribution/play_store',
        ),
      );

      final result = await useCase.execute(config, localesFilter: [LocaleCode('it-IT')]);

      expect(result.pulledLocales, equals([LocaleCode('it-IT')]));
      expect(result.skippedRemoteLocales, equals([LocaleCode('en-US')]));
      expect(gateway.deletedCount, equals(1));
      expect(
        fs.file('/repo/distribution/play_store/it-IT/title.txt').readAsStringSync(),
        equals('Codice Fiscale\n'),
      );
      expect(fs.file('/repo/distribution/play_store/en-US/title.txt').existsSync(), isFalse);
    });
  });
}
