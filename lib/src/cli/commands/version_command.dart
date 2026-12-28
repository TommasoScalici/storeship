import 'package:args/command_runner.dart';
import 'package:io/io.dart' show ExitCode;
import 'package:storeship/src/application/check_version_use_case.dart';
import 'package:storeship/src/application/manage_version_use_case.dart';
import 'package:storeship/src/cli/cli_context.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';

/// Parent command for inspecting, validating, and bumping module versions.
final class VersionCommand extends Command<int> {
  /// Creates a [VersionCommand] bound to [context].
  VersionCommand(this.context) {
    addSubcommand(_VersionCheckSubcommand(context));
    addSubcommand(_VersionPrintBuildNumberSubcommand(context));
    addSubcommand(_VersionBumpSubcommand(context));
  }

  /// Shared CLI context.
  final CliContext context;

  @override
  String get name => 'version';

  @override
  String get description => 'Inspect, validate, and update module versions and build numbers.';
}

final class _VersionCheckSubcommand extends Command<int> {
  _VersionCheckSubcommand(this.context);

  final CliContext context;

  @override
  String get name => 'check';

  @override
  String get description =>
      'Check versionName alignment and versionCode uniqueness across modules.';

  @override
  Future<int> run() async {
    final config = context.loadConfig(globalResults);
    final manage = ManageVersionUseCase(
      versionReader: context.versionReader,
      versionWriter: context.versionWriter,
    );
    final modules = manage.readAllModuleVersions(config);
    final report = CheckVersionUseCase(versionReader: context.versionReader).execute(config);

    context.reporterFor(globalResults).reportVersionCheck(modules, report);
    return report.isValid ? ExitCode.success.code : ExitCode.data.code;
  }
}

final class _VersionPrintBuildNumberSubcommand extends Command<int> {
  _VersionPrintBuildNumberSubcommand(this.context) {
    argParser.addOption(
      'module',
      help: 'Module name (required when multiple modules are configured).',
    );
  }

  final CliContext context;

  @override
  String get name => 'print-build-number';

  @override
  String get description => 'Print the Android +buildNumber (versionCode) for a module.';

  @override
  Future<int> run() async {
    final config = context.loadConfig(globalResults);
    final moduleName = argResults!.option('module');
    final module = ManageVersionUseCase(
      versionReader: context.versionReader,
      versionWriter: context.versionWriter,
    ).readModuleVersion(config, moduleName: moduleName);

    if (!module.version.hasExplicitBuildNumber) {
      throw StoreshipConfigException(
        'Module "${module.moduleName}" (${module.version}) does not declare an explicit '
        '+buildNumber.',
        path: module.pubspecPath,
      );
    }

    context.reporterFor(globalResults).reportBuildNumber(module);
    return ExitCode.success.code;
  }
}

final class _VersionBumpSubcommand extends Command<int> {
  _VersionBumpSubcommand(this.context) {
    argParser
      ..addOption('version', help: 'New semantic version X.Y.Z to set on selected modules.')
      ..addFlag(
        'increment-build',
        defaultsTo: true,
        help: 'Assign sequential unique +buildNumber values across selected modules.',
      )
      ..addMultiOption(
        'module',
        help: 'Target module(s) to bump (defaults to all configured modules).',
      );
  }

  final CliContext context;

  @override
  String get name => 'bump';

  @override
  String get description => 'Bump versionName and/or +buildNumber across one or more modules.';

  @override
  Future<int> run() async {
    final results = argResults!;
    final config = context.loadConfig(globalResults);
    final updated =
        ManageVersionUseCase(
          versionReader: context.versionReader,
          versionWriter: context.versionWriter,
        ).bumpVersions(
          config,
          versionName: results.option('version'),
          incrementBuild: results.flag('increment-build'),
          moduleNames: results.multiOption('module'),
        );

    context.reporterFor(globalResults).reportVersionBump(updated);
    return ExitCode.success.code;
  }
}
