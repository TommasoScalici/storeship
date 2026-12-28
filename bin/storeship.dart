import 'dart:io';

import 'package:storeship/storeship.dart';

/// Entrypoint for the `storeship` CLI.
Future<void> main(List<String> args) async {
  exitCode = await StoreshipCliRunner().run(args);
}
