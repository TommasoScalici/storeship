import 'dart:convert';
import 'dart:io' show Platform;

import 'package:file/file.dart';
import 'package:file/local.dart';
import 'package:googleapis/androidpublisher/v3.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:meta/meta.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';

/// Parsed Google Play service account credentials paired with their source description.
@immutable
final class ResolvedPlayCredentials {
  /// Creates a [ResolvedPlayCredentials].
  const ResolvedPlayCredentials({required this.sourceDescription, required this.credentials});

  /// Human-readable description of where credentials were loaded from.
  final String sourceDescription;

  /// Parsed service account credentials for Google Play Developer API.
  final ServiceAccountCredentials credentials;
}

/// Resolves Google Play Console service account credentials from memory, env vars, or files.
final class GooglePlayCredentialsResolver {
  /// Creates a [GooglePlayCredentialsResolver].
  const GooglePlayCredentialsResolver({
    FileSystem fileSystem = const LocalFileSystem(),
    Map<String, String>? environment,
  }) : _fileSystem = fileSystem,
       _environment = environment;

  /// Environment variable holding raw service account JSON (standard in CI secrets).
  static const String envCredentialsJson = 'PLAY_STORE_CREDENTIALS_JSON';

  /// Environment variable holding a path to a service account JSON file.
  static const String envCredentialsPath = 'GOOGLE_APPLICATION_CREDENTIALS';

  /// Default relative paths checked when no explicit or configured path matches.
  static const List<String> defaultFallbackPaths = [
    'android/play-store-credentials.json',
    'play-store-credentials.json',
  ];

  final FileSystem _fileSystem;
  final Map<String, String>? _environment;

  Map<String, String> get _env => _environment ?? Platform.environment;

  /// Resolves service account credentials without opening an HTTP client.
  ///
  /// Checks sources in order:
  /// 1. [explicitJson]
  /// 2. [explicitPath]
  /// 3. `PLAY_STORE_CREDENTIALS_JSON` environment variable
  /// 4. `GOOGLE_APPLICATION_CREDENTIALS` environment variable
  /// 5. [configPaths] from `storeship.yaml`
  /// 6. [defaultFallbackPaths]
  ///
  /// Throws a [StoreshipAuthException] if no valid credentials can be resolved.
  ResolvedPlayCredentials resolveCredentials({
    String? explicitJson,
    String? explicitPath,
    List<String> configPaths = const [],
  }) {
    if (explicitJson != null && explicitJson.trim().isNotEmpty) {
      return ResolvedPlayCredentials(
        sourceDescription: 'in-memory JSON',
        credentials: _parseCredentialsJson(explicitJson),
      );
    }

    if (explicitPath != null && explicitPath.trim().isNotEmpty) {
      final file = _fileSystem.file(explicitPath.trim());
      if (!file.existsSync()) {
        throw StoreshipAuthException(
          'Specified Google Play credentials file does not exist.',
          path: explicitPath,
        );
      }
      return ResolvedPlayCredentials(
        sourceDescription: 'explicit path (${file.path})',
        credentials: _readCredentialsFile(file),
      );
    }

    final envJson = _env[envCredentialsJson];
    if (envJson != null && envJson.trim().isNotEmpty) {
      return ResolvedPlayCredentials(
        sourceDescription: 'environment variable $envCredentialsJson',
        credentials: _parseCredentialsJson(envJson),
      );
    }

    final envPath = _env[envCredentialsPath];
    if (envPath != null && envPath.trim().isNotEmpty) {
      final file = _fileSystem.file(envPath.trim());
      if (!file.existsSync()) {
        throw StoreshipAuthException(
          'File referenced by $envCredentialsPath does not exist.',
          path: envPath,
        );
      }
      return ResolvedPlayCredentials(
        sourceDescription: 'environment variable $envCredentialsPath (${file.path})',
        credentials: _readCredentialsFile(file),
      );
    }

    final candidatePaths = <String>[...configPaths, ...defaultFallbackPaths];
    for (final candidate in candidatePaths) {
      final file = _fileSystem.file(candidate);
      if (file.existsSync()) {
        return ResolvedPlayCredentials(
          sourceDescription: 'file (${file.path})',
          credentials: _readCredentialsFile(file),
        );
      }
    }

    throw const StoreshipAuthException(
      'Unable to locate Google Play service account credentials. '
      'Set $envCredentialsJson, $envCredentialsPath, or configure "credentials_paths".',
    );
  }

  /// Resolves credentials and creates an authenticated [AutoRefreshingAuthClient]
  /// scoped to [AndroidPublisherApi.androidpublisherScope].
  Future<AutoRefreshingAuthClient> resolveClient({
    String? explicitJson,
    String? explicitPath,
    List<String> configPaths = const [],
  }) async {
    final resolved = resolveCredentials(
      explicitJson: explicitJson,
      explicitPath: explicitPath,
      configPaths: configPaths,
    );

    try {
      return await clientViaServiceAccount(resolved.credentials, const [
        AndroidPublisherApi.androidpublisherScope,
      ]);
    } on Object catch (error) {
      throw StoreshipAuthException(
        'Failed to authenticate Google Play client from ${resolved.sourceDescription}: $error',
      );
    }
  }

  ServiceAccountCredentials _readCredentialsFile(File file) {
    final String content;
    try {
      content = file.readAsStringSync();
    } on Object catch (error) {
      throw StoreshipAuthException(
        'Failed to read Google Play credentials file: $error',
        path: file.path,
      );
    }
    return _parseCredentialsJson(content, path: file.path);
  }

  ServiceAccountCredentials _parseCredentialsJson(String jsonContent, {String? path}) {
    final Object? decoded;
    try {
      decoded = json.decode(jsonContent);
    } on FormatException catch (error) {
      throw StoreshipAuthException(
        'Google Play credentials are not valid JSON: ${error.message}',
        path: path,
      );
    }

    if (decoded is! Map<String, Object?>) {
      throw StoreshipAuthException(
        'Google Play credentials JSON must be a JSON object.',
        path: path,
      );
    }

    try {
      return ServiceAccountCredentials.fromJson(decoded);
    } on Object catch (error) {
      throw StoreshipAuthException(
        'Invalid Google Play service account credentials: $error',
        path: path,
      );
    }
  }
}
