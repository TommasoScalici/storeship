import 'package:args/command_runner.dart';
import 'package:io/io.dart' show ExitCode;
import 'package:storeship/src/application/check_version_use_case.dart';
import 'package:storeship/src/application/validate_assets_use_case.dart';
import 'package:storeship/src/application/validate_release_notes_use_case.dart';
import 'package:storeship/src/cli/cli_context.dart';
import 'package:storeship/src/domain/entities/validation_report.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';
import 'package:storeship/src/domain/value_objects/locale_code.dart';

/// Validates store metadata, PNG assets, `whatsnew` notes, and module versions offline.
final class ValidateCommand extends Command<int> {
  /// Creates a [ValidateCommand] bound to [context].
  ValidateCommand(this.context) {
    argParser
      ..addFlag(
        'metadata-only',
        negatable: false,
        help: 'Validate only text metadata (skip PNG image checks).',
      )
      ..addFlag('whatsnew', negatable: false, help: 'Include release notes (whatsnew) validation.')
      ..addFlag(
        'versions',
        negatable: false,
        help: 'Include module semantic version and versionCode collision checks.',
      )
      ..addFlag(
        'check-credentials',
        negatable: false,
        help: 'Verify that Google Play service account credentials can be resolved.',
      )
      ..addMultiOption('locale', help: 'Filter validation to one or more BCP-47 locales.');
  }

  /// Shared CLI context.
  final CliContext context;

  @override
  String get name => 'validate';

  @override
  String get description =>
      'Validate store metadata, PNG assets, release notes, and version consistency offline.';

  @override
  Future<int> run() async {
    final results = argResults!;
    final config = context.loadConfig(globalResults);
    final play = config.play;
    if (play == null) {
      throw const StoreshipConfigException(
        'No "play" target configuration found in storeship.yaml.',
      );
    }

    final metadataOnly = results.flag('metadata-only');
    final checkWhatsNew = results.flag('whatsnew') || play.whatsNewDir != null;
    final checkVersions = results.flag('versions') || play.modules.isNotEmpty;
    final checkCredentials = results.flag('check-credentials');
    final rawLocales = results.multiOption('locale');
    final localesFilter = rawLocales.isEmpty
        ? null
        : rawLocales.map(LocaleCode.new).toList(growable: false);

    final distributionReader = context.distributionReader;
    final versionReader = context.versionReader;

    var report = ValidateAssetsUseCase(
      distributionReader: distributionReader,
    ).execute(config, metadataOnly: metadataOnly, localesFilter: localesFilter);

    if (checkWhatsNew) {
      final notesReport = ValidateReleaseNotesUseCase(
        distributionReader: distributionReader,
        versionReader: versionReader,
      ).execute(config, localesFilter: localesFilter);
      report = report.merge(notesReport);
    }

    if (checkVersions) {
      final versionReport = CheckVersionUseCase(versionReader: versionReader).execute(config);
      report = report.merge(versionReport);
    }

    if (checkCredentials) {
      try {
        final resolved = context.credentialsResolver.resolveCredentials(
          explicitPath: globalResults?.option('credentials'),
          configPaths: play.credentialsPaths,
        );
        report = report.merge(
          ValidationReport([
            ValidationIssue(
              severity: ValidationSeverity.info,
              code: 'credentials_resolved',
              message: 'Resolved credentials from ${resolved.sourceDescription}.',
            ),
          ]),
        );
      } on StoreshipAuthException catch (error) {
        report = report.merge(
          ValidationReport([
            ValidationIssue(
              severity: ValidationSeverity.error,
              code: 'credentials_missing',
              message: error.message,
              path: error.path,
            ),
          ]),
        );
      }
    }

    context
        .reporterFor(globalResults)
        .reportValidation(report, verbose: context.isVerbose(globalResults));
    return report.isValid ? ExitCode.success.code : ExitCode.data.code;
  }
}
