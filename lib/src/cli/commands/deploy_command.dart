import 'package:args/command_runner.dart';
import 'package:io/io.dart' show ExitCode;
import 'package:storeship/src/application/check_version_use_case.dart';
import 'package:storeship/src/application/deploy_release_use_case.dart';
import 'package:storeship/src/application/validate_release_notes_use_case.dart';
import 'package:storeship/src/cli/cli_context.dart';
import 'package:storeship/src/domain/entities/release_spec.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';
import 'package:storeship/src/domain/value_objects/rollout_fraction.dart';

/// Deploys one or more Android App Bundles and release notes to Google Play Console.
final class DeployCommand extends Command<int> {
  /// Creates a [DeployCommand] bound to [context].
  DeployCommand(this.context) {
    argParser
      ..addOption(
        'track',
        mandatory: true,
        allowed: const ['internal', 'alpha', 'beta', 'production'],
        help: 'Target base release track (internal, alpha, beta, production).',
      )
      ..addMultiOption(
        'module',
        defaultsTo: const ['all'],
        help: 'Target module(s) to deploy, or "all" for every configured module.',
      )
      ..addOption('rollout', defaultsTo: '1.0', help: 'Staged rollout fraction in (0.0, 1.0].')
      ..addFlag('draft', negatable: false, help: 'Upload the release in draft status.')
      ..addFlag(
        'dry-run',
        negatable: false,
        help: 'Run pre-flight checks and print deployment plan without uploading.',
      )
      ..addFlag(
        'changes-not-sent-for-review',
        negatable: false,
        help: 'Commit edits without sending changes directly for Play Store review.',
      );
  }

  /// Shared CLI context.
  final CliContext context;

  @override
  String get name => 'deploy';

  @override
  String get description =>
      'Upload .aab bundle(s), ProGuard/R8 mapping, and release notes to Google Play.';

  @override
  Future<int> run() async {
    final results = argResults!;
    final config = context.loadConfig(globalResults);
    final play = config.play;
    if (play == null) {
      throw const StoreshipConfigException(
        'No "play" target configuration found in storeship.yaml.',
      );
    }

    final track = results.option('track')!;
    final rawModules = results.multiOption('module');
    final moduleNames = rawModules.contains('all') ? const <String>[] : rawModules;
    final rawRollout = results.option('rollout')!;
    final parsedRollout = double.tryParse(rawRollout);
    if (parsedRollout == null) {
      throw StoreshipFormatException('Invalid rollout value "$rawRollout". Expected a number.');
    }
    final rollout = RolloutFraction(parsedRollout);
    final isDraft = results.flag('draft');
    final dryRun = results.flag('dry-run');
    final changesNotSentForReview = results.flag('changes-not-sent-for-review');

    final bundle = dryRun
        ? StoreGatewayBundle.dryRunNoOp()
        : await context.openPlayGateway(play, globalResults);
    try {
      final distributionReader = context.distributionReader;
      final versionReader = context.versionReader;

      final result =
          await DeployReleaseUseCase(
            sessionManager: bundle.sessionManager,
            releaseGateway: bundle.releaseGateway,
            distributionReader: distributionReader,
            versionReader: versionReader,
            checkVersionUseCase: CheckVersionUseCase(versionReader: versionReader),
            validateReleaseNotesUseCase: ValidateReleaseNotesUseCase(
              distributionReader: distributionReader,
              versionReader: versionReader,
            ),
          ).execute(
            config,
            ReleaseSpec(
              track: track,
              moduleNames: moduleNames,
              rollout: rollout,
              isDraft: isDraft,
              changesNotSentForReview: changesNotSentForReview,
              dryRun: dryRun,
            ),
          );

      context.reporterFor(globalResults).reportDeploy(result);
      return ExitCode.success.code;
    } finally {
      bundle.close();
    }
  }
}
