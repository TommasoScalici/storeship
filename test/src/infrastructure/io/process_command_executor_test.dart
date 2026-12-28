import 'dart:io';

import 'package:storeship/storeship.dart';
import 'package:test/test.dart';

void main() {
  group('ProcessCommandExecutor', () {
    const executor = ProcessCommandExecutor();

    test('executes multi-argument shell commands across platforms', () async {
      final result = await executor.run('echo hello world');

      expect(result.isSuccess, isTrue);
      expect(result.exitCode, equals(0));
      expect(result.stdout.trim(), equals('hello world'));
    });

    test('returns non-zero exit code when command fails', () async {
      final failingCommand = Platform.isWindows ? 'exit /b 7' : 'exit 7';
      final result = await executor.run(failingCommand);

      expect(result.isSuccess, isFalse);
      expect(result.exitCode, equals(7));
    });
  });
}
