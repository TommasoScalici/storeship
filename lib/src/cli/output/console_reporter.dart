import 'package:storeship/src/application/deploy_release_use_case.dart';
import 'package:storeship/src/application/inspect_status_use_case.dart';
import 'package:storeship/src/application/pull_listings_use_case.dart';
import 'package:storeship/src/application/sync_metadata_use_case.dart';
import 'package:storeship/src/cli/output/cli_reporter.dart';
import 'package:storeship/src/domain/entities/module_version_info.dart';
import 'package:storeship/src/domain/entities/validation_report.dart';

/// Human-readable terminal [CliReporter].
final class ConsoleReporter implements CliReporter {
  /// Creates a [ConsoleReporter] writing standard output to [out] and errors to [err].
  const ConsoleReporter({required this.out, required this.err});

  /// Sink for normal output.
  final StringSink out;

  /// Sink for warnings and errors.
  final StringSink err;

  @override
  void reportInit({required String outputPath, required List<String> detectedModules}) {
    out.writeln('Created $outputPath (detected modules: ${detectedModules.join(', ')}).');
  }

  @override
  void reportValidation(ValidationReport report, {bool verbose = false}) {
    for (final issue in report.issues) {
      final scopePrefix = issue.scope == null ? '' : '[${issue.scope}] ';
      final line =
          '[${issue.severity.name.toUpperCase()}] $scopePrefix${issue.code}: ${issue.message}';
      if (issue.severity == ValidationSeverity.error) {
        err.writeln(line);
      } else if (verbose || issue.severity == ValidationSeverity.warning) {
        out.writeln(line);
      }
    }

    if (report.isValid) {
      out.writeln('Validation passed (${report.warnings.length} warning(s)).');
    } else {
      err.writeln(
        'Validation failed with ${report.errors.length} error(s) '
        'and ${report.warnings.length} warning(s).',
      );
    }
  }

  @override
  void reportStatus(StoreStatusReport status) {
    out
      ..writeln('Google Play Status — ${status.packageName}')
      ..writeln('Listings (${status.listings.length}):');
    for (final listing in status.listings) {
      out.writeln('  - [${listing.locale.value}] "${listing.title}"');
    }

    out.writeln('Tracks (${status.tracks.length}):');
    for (final track in status.tracks) {
      out.writeln('  - ${track.track}: ${track.releases.length} release(s)');
      for (final release in track.releases) {
        final codes = release.versionCodes.join(', ');
        final fraction = release.userFraction == null ? '' : ' | rollout: ${release.userFraction}';
        out.writeln('      * ${release.name ?? 'unnamed'} | ${release.status} | [$codes]$fraction');
      }
    }
  }

  @override
  void reportPull(PullListingsResult result) {
    out.writeln(
      'Pulled ${result.pulledLocales.length} listing(s) for ${result.packageName}: '
      '${result.pulledLocales.map((l) => l.value).join(', ')}',
    );
    if (result.skippedRemoteLocales.isNotEmpty) {
      out.writeln(
        'Skipped remote locales: ${result.skippedRemoteLocales.map((l) => l.value).join(', ')}',
      );
    }
  }

  @override
  void reportSync(SyncMetadataResult result) {
    final prefix = result.dryRun ? '[DRY RUN] ' : '';
    out.writeln(
      '${prefix}Synced ${result.syncedListings.length} listing(s) and '
      '${result.uploadedImagesCount} image(s) for ${result.packageName} '
      '(committed: ${result.committed}).',
    );
  }

  @override
  void reportDeploy(DeployReleaseResult result) {
    final prefix = result.dryRun ? '[DRY RUN] ' : '';
    out.writeln(
      '${prefix}Deploy for ${result.packageName} '
      '(status: ${result.status.apiName}, rollout: ${result.rollout}, committed: ${result.committed}):',
    );
    for (final module in result.modules) {
      out.writeln(
        '  - ${module.moduleName} -> ${module.resolvedTrack} '
        '(versionCode: ${module.versionCode}, mappingUploaded: ${module.mappingUploaded})',
      );
    }
  }

  @override
  void reportVersionCheck(List<ModuleVersionInfo> modules, ValidationReport report) {
    for (final module in modules) {
      out.writeln('  - ${module.moduleName}: ${module.version} (${module.pubspecPath})');
    }
    reportValidation(report, verbose: true);
  }

  @override
  void reportBuildNumber(ModuleVersionInfo module) {
    out.writeln(module.version.buildNumber);
  }

  @override
  void reportVersionBump(List<ModuleVersionInfo> modules) {
    for (final module in modules) {
      out.writeln('Updated ${module.moduleName} -> ${module.version}');
    }
  }

  @override
  void reportError(String message, {String? code}) {
    final prefix = code == null ? 'Error' : 'Error [$code]';
    err.writeln('$prefix: $message');
  }
}
