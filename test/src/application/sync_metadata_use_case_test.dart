import 'dart:typed_data';

import 'package:file/file.dart';
import 'package:file/memory.dart';
import 'package:storeship/storeship.dart';
import 'package:test/test.dart';

Uint8List _pngBytes({required int width, required int height}) => Uint8List.fromList([
  0x89,
  0x50,
  0x4E,
  0x47,
  0x0D,
  0x0A,
  0x1A,
  0x0A,
  0x00,
  0x00,
  0x00,
  0x0D,
  0x49,
  0x48,
  0x44,
  0x52,
  (width >> 24) & 0xFF,
  (width >> 16) & 0xFF,
  (width >> 8) & 0xFF,
  width & 0xFF,
  (height >> 24) & 0xFF,
  (height >> 16) & 0xFF,
  (height >> 8) & 0xFF,
  height & 0xFF,
  8,
  6,
]);

final class _FakeSession implements StoreSession {
  const _FakeSession(this.id, this.packageName);

  @override
  final String id;

  @override
  final String packageName;
}

final class _FakeSyncGateway
    implements StoreSessionManager, StoreListingGateway, StoreMediaGateway {
  bool shouldFailOnUpload = false;
  int createdCount = 0;
  int committedCount = 0;
  int deletedCount = 0;
  bool lastChangesNotSentForReview = false;
  final List<String> updatedLocales = [];
  final List<String> deletedMediaTypes = [];
  final List<String> uploadedImages = [];

  @override
  Future<StoreSession> createSession(String packageName) async {
    createdCount++;
    return _FakeSession('edit-sync', packageName);
  }

  @override
  Future<void> commitSession(StoreSession session, {bool changesNotSentForReview = false}) async {
    committedCount++;
    lastChangesNotSentForReview = changesNotSentForReview;
  }

  @override
  Future<void> deleteSession(StoreSession session) async {
    deletedCount++;
  }

  @override
  Future<List<StoreListing>> getListings(StoreSession session) async => const [];

  @override
  Future<void> updateListing(StoreSession session, StoreListing listing) async {
    updatedLocales.add(listing.locale.value);
  }

  @override
  Future<void> deleteAllImages(
    StoreSession session, {
    required LocaleCode locale,
    required PlayImageType imageType,
  }) async {
    deletedMediaTypes.add('${locale.value}:${imageType.apiName}');
  }

  @override
  Future<void> uploadImage(
    StoreSession session, {
    required LocaleCode locale,
    required PlayImageType imageType,
    required String filePath,
  }) async {
    if (shouldFailOnUpload) {
      throw const StoreshipApiException('Upload failed', statusCode: 500);
    }
    uploadedImages.add('${locale.value}:${imageType.apiName}:$filePath');
  }
}

void _seedStoreFiles(FileSystem fs) {
  fs.file('/repo/dist/it-IT/title.txt')
    ..createSync(recursive: true)
    ..writeAsStringSync('Codice Fiscale');
  fs.file('/repo/dist/it-IT/short_description.txt')
    ..createSync(recursive: true)
    ..writeAsStringSync('Calcolo rapido');
  fs.file('/repo/dist/it-IT/full_description.txt')
    ..createSync(recursive: true)
    ..writeAsStringSync('Descrizione completa');
  fs.file('/repo/dist/it-IT/images/icon.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(_pngBytes(width: 512, height: 512));
  fs.file('/repo/dist/it-IT/images/wearScreenshots/01_watch.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(_pngBytes(width: 450, height: 450));
}

void main() {
  group('SyncMetadataUseCase', () {
    late MemoryFileSystem fs;
    late _FakeSyncGateway gateway;
    late SyncMetadataUseCase useCase;
    late StoreshipConfig config;

    setUp(() {
      fs = MemoryFileSystem();
      _seedStoreFiles(fs);
      gateway = _FakeSyncGateway();
      final reader = FileDistributionReader(fileSystem: fs);
      useCase = SyncMetadataUseCase(
        sessionManager: gateway,
        listingGateway: gateway,
        mediaGateway: gateway,
        distributionReader: reader,
        validateAssetsUseCase: ValidateAssetsUseCase(distributionReader: reader),
      );
      config = StoreshipConfig(
        appName: 'Codice Fiscale',
        locales: [LocaleCode('it-IT')],
        play: const PlayTargetConfig(
          packageName: 'tommasoscalici.taxcode',
          distributionDir: '/repo/dist',
          assets: PlayAssetsConfig(
            icon: SingleAssetConfig(dimensions: PlayStoreLimits.iconDimensions),
            screenshots: {
              PlayImageType.wearScreenshots: ScreenshotTypeConfig(
                imageType: PlayImageType.wearScreenshots,
                dimensions: ImageDimensions(width: 450, height: 450),
              ),
            },
          ),
        ),
      );
    });

    test('supports dry-run without opening a remote session', () async {
      final result = await useCase.execute(config, dryRun: true);

      expect(result.dryRun, isTrue);
      expect(result.committed, isFalse);
      expect(result.syncedListings, equals([LocaleCode('it-IT')]));
      expect(result.uploadedImagesCount, equals(2));
      expect(gateway.createdCount, equals(0));
    });

    test('commits listings and wearScreenshots in a single edit session', () async {
      final result = await useCase.execute(config, changesNotSentForReview: true);

      expect(result.committed, isTrue);
      expect(gateway.createdCount, equals(1));
      expect(gateway.committedCount, equals(1));
      expect(gateway.deletedCount, equals(0));
      expect(gateway.lastChangesNotSentForReview, isTrue);
      expect(gateway.updatedLocales, equals(['it-IT']));
      expect(gateway.deletedMediaTypes, equals(['it-IT:icon', 'it-IT:wearScreenshots']));
      expect(gateway.uploadedImages, hasLength(2));
    });

    test('deletes edit session on failure without committing', () async {
      gateway.shouldFailOnUpload = true;

      await expectLater(() => useCase.execute(config), throwsA(isA<StoreshipApiException>()));
      expect(gateway.createdCount, equals(1));
      expect(gateway.committedCount, equals(0));
      expect(gateway.deletedCount, equals(1));
    });
  });
}
