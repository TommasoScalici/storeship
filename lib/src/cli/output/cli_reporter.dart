import 'package:storeship/src/application/deploy_release_use_case.dart';
import 'package:storeship/src/application/inspect_status_use_case.dart';
import 'package:storeship/src/application/pull_listings_use_case.dart';
import 'package:storeship/src/application/sync_metadata_use_case.dart';
import 'package:storeship/src/domain/entities/module_version_info.dart';
import 'package:storeship/src/domain/entities/validation_report.dart';

/// Abstraction for formatting `storeship` CLI command output and errors.
abstract interface class CliReporter {
  /// Reports `storeship init` output.
  void reportInit({required String outputPath, required List<String> detectedModules});

  /// Reports offline validation results.
  void reportValidation(ValidationReport report, {bool verbose = false});

  /// Reports remote store listing and track status.
  void reportStatus(StoreStatusReport status);

  /// Reports `storeship pull` results.
  void reportPull(PullListingsResult result);

  /// Reports `storeship sync` results.
  void reportSync(SyncMetadataResult result);

  /// Reports `storeship deploy` results.
  void reportDeploy(DeployReleaseResult result);

  /// Reports `storeship version check` results.
  void reportVersionCheck(List<ModuleVersionInfo> modules, ValidationReport report);

  /// Reports `storeship version print-build-number` output.
  void reportBuildNumber(ModuleVersionInfo module);

  /// Reports `storeship version bump` results.
  void reportVersionBump(List<ModuleVersionInfo> modules);

  /// Reports a CLI or domain error.
  void reportError(String message, {String? code});
}
