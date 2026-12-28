import 'package:args/command_runner.dart';
import 'package:io/io.dart' show ExitCode;
import 'package:storeship/src/application/sync_metadata_use_case.dart';
import 'package:storeship/src/application/validate_assets_use_case.dart';
import 'package:storeship/src/cli/cli_context.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';
import 'package:storeship/src/domain/value_objects/locale_code.dart';

/// Synchronizes localized store listings and graphic assets to Google Play Console.
final class SyncCommand extends Command<int> {
  /// Creates a [SyncCommand] bound to [context].
  SyncCommand(this.context) {
    argParser
      ..addFlag(
        'listings',
        negatable: false,
        help: 'Synchronize localized text listings (title, short and full description).',
      )
      ..addFlag(
        'images',
        negatable: false,
        help: 'Synchronize icons, feature graphics, and screenshots (including wearScreenshots).',
      )
      ..addFlag(
        'generate',
        negatable: false,
        help: 'Run configured generate_commands before validating and syncing.',
      )
      ..addFlag(
        'dry-run',
        negatable: false,
        help: 'Validate and compute sync plan without committing remote changes.',
      )
      ..addFlag(
        'changes-not-sent-for-review',
        negatable: false,
        help: 'Commit edits without sending changes directly for Play Store review.',
      )
      ..addMultiOption('locale', help: 'Filter sync to one or more BCP-47 locales.');
  }

  /// Shared CLI context.
  final CliContext context;

  @override
  String get name => 'sync';

  @override
  String get description => 'Synchronize store listings and/or graphics in an atomic edit.';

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

    final listingsFlag = results.flag('listings');
    final imagesFlag = results.flag('images');
    final syncListings = listingsFlag || !imagesFlag;
    final syncImages = imagesFlag || !listingsFlag;
    final generate = results.flag('generate');
    final dryRun = results.flag('dry-run');
    final changesNotSentForReview = results.flag('changes-not-sent-for-review');
    final rawLocales = results.multiOption('locale');
    final localesFilter = rawLocales.isEmpty
        ? null
        : rawLocales.map(LocaleCode.new).toList(growable: false);

    if (generate) {
      for (final hook in play.assets.generateCommands) {
        final commandResult = await context.commandExecutor.run(
          hook.command,
          workingDirectory: hook.workingDir,
        );
        if (!commandResult.isSuccess) {
          throw StoreshipConfigException(
            'Asset generation command failed (exit ${commandResult.exitCode}): '
                    '${hook.command}\n${commandResult.stderr}'
                .trim(),
          );
        }
      }
    }

    final bundle = dryRun
        ? StoreGatewayBundle.dryRunNoOp()
        : await context.openPlayGateway(play, globalResults);
    try {
      final reader = context.distributionReader;
      final result =
          await SyncMetadataUseCase(
            sessionManager: bundle.sessionManager,
            listingGateway: bundle.listingGateway,
            mediaGateway: bundle.mediaGateway,
            distributionReader: reader,
            validateAssetsUseCase: ValidateAssetsUseCase(distributionReader: reader),
          ).execute(
            config,
            syncListings: syncListings,
            syncImages: syncImages,
            dryRun: dryRun,
            changesNotSentForReview: changesNotSentForReview,
            localesFilter: localesFilter,
          );

      context.reporterFor(globalResults).reportSync(result);
      return ExitCode.success.code;
    } finally {
      bundle.close();
    }
  }
}
