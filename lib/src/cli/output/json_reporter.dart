import 'dart:convert';

import 'package:storeship/src/application/deploy_release_use_case.dart';
import 'package:storeship/src/application/inspect_status_use_case.dart';
import 'package:storeship/src/application/pull_listings_use_case.dart';
import 'package:storeship/src/application/sync_metadata_use_case.dart';
import 'package:storeship/src/cli/output/cli_reporter.dart';
import 'package:storeship/src/domain/entities/module_version_info.dart';
import 'package:storeship/src/domain/entities/validation_report.dart';

/// Machine-readable JSON [CliReporter].
final class JsonReporter implements CliReporter {
  /// Creates a [JsonReporter] writing JSON payloads to [out] and errors to [err].
  const JsonReporter({required this.out, required this.err});

  /// Sink for structured JSON command results.
  final StringSink out;

  /// Sink for structured JSON error payloads.
  final StringSink err;

  @override
  void reportInit({required String outputPath, required List<String> detectedModules}) {
    out.writeln(jsonEncode({'output_path': outputPath, 'detected_modules': detectedModules}));
  }

  @override
  void reportValidation(ValidationReport report, {bool verbose = false}) {
    out.writeln(jsonEncode(_validationToJson(report)));
  }

  @override
  void reportStatus(StoreStatusReport status) {
    out.writeln(
      jsonEncode({
        'package_name': status.packageName,
        'listings': status.listings
            .map(
              (l) => {
                'locale': l.locale.value,
                'title': l.title,
                'short_description': l.shortDescription,
                'full_description': l.fullDescription,
              },
            )
            .toList(growable: false),
        'tracks': status.tracks
            .map(
              (t) => {
                'track': t.track,
                'releases': t.releases
                    .map(
                      (r) => {
                        'name': r.name,
                        'status': r.status,
                        'version_codes': r.versionCodes,
                        'user_fraction': r.userFraction,
                      },
                    )
                    .toList(growable: false),
              },
            )
            .toList(growable: false),
      }),
    );
  }

  @override
  void reportPull(PullListingsResult result) {
    out.writeln(
      jsonEncode({
        'package_name': result.packageName,
        'pulled_locales': result.pulledLocales.map((l) => l.value).toList(growable: false),
        'skipped_remote_locales': result.skippedRemoteLocales
            .map((l) => l.value)
            .toList(growable: false),
      }),
    );
  }

  @override
  void reportSync(SyncMetadataResult result) {
    out.writeln(
      jsonEncode({
        'package_name': result.packageName,
        'synced_listings': result.syncedListings.map((l) => l.value).toList(growable: false),
        'uploaded_images_count': result.uploadedImagesCount,
        'uploaded_image_types_by_locale': result.uploadedImageTypesByLocale.map(
          (key, value) => MapEntry(key.value, value.map((t) => t.apiName).toList(growable: false)),
        ),
        'dry_run': result.dryRun,
        'committed': result.committed,
      }),
    );
  }

  @override
  void reportDeploy(DeployReleaseResult result) {
    out.writeln(
      jsonEncode({
        'package_name': result.packageName,
        'status': result.status.apiName,
        'rollout': result.rollout.value,
        'dry_run': result.dryRun,
        'committed': result.committed,
        'modules': result.modules
            .map(
              (m) => {
                'module': m.moduleName,
                'resolved_track': m.resolvedTrack,
                'version_code': m.versionCode,
                'mapping_uploaded': m.mappingUploaded,
              },
            )
            .toList(growable: false),
      }),
    );
  }

  @override
  void reportVersionCheck(List<ModuleVersionInfo> modules, ValidationReport report) {
    out.writeln(
      jsonEncode({
        'modules': modules
            .map(
              (m) => {
                'module': m.moduleName,
                'package_name': m.packageName,
                'pubspec_path': m.pubspecPath,
                'version': m.version.toString(),
                'version_name': m.version.versionName,
                'build_number': m.version.buildNumber,
              },
            )
            .toList(growable: false),
        'validation': _validationToJson(report),
      }),
    );
  }

  @override
  void reportBuildNumber(ModuleVersionInfo module) {
    out.writeln(
      jsonEncode({'module': module.moduleName, 'build_number': module.version.buildNumber}),
    );
  }

  @override
  void reportVersionBump(List<ModuleVersionInfo> modules) {
    out.writeln(
      jsonEncode({
        'modules': modules
            .map(
              (m) => {
                'module': m.moduleName,
                'version': m.version.toString(),
                'build_number': m.version.buildNumber,
              },
            )
            .toList(growable: false),
      }),
    );
  }

  @override
  void reportError(String message, {String? code}) {
    err.writeln(jsonEncode({'error': message, 'code': ?code}));
  }

  Map<String, Object?> _validationToJson(ValidationReport report) => {
    'valid': report.isValid,
    'error_count': report.errors.length,
    'warning_count': report.warnings.length,
    'issues': report.issues
        .map(
          (issue) => {
            'severity': issue.severity.name,
            'code': issue.code,
            'message': issue.message,
            'scope': issue.scope,
            'path': issue.path,
          },
        )
        .toList(growable: false),
  };
}
