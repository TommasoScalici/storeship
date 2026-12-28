import 'package:args/command_runner.dart';
import 'package:io/io.dart' show ExitCode;
import 'package:storeship/src/application/pull_listings_use_case.dart';
import 'package:storeship/src/cli/cli_context.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';
import 'package:storeship/src/domain/value_objects/locale_code.dart';

/// Downloads live localized store listings from Google Play Console into `distribution_dir`.
final class PullCommand extends Command<int> {
  /// Creates a [PullCommand] bound to [context].
  PullCommand(this.context) {
    argParser.addMultiOption(
      'locale',
      help: 'Filter pulled listings to one or more BCP-47 locales.',
    );
  }

  /// Shared CLI context.
  final CliContext context;

  @override
  String get name => 'pull';

  @override
  String get description => 'Download live localized store listings into distribution_dir.';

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

    final rawLocales = results.multiOption('locale');
    final localesFilter = rawLocales.isEmpty
        ? null
        : rawLocales.map(LocaleCode.new).toList(growable: false);

    final bundle = await context.openPlayGateway(play, globalResults);
    try {
      final result = await PullListingsUseCase(
        sessionManager: bundle.sessionManager,
        listingGateway: bundle.listingGateway,
        distributionWriter: context.distributionWriter,
      ).execute(config, localesFilter: localesFilter);

      context.reporterFor(globalResults).reportPull(result);
      return ExitCode.success.code;
    } finally {
      bundle.close();
    }
  }
}
