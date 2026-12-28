import 'package:storeship/src/domain/value_objects/semantic_version.dart';

/// Port for reading the canonical semantic version from a module's `pubspec.yaml`.
abstract interface class PubspecVersionReader {
  /// Reads and parses the `version` field from [pubspecPath].
  SemanticVersion readVersion(String pubspecPath);
}
