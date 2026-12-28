import 'package:meta/meta.dart';

/// Output captured from running an external command.
@immutable
final class CommandResult {
  /// Creates a [CommandResult].
  const CommandResult({required this.exitCode, required this.stdout, required this.stderr});

  /// Process exit code (`0` indicates success).
  final int exitCode;

  /// Captured standard output.
  final String stdout;

  /// Captured standard error.
  final String stderr;

  /// Whether the command exited with status `0`.
  bool get isSuccess => exitCode == 0;
}

/// Port for executing external commands such as screenshot generators.
abstract interface class CommandExecutor {
  /// Runs [command] optionally inside [workingDirectory].
  Future<CommandResult> run(String command, {String? workingDirectory});
}
