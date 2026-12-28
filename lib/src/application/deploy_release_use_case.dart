import 'package:meta/meta.dart';
import 'package:storeship/src/application/check_version_use_case.dart';
import 'package:storeship/src/application/validate_release_notes_use_case.dart';
import 'package:storeship/src/domain/entities/app_module_config.dart';
import 'package:storeship/src/domain/entities/release_spec.dart';
import 'package:storeship/src/domain/entities/storeship_config.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';
import 'package:storeship/src/domain/ports/distribution_reader.dart';
import 'package:storeship/src/domain/ports/pubspec_version_reader.dart';
import 'package:storeship/src/domain/ports/store_release_gateway.dart';
import 'package:storeship/src/domain/ports/store_session.dart';
import 'package:storeship/src/domain/value_objects/rollout_fraction.dart';

/// Deployment outcome for a single Android module.
@immutable
final class DeployedModuleResult {
  /// Creates a [DeployedModuleResult].
  const DeployedModuleResult({
    required this.moduleName,
    required this.resolvedTrack,
    required this.versionCode,
    required this.mappingUploaded,
  });

  /// Logical module identifier (for example `mobile` or `wearable`).
  final String moduleName;

  /// Full resolved track name (for example `internal` or `wear:internal`).
  final String resolvedTrack;

  /// Android `versionCode` uploaded (or expected in dry-run).
  final int versionCode;

  /// Whether a ProGuard/R8 mapping file was uploaded (or planned in dry-run).
  final bool mappingUploaded;
}

/// Result of deploying one or more Android modules to Google Play.
@immutable
final class DeployReleaseResult {
  /// Creates a [DeployReleaseResult].
  const DeployReleaseResult({
    required this.packageName,
    required this.modules,
    required this.status,
    required this.rollout,
    required this.dryRun,
    required this.committed,
  });

  /// Target package name / application ID.
  final String packageName;

  /// Per-module deployment outcomes.
  final List<DeployedModuleResult> modules;

  /// Effective release status applied to the target tracks.
  final ReleaseStatus status;

  /// Rollout fraction applied to the release.
  final RolloutFraction rollout;

  /// Whether this run was simulated without mutating remote state.
  final bool dryRun;

  /// Whether the remote edit session was committed.
  final bool committed;
}

/// Validates and atomically deploys one or more Android App Bundles to Google Play.
final class DeployReleaseUseCase {
  /// Creates a [DeployReleaseUseCase].
  const DeployReleaseUseCase({
    required StoreSessionManager sessionManager,
    required StoreReleaseGateway releaseGateway,
    required DistributionReader distributionReader,
    required PubspecVersionReader versionReader,
    required CheckVersionUseCase checkVersionUseCase,
    required ValidateReleaseNotesUseCase validateReleaseNotesUseCase,
  }) : _sessionManager = sessionManager,
       _releaseGateway = releaseGateway,
       _distributionReader = distributionReader,
       _versionReader = versionReader,
       _checkVersionUseCase = checkVersionUseCase,
       _validateReleaseNotesUseCase = validateReleaseNotesUseCase;

  final StoreSessionManager _sessionManager;
  final StoreReleaseGateway _releaseGateway;
  final DistributionReader _distributionReader;
  final PubspecVersionReader _versionReader;
  final CheckVersionUseCase _checkVersionUseCase;
  final ValidateReleaseNotesUseCase _validateReleaseNotesUseCase;

  /// Deploys modules specified by [spec] for [config] inside a single atomic session.
  Future<DeployReleaseResult> execute(StoreshipConfig config, ReleaseSpec spec) async {
    final play = config.play;
    if (play == null) {
      throw const StoreshipConfigException(
        'No "play" target configuration found in storeship.yaml.',
      );
    }

    final targetModules = _resolveModules(play, spec.moduleNames);

    final versionReport = _checkVersionUseCase.execute(config);
    if (!versionReport.isValid) {
      throw StoreshipValidationException(versionReport);
    }

    final releaseNotesByLocale = <String, String>{};
    final whatsNewDir = play.whatsNewDir;
    if (whatsNewDir != null) {
      final notesReport = _validateReleaseNotesUseCase.execute(config);
      if (!notesReport.isValid) {
        throw StoreshipValidationException(notesReport);
      }
      for (final locale in config.locales) {
        final note = _distributionReader.readWhatsNewFile(whatsNewDir, locale);
        if (note != null) {
          releaseNotesByLocale[locale.value] = note.trim();
        }
      }
    }

    for (final module in targetModules) {
      if (!_distributionReader.fileExists(module.aabPath)) {
        throw StoreshipConfigException(
          'AAB file for module "${module.name}" does not exist.',
          path: module.aabPath,
        );
      }
    }

    final effectiveStatus = spec.isDraft
        ? ReleaseStatus.draft
        : (spec.rollout.isPartial ? ReleaseStatus.inProgress : ReleaseStatus.completed);

    if (spec.dryRun) {
      final dryResults = targetModules
          .map((module) {
            final version = _versionReader.readVersion(module.pubspecPath);
            final hasMapping =
                module.mappingPath != null && _distributionReader.fileExists(module.mappingPath!);
            return DeployedModuleResult(
              moduleName: module.name,
              resolvedTrack: module.resolveTrack(spec.track),
              versionCode: version.buildNumber ?? 0,
              mappingUploaded: hasMapping,
            );
          })
          .toList(growable: false);

      return DeployReleaseResult(
        packageName: play.packageName,
        modules: List<DeployedModuleResult>.unmodifiable(dryResults),
        status: effectiveStatus,
        rollout: spec.rollout,
        dryRun: true,
        committed: false,
      );
    }

    final session = await _sessionManager.createSession(play.packageName);
    final results = <DeployedModuleResult>[];

    try {
      for (final module in targetModules) {
        final version = _versionReader.readVersion(module.pubspecPath);
        final uploadedVersionCode = await _releaseGateway.uploadBundle(session, module.aabPath);

        final mappingPath = module.mappingPath;
        var mappingUploaded = false;
        if (mappingPath != null && _distributionReader.fileExists(mappingPath)) {
          await _releaseGateway.uploadDeobfuscationFile(
            session,
            versionCode: uploadedVersionCode,
            mappingPath: mappingPath,
          );
          mappingUploaded = true;
        }

        final resolvedTrack = module.resolveTrack(spec.track);
        await _releaseGateway.updateTrack(
          session,
          trackName: resolvedTrack,
          versionCodes: [uploadedVersionCode],
          status: effectiveStatus,
          rollout: spec.rollout,
          releaseName: '${version.versionName} ($uploadedVersionCode)',
          releaseNotesByLocale: releaseNotesByLocale,
        );

        results.add(
          DeployedModuleResult(
            moduleName: module.name,
            resolvedTrack: resolvedTrack,
            versionCode: uploadedVersionCode,
            mappingUploaded: mappingUploaded,
          ),
        );
      }

      await _sessionManager.commitSession(
        session,
        changesNotSentForReview: spec.changesNotSentForReview,
      );
    } on Object {
      try {
        await _sessionManager.deleteSession(session);
      } on Object {
        // Preserve original exception when rollback delete fails.
      }
      rethrow;
    }

    return DeployReleaseResult(
      packageName: play.packageName,
      modules: List<DeployedModuleResult>.unmodifiable(results),
      status: effectiveStatus,
      rollout: spec.rollout,
      dryRun: false,
      committed: true,
    );
  }

  List<AppModuleConfig> _resolveModules(PlayTargetConfig play, List<String> requestedNames) {
    if (play.modules.isEmpty) {
      throw const StoreshipConfigException('No modules configured under "play.modules".');
    }
    if (requestedNames.isEmpty) {
      return play.modules.values.toList(growable: false);
    }

    final resolved = <AppModuleConfig>[];
    for (final name in requestedNames) {
      final module = play.modules[name];
      if (module == null) {
        throw StoreshipConfigException(
          'Unknown module "$name". Available modules: ${play.modules.keys.join(', ')}.',
        );
      }
      resolved.add(module);
    }
    return resolved;
  }
}
