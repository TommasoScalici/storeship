import 'dart:io';

import 'package:storeship/src/domain/ports/command_executor.dart';

/// OS process-backed [CommandExecutor] using the platform shell.
final class ProcessCommandExecutor implements CommandExecutor {
  /// Creates a [ProcessCommandExecutor].
  const ProcessCommandExecutor();

  @override
  Future<CommandResult> run(String command, {String? workingDirectory}) async {
    final (executable, arguments) = Platform.isWindows
        ? ('cmd', ['/c', command])
        : ('/bin/sh', ['-c', command]);

    final result = await Process.run(executable, arguments, workingDirectory: workingDirectory);

    return CommandResult(
      exitCode: result.exitCode,
      stdout: result.stdout.toString(),
      stderr: result.stderr.toString(),
    );
  }
}
