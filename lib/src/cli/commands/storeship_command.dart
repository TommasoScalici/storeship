import 'package:args/command_runner.dart';
import 'package:storeship/src/cli/cli_context.dart';
import 'package:storeship/src/cli/output/cli_reporter.dart';
import 'package:storeship/src/domain/entities/storeship_config.dart';

/// Base class for `storeship` subcommands supporting common options both before
/// and after the subcommand name.
abstract base class StoreshipCommand extends Command<int> {
  /// Creates a [StoreshipCommand] bound to [context] and registers common options.
  StoreshipCommand(this.context) {
    argParser
      ..addOption('config', abbr: 'c', help: 'Path to the storeship.yaml configuration file.')
      ..addOption('target', help: 'Target store provider (currently "play").')
      ..addOption(
        'credentials',
        help: 'Explicit path to Google Play service account JSON credentials.',
      )
      ..addFlag('json', negatable: false, help: 'Emit machine-readable JSON output.')
      ..addFlag('verbose', abbr: 'v', negatable: false, help: 'Print detailed diagnostic output.');
  }

  /// Shared CLI context.
  final CliContext context;

  /// Effective output reporter honoring `--json` whether passed globally or on this command.
  CliReporter get reporter => context.reporterFor(globalResults, argResults);

  /// Whether `--verbose` was passed globally or on this command.
  bool get verbose => context.isVerbose(globalResults, argResults);

  /// Effective `--credentials` path passed globally or on this command.
  String? get credentialsPath => context.effectiveCredentialsPath(globalResults, argResults);

  /// Loads [StoreshipConfig] using `--config` and `--target` from global or command args.
  StoreshipConfig loadConfig() => context.loadConfig(globalResults, argResults);

  /// Opens an authenticated [StoreGatewayBundle] for [playConfig].
  Future<StoreGatewayBundle> openPlayGateway(PlayTargetConfig playConfig) =>
      context.openPlayGateway(playConfig, globalResults, argResults);
}
