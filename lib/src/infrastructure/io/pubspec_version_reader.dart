import 'package:file/file.dart';
import 'package:file/local.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';
import 'package:storeship/src/domain/ports/pubspec_version_reader.dart';
import 'package:storeship/src/domain/value_objects/semantic_version.dart';
import 'package:yaml/yaml.dart';

/// File-backed [PubspecVersionReader] parsing `version` via `package:yaml`.
final class FilePubspecVersionReader implements PubspecVersionReader {
  /// Creates a [FilePubspecVersionReader] using [fileSystem].
  const FilePubspecVersionReader({FileSystem fileSystem = const LocalFileSystem()})
    : _fileSystem = fileSystem;

  final FileSystem _fileSystem;

  @override
  SemanticVersion readVersion(String pubspecPath) {
    final file = _fileSystem.file(pubspecPath);
    if (!file.existsSync()) {
      throw StoreshipConfigException('Cannot locate pubspec.yaml.', path: pubspecPath);
    }

    final Object? parsed;
    try {
      parsed = loadYaml(file.readAsStringSync());
    } on YamlException catch (error) {
      throw StoreshipConfigException(
        'Failed to parse pubspec.yaml: ${error.message}',
        path: pubspecPath,
      );
    }

    if (parsed is! YamlMap) {
      throw StoreshipConfigException('pubspec.yaml must be a YAML mapping.', path: pubspecPath);
    }

    final Object? rawVersion = parsed['version'];
    if (rawVersion is! String || rawVersion.trim().isEmpty) {
      throw StoreshipConfigException(
        'pubspec.yaml is missing a string "version" field.',
        path: pubspecPath,
      );
    }

    try {
      return SemanticVersion.parse(rawVersion);
    } on StoreshipFormatException catch (error) {
      throw StoreshipConfigException(error.message, path: pubspecPath);
    }
  }
}
