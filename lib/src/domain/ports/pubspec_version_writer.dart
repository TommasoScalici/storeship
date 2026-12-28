import 'package:storeship/src/domain/value_objects/semantic_version.dart';

/// Port for updating the `version` field in a module's `pubspec.yaml`.
abstract interface class PubspecVersionWriter {
  /// Writes [version] to the `version` field in [pubspecPath].
  void writeVersion(String pubspecPath, SemanticVersion version);
}
