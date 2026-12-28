import 'dart:io' show stderr, stdout;

import 'package:args/command_runner.dart';
import 'package:file/file.dart';
import 'package:file/local.dart';
import 'package:io/io.dart' show ExitCode;
import 'package:storeship/src/cli/cli_context.dart';
import 'package:storeship/src/cli/commands/deploy_command.dart';
import 'package:storeship/src/cli/commands/init_command.dart';
import 'package:storeship/src/cli/commands/pull_command.dart';
import 'package:storeship/src/cli/commands/status_command.dart';
import 'package:storeship/src/cli/commands/sync_command.dart';
import 'package:storeship/src/cli/commands/validate_command.dart';
import 'package:storeship/src/cli/commands/version_command.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';
import 'package:storeship/src/domain/ports/command_executor.dart';
import 'package:storeship/src/infrastructure/io/process_command_executor.dart';
import 'package:storeship/src/infrastructure/play/google_play_credentials_resolver.dart';

/// Top-level `CommandRunner` for the `storeship` CLI.
final class StoreshipCliRunner extends CommandRunner<int> {
  /// Creates a [StoreshipCliRunner] with optional dependency overrides for testing.
  StoreshipCliRunner({
    String packageVersion = '0.0.2',
    StringSink? out,
    StringSink? err,
    FileSystem fileSystem = const LocalFileSystem(),
    CommandExecutor commandExecutor = const ProcessCommandExecutor(),
    GooglePlayCredentialsResolver? credentialsResolver,
    StoreGatewayFactory? gatewayFactory,
  }) : _out = out ?? stdout,
       _err = err ?? stderr,
       super(
         'storeship',
         'Pure Dart CLI for Google Play release, metadata, and screenshot automation.',
       ) {
    _context = CliContext(
      packageVersion: packageVersion,
      out: _out,
      err: _err,
      fileSystem: fileSystem,
      commandExecutor: commandExecutor,
      credentialsResolver: credentialsResolver,
      gatewayFactory: gatewayFactory,
    );

    argParser
      ..addOption(
        'config',
        abbr: 'c',
        defaultsTo: 'storeship.yaml',
        help: 'Path to the storeship.yaml configuration file.',
      )
      ..addOption('target', defaultsTo: 'play', help: 'Target store provider (currently "play").')
      ..addOption(
        'credentials',
        help: 'Explicit path to Google Play service account JSON credentials.',
      )
      ..addFlag('json', negatable: false, help: 'Emit machine-readable JSON output.')
      ..addFlag('verbose', abbr: 'v', negatable: false, help: 'Print detailed diagnostic output.')
      ..addFlag('version', negatable: false, help: 'Print the storeship CLI version and exit.');

    addCommand(InitCommand(_context));
    addCommand(ValidateCommand(_context));
    addCommand(StatusCommand(_context));
    addCommand(PullCommand(_context));
    addCommand(SyncCommand(_context));
    addCommand(DeployCommand(_context));
    addCommand(VersionCommand(_context));
  }

  final StringSink _out;
  final StringSink _err;
  late final CliContext _context;

  @override
  Future<int> run(Iterable<String> args) async {
    try {
      final parsed = parse(args);
      if (parsed.flag('version')) {
        _out.writeln('storeship ${_context.packageVersion}');
        return ExitCode.success.code;
      }
      final result = await runCommand(parsed);
      return result ?? ExitCode.success.code;
    } on UsageException catch (error) {
      _err
        ..writeln(error.message)
        ..writeln(error.usage);
      return ExitCode.usage.code;
    } on FormatException catch (error) {
      _err
        ..writeln(error.message)
        ..writeln(usage);
      return ExitCode.usage.code;
    } on StoreshipValidationException catch (error) {
      final hasJsonFlag = args.contains('--json');
      final reporter = hasJsonFlag ? _context.reporterFor(null) : _context.reporterFor(null);
      if (hasJsonFlag) {
        _context.reporterFor(parse(['--json'])).reportValidation(error.report);
      } else {
        reporter.reportValidation(error.report);
      }
      return ExitCode.data.code;
    } on StoreshipConfigException catch (error) {
      _err.writeln(error.toString());
      return ExitCode.config.code;
    } on StoreshipAuthException catch (error) {
      _err.writeln(error.toString());
      return ExitCode.config.code;
    } on StoreshipFormatException catch (error) {
      _err.writeln(error.toString());
      return ExitCode.data.code;
    } on StoreshipApiException catch (error) {
      _err.writeln(error.toString());
      return ExitCode.software.code;
    }
  }
}
