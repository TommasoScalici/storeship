import 'dart:convert';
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

final class _FakeCliGateway
    implements StoreSessionManager, StoreListingGateway, StoreMediaGateway, StoreReleaseGateway {
  int closedCount = 0;
  int committedCount = 0;
  final List<String> updatedTracks = [];

  @override
  Future<StoreSession> createSession(String packageName) async =>
      _FakeSession('edit-cli', packageName);

  @override
  Future<void> commitSession(StoreSession session, {bool changesNotSentForReview = false}) async {
    committedCount++;
  }

  @override
  Future<void> deleteSession(StoreSession session) async {}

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
  Future<void> updateListing(StoreSession session, StoreListing listing) async {}

  @override
  Future<void> deleteAllImages(
    StoreSession session, {
    required LocaleCode locale,
    required PlayImageType imageType,
  }) async {}

  @override
  Future<void> uploadImage(
    StoreSession session, {
    required LocaleCode locale,
    required PlayImageType imageType,
    required String filePath,
  }) async {}

  @override
  Future<List<ReleaseTrackStatus>> getTracks(StoreSession session) async => const [
    ReleaseTrackStatus(
      track: 'wear:internal',
      releases: [
        TrackReleaseInfo(status: 'completed', versionCodes: [66]),
      ],
    ),
  ];

  @override
  Future<int> uploadBundle(StoreSession session, String aabPath) async => 65;

  @override
  Future<void> uploadDeobfuscationFile(
    StoreSession session, {
    required int versionCode,
    required String mappingPath,
  }) async {}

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
    updatedTracks.add(trackName);
  }
}

final class _FakeCommandExecutor implements CommandExecutor {
  final List<String> commands = [];

  @override
  Future<CommandResult> run(String command, {String? workingDirectory}) async {
    commands.add(command);
    return const CommandResult(exitCode: 0, stdout: 'ok', stderr: '');
  }
}

void _seedWorkspace(FileSystem fs) {
  fs.file('/repo/storeship.yaml')
    ..createSync(recursive: true)
    ..writeAsStringSync('''
app_name: Codice Fiscale
locales: [it-IT]
play:
  package_name: tommasoscalici.taxcode
  distribution_dir: distribution/play_store
  whatsnew_dir: distribution/whatsnew
  modules:
    mobile:
      pubspec: mobile/pubspec.yaml
      track_prefix: ""
      aab_path: mobile/app-release.aab
    wearable:
      pubspec: wearable/pubspec.yaml
      track_prefix: "wear:"
      aab_path: wearable/app-release.aab
  assets:
    icon:
      dimensions: [512, 512]
    generate_commands:
      - command: flutter test test/gen.dart
''');

  fs.file('/repo/mobile/pubspec.yaml')
    ..createSync(recursive: true)
    ..writeAsStringSync('name: mobile\nversion: 2.2.1+65\n');
  fs.file('/repo/wearable/pubspec.yaml')
    ..createSync(recursive: true)
    ..writeAsStringSync('name: wearable\nversion: 2.2.1+66\n');
  fs.file('/repo/mobile/app-release.aab')
    ..createSync(recursive: true)
    ..writeAsBytesSync([1, 2]);
  fs.file('/repo/wearable/app-release.aab')
    ..createSync(recursive: true)
    ..writeAsBytesSync([3, 4]);
  fs.file('/repo/distribution/whatsnew/whatsnew-it-IT')
    ..createSync(recursive: true)
    ..writeAsStringSync('- Release notes');
  fs.file('/repo/distribution/play_store/it-IT/title.txt')
    ..createSync(recursive: true)
    ..writeAsStringSync('Codice Fiscale');
  fs.file('/repo/distribution/play_store/it-IT/short_description.txt')
    ..createSync(recursive: true)
    ..writeAsStringSync('Calcolo rapido');
  fs.file('/repo/distribution/play_store/it-IT/full_description.txt')
    ..createSync(recursive: true)
    ..writeAsStringSync('Descrizione completa');
  fs.file('/repo/distribution/play_store/it-IT/images/icon.png')
    ..createSync(recursive: true)
    ..writeAsBytesSync(_pngBytes(width: 512, height: 512));
}

void main() {
  group('StoreshipCliRunner', () {
    late MemoryFileSystem fs;
    late StringBuffer out;
    late StringBuffer err;
    late _FakeCliGateway gateway;
    late _FakeCommandExecutor executor;
    late StoreshipCliRunner runner;

    setUp(() {
      fs = MemoryFileSystem();
      _seedWorkspace(fs);
      out = StringBuffer();
      err = StringBuffer();
      gateway = _FakeCliGateway();
      executor = _FakeCommandExecutor();
      runner = StoreshipCliRunner(
        out: out,
        err: err,
        fileSystem: fs,
        commandExecutor: executor,
        gatewayFactory: (_, _) async => StoreGatewayBundle(
          sessionManager: gateway,
          listingGateway: gateway,
          mediaGateway: gateway,
          releaseGateway: gateway,
          close: () => gateway.closedCount++,
        ),
      );
    });

    test('prints version and returns exit 0', () async {
      final code = await runner.run(['--version']);
      expect(code, equals(0));
      expect(out.toString().trim(), equals('storeship 0.0.1'));
      expect(err.toString(), isEmpty);
    });

    test('routes usage errors to stderr and returns exit 64', () async {
      final code = await runner.run(['unknown-cmd']);
      expect(code, equals(64));
      expect(out.toString(), isEmpty);
      expect(err.toString(), contains('Could not find a command named "unknown-cmd"'));
    });

    test('runs init and creates storeship.yaml', () async {
      fs.currentDirectory = fs.directory('/repo');
      final code = await runner.run(['init', '--output=/repo/new_storeship.yaml']);
      expect(code, equals(0));
      expect(fs.file('/repo/new_storeship.yaml').existsSync(), isTrue);
      expect(fs.file('/repo/new_storeship.yaml').readAsStringSync(), contains('wear:'));
    });

    test('runs validate with --json output', () async {
      final code = await runner.run(['--config=/repo/storeship.yaml', '--json', 'validate']);
      expect(code, equals(0));
      final payload = jsonDecode(out.toString()) as Map<String, Object?>;
      expect(payload['valid'], isTrue);
    });

    test('runs status and pull and closes gateway', () async {
      final statusCode = await runner.run(['--config=/repo/storeship.yaml', 'status']);
      expect(statusCode, equals(0));
      expect(out.toString(), contains('wear:internal'));

      out.clear();
      final pullCode = await runner.run(['--config=/repo/storeship.yaml', 'pull']);
      expect(pullCode, equals(0));
      expect(gateway.closedCount, equals(2));
    });

    test('runs sync --generate --dry-run offline without opening gateway', () async {
      final code = await runner.run([
        '--config=/repo/storeship.yaml',
        'sync',
        '--generate',
        '--dry-run',
      ]);
      expect(code, equals(0));
      expect(executor.commands, equals(['flutter test test/gen.dart']));
      expect(gateway.committedCount, equals(0));
      expect(out.toString(), contains('[DRY RUN]'));
    });

    test('runs deploy --track=production --rollout=0.2 across mobile and wearable', () async {
      final code = await runner.run([
        '--config=/repo/storeship.yaml',
        'deploy',
        '--track=production',
        '--rollout=0.2',
      ]);
      expect(code, equals(0));
      expect(gateway.committedCount, equals(1));
      expect(gateway.closedCount, equals(1));
      expect(gateway.updatedTracks, equals(['production', 'wear:production']));
    });

    test('runs version check, print-build-number, and bump', () async {
      final checkCode = await runner.run(['--config=/repo/storeship.yaml', 'version', 'check']);
      expect(checkCode, equals(0));

      out.clear();
      final buildCode = await runner.run([
        '--config=/repo/storeship.yaml',
        'version',
        'print-build-number',
        '--module=wearable',
      ]);
      expect(buildCode, equals(0));
      expect(out.toString().trim(), equals('66'));

      out.clear();
      final bumpCode = await runner.run([
        '--config=/repo/storeship.yaml',
        'version',
        'bump',
        '--version=2.3.0',
      ]);
      expect(bumpCode, equals(0));
      expect(out.toString(), contains('2.3.0+67'));
      expect(out.toString(), contains('2.3.0+68'));
    });

    test(
      'accepts common options (--config, --json) after subcommands and nested subcommands',
      () async {
        final validateCode = await runner.run([
          'validate',
          '--config=/repo/storeship.yaml',
          '--json',
        ]);
        expect(validateCode, equals(0));
        final payload = jsonDecode(out.toString()) as Map<String, Object?>;
        expect(payload['valid'], isTrue);

        out.clear();
        final buildCode = await runner.run([
          'version',
          'print-build-number',
          '--config=/repo/storeship.yaml',
          '--module=wearable',
        ]);
        expect(buildCode, equals(0));
        expect(out.toString().trim(), equals('66'));

        out.clear();
        final deployCode = await runner.run([
          'deploy',
          '--config=/repo/storeship.yaml',
          '--track=internal',
          '--dry-run',
        ]);
        expect(deployCode, equals(0));
        expect(out.toString(), contains('[DRY RUN]'));
      },
    );
  });
}
