import 'package:file/file.dart';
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

final class _FakeReleaseGateway implements StoreSessionManager, StoreReleaseGateway {
  bool failOnSecondTrackUpdate = false;
  int createdCount = 0;
  int committedCount = 0;
  int deletedCount = 0;
  int nextVersionCode = 65;
  final List<String> uploadedBundles = [];
  final List<String> uploadedMappings = [];
  final List<({String track, String status, double? rollout, String? releaseName})> updatedTracks =
      [];

  @override
  Future<StoreSession> createSession(String packageName) async {
    createdCount++;
    return _FakeSession('edit-deploy', packageName);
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
  Future<List<ReleaseTrackStatus>> getTracks(StoreSession session) async => const [];

  @override
  Future<int> uploadBundle(StoreSession session, String aabPath) async {
    uploadedBundles.add(aabPath);
    return nextVersionCode++;
  }

  @override
  Future<void> uploadDeobfuscationFile(
    StoreSession session, {
    required int versionCode,
    required String mappingPath,
  }) async {
    uploadedMappings.add('$versionCode:$mappingPath');
  }

  @override
  Future<void> updateTrack(
    StoreSession session, {
    required String trackName,
    required List<int> versionCodes,
    required ReleaseStatus status,
    RolloutFraction? rollout,
    String? releaseName,
    Map<String, String> releaseNotesByLocale = const {},
  }) async {
    if (failOnSecondTrackUpdate && updatedTracks.isNotEmpty) {
      throw const StoreshipApiException('Wear track rejected', statusCode: 400);
    }
    updatedTracks.add((
      track: trackName,
      status: status.apiName,
      rollout: rollout?.value,
      releaseName: releaseName,
    ));
  }
}

void _seedMultiModuleFiles(FileSystem fs) {
  fs.file('/repo/mobile/pubspec.yaml')
    ..createSync(recursive: true)
    ..writeAsStringSync('name: mobile\nversion: 2.2.1+65\n');
  fs.file('/repo/wearable/pubspec.yaml')
    ..createSync(recursive: true)
    ..writeAsStringSync('name: wearable\nversion: 2.2.1+66\n');
  fs.file('/repo/mobile/app-release.aab')
    ..createSync(recursive: true)
    ..writeAsBytesSync([1, 2, 3]);
  fs.file('/repo/mobile/mapping.txt')
    ..createSync(recursive: true)
    ..writeAsStringSync('mapping');
  fs.file('/repo/wearable/app-release.aab')
    ..createSync(recursive: true)
    ..writeAsBytesSync([4, 5, 6]);
  fs.file('/repo/whatsnew/whatsnew-it-IT')
    ..createSync(recursive: true)
    ..writeAsStringSync('- Novità della release');
}

void main() {
  group('DeployReleaseUseCase', () {
    late MemoryFileSystem fs;
    late _FakeReleaseGateway gateway;
    late DeployReleaseUseCase useCase;
    late StoreshipConfig config;

    setUp(() {
      fs = MemoryFileSystem();
      _seedMultiModuleFiles(fs);
      gateway = _FakeReleaseGateway();
      final distributionReader = FileDistributionReader(fileSystem: fs);
      final versionReader = FilePubspecVersionReader(fileSystem: fs);

      useCase = DeployReleaseUseCase(
        sessionManager: gateway,
        releaseGateway: gateway,
        distributionReader: distributionReader,
        versionReader: versionReader,
        checkVersionUseCase: CheckVersionUseCase(versionReader: versionReader),
        validateReleaseNotesUseCase: ValidateReleaseNotesUseCase(
          distributionReader: distributionReader,
          versionReader: versionReader,
        ),
      );

      config = StoreshipConfig(
        appName: 'Codice Fiscale',
        locales: [LocaleCode('it-IT')],
        play: const PlayTargetConfig(
          packageName: 'tommasoscalici.taxcode',
          distributionDir: '/repo/dist',
          whatsNewDir: '/repo/whatsnew',
          modules: {
            'mobile': AppModuleConfig(
              name: 'mobile',
              pubspecPath: '/repo/mobile/pubspec.yaml',
              aabPath: '/repo/mobile/app-release.aab',
              mappingPath: '/repo/mobile/mapping.txt',
            ),
            'wearable': AppModuleConfig(
              name: 'wearable',
              pubspecPath: '/repo/wearable/pubspec.yaml',
              trackPrefix: 'wear:',
              aabPath: '/repo/wearable/app-release.aab',
            ),
          },
        ),
      );
    });

    test('deploys mobile and wearable atomically in a single Edit session', () async {
      final result = await useCase.execute(
        config,
        ReleaseSpec(track: 'production', rollout: RolloutFraction(0.2)),
      );

      expect(result.committed, isTrue);
      expect(result.status, equals(ReleaseStatus.inProgress));
      expect(result.modules.map((m) => m.resolvedTrack), equals(['production', 'wear:production']));
      expect(result.modules.map((m) => m.mappingUploaded), equals([true, false]));
      expect(gateway.createdCount, equals(1));
      expect(gateway.committedCount, equals(1));
      expect(gateway.deletedCount, equals(0));
      expect(gateway.uploadedMappings, equals(['65:/repo/mobile/mapping.txt']));
    });

    test('rolls back entire Edit session if second module fails', () async {
      gateway.failOnSecondTrackUpdate = true;

      await expectLater(
        () => useCase.execute(config, const ReleaseSpec(track: 'internal')),
        throwsA(isA<StoreshipApiException>()),
      );
      expect(gateway.createdCount, equals(1));
      expect(gateway.committedCount, equals(0));
      expect(gateway.deletedCount, equals(1));
    });

    test('supports dry-run without remote calls', () async {
      final result = await useCase.execute(
        config,
        const ReleaseSpec(track: 'internal', isDraft: true, dryRun: true),
      );

      expect(result.dryRun, isTrue);
      expect(result.committed, isFalse);
      expect(result.status, equals(ReleaseStatus.draft));
      expect(result.modules.map((m) => m.versionCode), equals([65, 66]));
      expect(gateway.createdCount, equals(0));
    });
  });
}
