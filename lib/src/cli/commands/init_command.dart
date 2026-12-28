import 'package:args/command_runner.dart';
import 'package:io/io.dart' show ExitCode;
import 'package:storeship/src/cli/cli_context.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';

/// Generates a starter `storeship.yaml` by inspecting the current workspace.
final class InitCommand extends Command<int> {
  /// Creates an [InitCommand] bound to [context].
  InitCommand(this.context) {
    argParser
      ..addOption(
        'output',
        abbr: 'o',
        defaultsTo: 'storeship.yaml',
        help: 'Output path for the generated configuration file.',
      )
      ..addFlag(
        'force',
        abbr: 'f',
        negatable: false,
        help: 'Overwrite an existing configuration file.',
      );
  }

  /// Shared CLI context.
  final CliContext context;

  @override
  String get name => 'init';

  @override
  String get description => 'Generate a starter storeship.yaml for the current workspace.';

  @override
  Future<int> run() async {
    final results = argResults!;
    final outputPath = results.option('output')!;
    final force = results.flag('force');
    final fs = context.fileSystem;
    final p = fs.path;

    final outputFile = fs.file(outputPath);
    if (outputFile.existsSync() && !force) {
      throw StoreshipConfigException(
        'Configuration file already exists. Pass --force to overwrite.',
        path: outputPath,
      );
    }

    final detectedModules = <String>[];
    final hasMobile = fs.file(p.join('mobile', 'pubspec.yaml')).existsSync();
    final hasWearable = fs.file(p.join('wearable', 'pubspec.yaml')).existsSync();
    final hasRootPubspec = fs.file('pubspec.yaml').existsSync();

    if (hasMobile) detectedModules.add('mobile');
    if (hasWearable) detectedModules.add('wearable');
    if (detectedModules.isEmpty && hasRootPubspec) {
      detectedModules.add('mobile');
    }

    final buffer = StringBuffer()
      ..writeln(
        '# yaml-language-server: '
        r'$schema=https://raw.githubusercontent.com/TommasoScalici/storeship/main/schema/storeship.schema.json',
      )
      ..writeln('app_name: My App')
      ..writeln('locales: [it-IT, en-US]')
      ..writeln()
      ..writeln('play:')
      ..writeln('  package_name: com.example.app')
      ..writeln('  distribution_dir: distribution/play_store')
      ..writeln('  whatsnew_dir: distribution/whatsnew')
      ..writeln('  modules:');

    if (hasMobile && hasWearable) {
      buffer
        ..writeln('    mobile:')
        ..writeln('      pubspec: mobile/pubspec.yaml')
        ..writeln('      track_prefix: ""')
        ..writeln('      aab_path: mobile/build/app/outputs/bundle/release/app-release.aab')
        ..writeln('      mapping_path: mobile/build/app/outputs/mapping/release/mapping.txt')
        ..writeln('    wearable:')
        ..writeln('      pubspec: wearable/pubspec.yaml')
        ..writeln('      track_prefix: "wear:"')
        ..writeln('      aab_path: wearable/build/app/outputs/bundle/release/app-release.aab')
        ..writeln('      mapping_path: wearable/build/app/outputs/mapping/release/mapping.txt');
    } else {
      buffer
        ..writeln('    mobile:')
        ..writeln('      pubspec: pubspec.yaml')
        ..writeln('      track_prefix: ""')
        ..writeln('      aab_path: build/app/outputs/bundle/release/app-release.aab')
        ..writeln('      mapping_path: build/app/outputs/mapping/release/mapping.txt');
    }

    outputFile
      ..createSync(recursive: true)
      ..writeAsStringSync(buffer.toString());

    context
        .reporterFor(globalResults)
        .reportInit(outputPath: outputPath, detectedModules: detectedModules);
    return ExitCode.success.code;
  }
}
