import 'package:file/file.dart';
import 'package:file/local.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';
import 'package:storeship/src/domain/ports/pubspec_version_writer.dart';
import 'package:storeship/src/domain/value_objects/semantic_version.dart';

/// File-backed [PubspecVersionWriter] updating the top-level `version:` line.
final class FilePubspecVersionWriter implements PubspecVersionWriter {
  /// Creates a [FilePubspecVersionWriter] using [fileSystem].
  const FilePubspecVersionWriter({FileSystem fileSystem = const LocalFileSystem()})
    : _fileSystem = fileSystem;

  static final RegExp _versionLineRegex = RegExp(r'^version:\s*[^\r\n]+', multiLine: true);

  final FileSystem _fileSystem;

  @override
  void writeVersion(String pubspecPath, SemanticVersion version) {
    final file = _fileSystem.file(pubspecPath);
    if (!file.existsSync()) {
      throw StoreshipConfigException('Cannot locate pubspec.yaml.', path: pubspecPath);
    }

    final content = file.readAsStringSync();
    if (!_versionLineRegex.hasMatch(content)) {
      throw StoreshipConfigException(
        'pubspec.yaml is missing a top-level "version:" field.',
        path: pubspecPath,
      );
    }

    final updated = content.replaceFirst(_versionLineRegex, 'version: $version');
    file.writeAsStringSync(updated);
  }
}
