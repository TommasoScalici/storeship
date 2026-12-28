import 'package:args/args.dart';
import 'package:file/file.dart';
import 'package:file/local.dart';
import 'package:meta/meta.dart';
import 'package:storeship/src/cli/output/cli_reporter.dart';
import 'package:storeship/src/cli/output/console_reporter.dart';
import 'package:storeship/src/cli/output/json_reporter.dart';
import 'package:storeship/src/domain/entities/play_image_type.dart';
import 'package:storeship/src/domain/entities/release_spec.dart';
import 'package:storeship/src/domain/entities/release_track_status.dart';
import 'package:storeship/src/domain/entities/store_listing.dart';
import 'package:storeship/src/domain/entities/storeship_config.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';
import 'package:storeship/src/domain/ports/command_executor.dart';
import 'package:storeship/src/domain/ports/store_listing_gateway.dart';
import 'package:storeship/src/domain/ports/store_media_gateway.dart';
import 'package:storeship/src/domain/ports/store_release_gateway.dart';
import 'package:storeship/src/domain/ports/store_session.dart';
import 'package:storeship/src/domain/value_objects/locale_code.dart';
import 'package:storeship/src/domain/value_objects/rollout_fraction.dart';
import 'package:storeship/src/infrastructure/config/yaml_storeship_config_loader.dart';
import 'package:storeship/src/infrastructure/io/distribution_directory_reader.dart';
import 'package:storeship/src/infrastructure/io/distribution_directory_writer.dart';
import 'package:storeship/src/infrastructure/io/process_command_executor.dart';
import 'package:storeship/src/infrastructure/io/pubspec_version_reader.dart';
import 'package:storeship/src/infrastructure/io/pubspec_version_writer.dart';
import 'package:storeship/src/infrastructure/play/google_play_credentials_resolver.dart';
import 'package:storeship/src/infrastructure/play/google_play_publisher_client.dart';
import 'package:storeship/src/infrastructure/play/google_play_store_gateway.dart';

/// Bundle of store gateway ports and a cleanup callback for remote CLI commands.
@immutable
final class StoreGatewayBundle {
  /// Creates a [StoreGatewayBundle].
  const StoreGatewayBundle({
    required this.sessionManager,
    required this.listingGateway,
    required this.mediaGateway,
    required this.releaseGateway,
    required this.close,
  });

  /// Creates an offline no-op [StoreGatewayBundle] for `--dry-run` invocations.
  factory StoreGatewayBundle.dryRunNoOp() {
    const gateway = _DryRunNoOpGateway();
    return const StoreGatewayBundle(
      sessionManager: gateway,
      listingGateway: gateway,
      mediaGateway: gateway,
      releaseGateway: gateway,
      close: _noOpClose,
    );
  }

  static void _noOpClose() {}

  /// Edit session manager.
  final StoreSessionManager sessionManager;

  /// Store listing gateway.
  final StoreListingGateway listingGateway;

  /// Store media gateway.
  final StoreMediaGateway mediaGateway;

  /// Store release gateway.
  final StoreReleaseGateway releaseGateway;

  /// Releases underlying HTTP/auth resources.
  final void Function() close;
}

/// Factory creating an authenticated [StoreGatewayBundle] for [playConfig].
typedef StoreGatewayFactory =
    Future<StoreGatewayBundle> Function(
      PlayTargetConfig playConfig,
      String? explicitCredentialsPath,
    );

/// Shared dependency container and helper methods for `storeship` CLI commands.
final class CliContext {
  /// Creates a [CliContext].
  CliContext({
    required this.packageVersion,
    required this.out,
    required this.err,
    this.fileSystem = const LocalFileSystem(),
    this.commandExecutor = const ProcessCommandExecutor(),
    GooglePlayCredentialsResolver? credentialsResolver,
    StoreGatewayFactory? gatewayFactory,
  }) : credentialsResolver =
           credentialsResolver ?? GooglePlayCredentialsResolver(fileSystem: fileSystem),
       _gatewayFactory = gatewayFactory;

  /// Current `storeship` CLI version string.
  final String packageVersion;

  /// Standard output sink.
  final StringSink out;

  /// Standard error sink.
  final StringSink err;

  /// File system abstraction (defaults to [LocalFileSystem]).
  final FileSystem fileSystem;

  /// Command executor for `generate_commands` hooks.
  final CommandExecutor commandExecutor;

  /// Google Play credentials resolver.
  final GooglePlayCredentialsResolver credentialsResolver;

  final StoreGatewayFactory? _gatewayFactory;

  /// Distribution directory reader bound to [fileSystem].
  FileDistributionReader get distributionReader => FileDistributionReader(fileSystem: fileSystem);

  /// Distribution directory writer bound to [fileSystem].
  FileDistributionWriter get distributionWriter => FileDistributionWriter(fileSystem: fileSystem);

  /// `pubspec.yaml` version reader bound to [fileSystem].
  FilePubspecVersionReader get versionReader => FilePubspecVersionReader(fileSystem: fileSystem);

  /// `pubspec.yaml` version writer bound to [fileSystem].
  FilePubspecVersionWriter get versionWriter => FilePubspecVersionWriter(fileSystem: fileSystem);

  /// Returns a [CliReporter] matching `--json` in [globalResults] or [commandResults].
  CliReporter reporterFor(ArgResults? globalResults, [ArgResults? commandResults]) {
    final isJson = _resolveFlag('json', globalResults, commandResults);
    return isJson ? JsonReporter(out: out, err: err) : ConsoleReporter(out: out, err: err);
  }

  /// Whether `--verbose` was passed in [globalResults] or [commandResults].
  bool isVerbose(ArgResults? globalResults, [ArgResults? commandResults]) =>
      _resolveFlag('verbose', globalResults, commandResults);

  /// Effective `--credentials` path from [globalResults] or [commandResults].
  String? effectiveCredentialsPath(ArgResults? globalResults, [ArgResults? commandResults]) =>
      _resolveOption('credentials', globalResults, commandResults);

  /// Loads and validates [StoreshipConfig] from `--config` (default `storeship.yaml`).
  StoreshipConfig loadConfig(ArgResults? globalResults, [ArgResults? commandResults]) {
    final configPath = _resolveOption('config', globalResults, commandResults) ?? 'storeship.yaml';
    final target = _resolveOption('target', globalResults, commandResults) ?? 'play';
    if (target != 'play') {
      throw StoreshipConfigException('Unsupported target "$target". Only "play" is supported.');
    }
    return YamlStoreshipConfigLoader(fileSystem: fileSystem).load(configPath);
  }

  /// Opens an authenticated [StoreGatewayBundle] for [playConfig].
  Future<StoreGatewayBundle> openPlayGateway(
    PlayTargetConfig playConfig,
    ArgResults? globalResults, [
    ArgResults? commandResults,
  ]) async {
    final explicitPath = effectiveCredentialsPath(globalResults, commandResults);
    final customFactory = _gatewayFactory;
    if (customFactory != null) {
      return await customFactory(playConfig, explicitPath);
    }

    final authClient = await credentialsResolver.resolveClient(
      explicitPath: explicitPath,
      configPaths: playConfig.credentialsPaths,
    );
    final client = GooglePlayPublisherClient(
      packageName: playConfig.packageName,
      authClient: authClient,
      fileSystem: fileSystem,
    );
    final gateway = GooglePlayStoreGateway(client: client);
    return StoreGatewayBundle(
      sessionManager: gateway,
      listingGateway: gateway,
      mediaGateway: gateway,
      releaseGateway: gateway,
      close: client.close,
    );
  }

  String? _resolveOption(String name, ArgResults? globalResults, ArgResults? commandResults) {
    if (commandResults != null && commandResults.wasParsed(name)) {
      return commandResults.option(name);
    }
    return globalResults?.option(name);
  }

  bool _resolveFlag(String name, ArgResults? globalResults, ArgResults? commandResults) =>
      (commandResults != null && commandResults.wasParsed(name) && commandResults.flag(name)) ||
      (globalResults?.flag(name) ?? false);
}

final class _DryRunNoOpGateway
    implements StoreSessionManager, StoreListingGateway, StoreMediaGateway, StoreReleaseGateway {
  const _DryRunNoOpGateway();

  @override
  Future<StoreSession> createSession(String packageName) =>
      throw UnimplementedError('Dry-run must not open remote sessions.');

  @override
  Future<void> commitSession(StoreSession session, {bool changesNotSentForReview = false}) =>
      throw UnimplementedError('Dry-run must not commit remote sessions.');

  @override
  Future<void> deleteSession(StoreSession session) =>
      throw UnimplementedError('Dry-run must not delete remote sessions.');

  @override
  Future<List<StoreListing>> getListings(StoreSession session) => throw UnimplementedError();

  @override
  Future<void> updateListing(StoreSession session, StoreListing listing) =>
      throw UnimplementedError();

  @override
  Future<void> deleteAllImages(
    StoreSession session, {
    required LocaleCode locale,
    required PlayImageType imageType,
  }) => throw UnimplementedError();

  @override
  Future<void> uploadImage(
    StoreSession session, {
    required LocaleCode locale,
    required PlayImageType imageType,
    required String filePath,
  }) => throw UnimplementedError();

  @override
  Future<List<ReleaseTrackStatus>> getTracks(StoreSession session) => throw UnimplementedError();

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
