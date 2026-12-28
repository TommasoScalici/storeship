import 'package:io/io.dart' show ExitCode;
import 'package:storeship/src/application/inspect_status_use_case.dart';
import 'package:storeship/src/cli/commands/storeship_command.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';

/// Displays configured store listings and active release tracks from Google Play Console.
final class StatusCommand extends StoreshipCommand {
  /// Creates a [StatusCommand] bound to [context].
  StatusCommand(super.context);

  @override
  String get name => 'status';

  @override
  String get description =>
      'Inspect live store listings and release tracks on Google Play Console.';

  @override
  Future<int> run() async {
    final config = loadConfig();
    final play = config.play;
    if (play == null) {
      throw const StoreshipConfigException(
        'No "play" target configuration found in storeship.yaml.',
      );
    }

    final bundle = await openPlayGateway(play);
    try {
      final report = await InspectStatusUseCase(
        sessionManager: bundle.sessionManager,
        listingGateway: bundle.listingGateway,
        releaseGateway: bundle.releaseGateway,
      ).execute(config);

      reporter.reportStatus(report);
      return ExitCode.success.code;
    } finally {
      bundle.close();
    }
  }
}
