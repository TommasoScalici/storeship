import 'dart:io';

import 'package:storeship/src/domain/ports/command_executor.dart';

/// OS process-backed [CommandExecutor] using `dart:io` [Process.run].
final class ProcessCommandExecutor implements CommandExecutor {
  /// Creates a [ProcessCommandExecutor].
  const ProcessCommandExecutor();

  @override
  Future<CommandResult> run(String command, {String? workingDirectory}) async {
    final result = await Process.run(
      command,
      const [],
      workingDirectory: workingDirectory,
      runInShell: true,
    );

    return CommandResult(
      exitCode: result.exitCode,
      stdout: result.stdout.toString(),
      stderr: result.stderr.toString(),
    );
  }
}
