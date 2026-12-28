import 'package:args/command_runner.dart';
import 'package:io/io.dart' show ExitCode;
import 'package:storeship/src/application/inspect_status_use_case.dart';
import 'package:storeship/src/cli/cli_context.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';

/// Displays configured store listings and active release tracks from Google Play Console.
final class StatusCommand extends Command<int> {
  /// Creates a [StatusCommand] bound to [context].
  StatusCommand(this.context);

  /// Shared CLI context.
  final CliContext context;

  @override
  String get name => 'status';

  @override
  String get description =>
      'Inspect live store listings and release tracks on Google Play Console.';

  @override
  Future<int> run() async {
    final config = context.loadConfig(globalResults);
    final play = config.play;
    if (play == null) {
      throw const StoreshipConfigException(
        'No "play" target configuration found in storeship.yaml.',
      );
    }

    final bundle = await context.openPlayGateway(play, globalResults);
    try {
      final report = await InspectStatusUseCase(
        sessionManager: bundle.sessionManager,
        listingGateway: bundle.listingGateway,
        releaseGateway: bundle.releaseGateway,
      ).execute(config);

      context.reporterFor(globalResults).reportStatus(report);
      return ExitCode.success.code;
    } finally {
      bundle.close();
    }
  }
}
