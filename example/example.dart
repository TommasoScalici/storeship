import 'dart:io';

import 'package:storeship/storeship.dart';

/// Demonstrates loading a `storeship.yaml` file and running offline validation.
void main() {
  const loader = YamlStoreshipConfigLoader();
  final config = loader.load('example/alnetto_storeship.yaml');

  const distributionReader = FileDistributionReader();
  const versionReader = FilePubspecVersionReader();

  const validateAssets = ValidateAssetsUseCase(distributionReader: distributionReader);
  const validateReleaseNotes = ValidateReleaseNotesUseCase(
    distributionReader: distributionReader,
    versionReader: versionReader,
  );
  const checkVersion = CheckVersionUseCase(versionReader: versionReader);

  final report = validateAssets
      .execute(config)
      .merge(validateReleaseNotes.execute(config))
      .merge(checkVersion.execute(config));

  for (final issue in report.issues) {
    stdout.writeln('[${issue.severity.name.toUpperCase()}] ${issue.code}: ${issue.message}');
  }
}
