import 'package:file/file.dart';
import 'package:file/local.dart';
import 'package:googleapis/androidpublisher/v3.dart';
import 'package:googleapis_auth/auth_io.dart';
import 'package:storeship/src/domain/errors/storeship_exception.dart';

/// Low-level client wrapping Google Play `androidpublisher v3` edit, listing,
/// media, bundle, deobfuscation, and track endpoints.
final class GooglePlayPublisherClient {
  /// Creates a [GooglePlayPublisherClient] for [packageName] using [authClient].
  GooglePlayPublisherClient({
    required this.packageName,
    required AuthClient authClient,
    AndroidPublisherApi? api,
    FileSystem fileSystem = const LocalFileSystem(),
  }) : _authClient = authClient,
       _api = api ?? AndroidPublisherApi(authClient),
       _fileSystem = fileSystem;

  /// Target Android `applicationId` / Google Play package name.
  final String packageName;

  final AuthClient _authClient;
  final AndroidPublisherApi _api;
  final FileSystem _fileSystem;

  /// Closes the underlying authenticated HTTP client.
  void close() {
    _authClient.close();
  }

  /// Creates a new remote edit transaction and returns its edit ID.
  Future<String> createEdit() async {
    try {
      final appEdit = await _api.edits.insert(AppEdit(), packageName);
      final editId = appEdit.id;
      if (editId == null || editId.isEmpty) {
        throw const StoreshipApiException('Google Play API returned an empty edit ID.');
      }
      return editId;
    } on StoreshipException {
      rethrow;
    } on Object catch (error) {
      throw _wrapError('Failed to create Play Store edit transaction', error);
    }
  }

  /// Commits [editId], publishing all staged changes.
  Future<void> commitEdit(String editId, {bool changesNotSentForReview = false}) async {
    try {
      await _api.edits.commit(
        packageName,
        editId,
        changesNotSentForReview: changesNotSentForReview ? true : null,
      );
    } on Object catch (error) {
      throw _wrapError('Failed to commit Play Store edit $editId', error);
    }
  }

  /// Discards [editId] without applying staged changes.
  Future<void> deleteEdit(String editId) async {
    try {
      await _api.edits.delete(packageName, editId);
    } on Object catch (error) {
      throw _wrapError('Failed to delete Play Store edit $editId', error);
    }
  }

  /// Lists all configured localized store listings inside [editId].
  Future<List<Listing>> getListings(String editId) async {
    try {
      final response = await _api.edits.listings.list(packageName, editId);
      return response.listings ?? const <Listing>[];
    } on Object catch (error) {
      throw _wrapError('Failed to list store listings in edit $editId', error);
    }
  }

  /// Updates the store listing copy for [language] inside [editId].
  Future<Listing> updateListing({
    required String editId,
    required String language,
    required String title,
    required String shortDescription,
    required String fullDescription,
  }) async {
    final listing = Listing(
      language: language,
      title: title,
      shortDescription: shortDescription,
      fullDescription: fullDescription,
    );
    try {
      return await _api.edits.listings.update(listing, packageName, editId, language);
    } on Object catch (error) {
      throw _wrapError('Failed to update listing for $language in edit $editId', error);
    }
  }

  /// Deletes all existing images of [imageType] for [language] inside [editId].
  Future<void> deleteAllImages({
    required String editId,
    required String language,
    required String imageType,
  }) async {
    try {
      await _api.edits.images.deleteall(packageName, editId, language, imageType);
    } on Object catch (error) {
      throw _wrapError('Failed to delete images ($imageType) for $language in edit $editId', error);
    }
  }

  /// Uploads a PNG image at [filePath] as [imageType] for [language] inside [editId].
  Future<ImagesUploadResponse> uploadImage({
    required String editId,
    required String language,
    required String imageType,
    required String filePath,
  }) async {
    final file = _fileSystem.file(filePath);
    if (!file.existsSync()) {
      throw StoreshipConfigException('Image file does not exist.', path: filePath);
    }

    try {
      final length = await file.length();
      final media = Media(file.openRead(), length, contentType: 'image/png');
      return await _api.edits.images.upload(
        packageName,
        editId,
        language,
        imageType,
        uploadMedia: media,
      );
    } on Object catch (error) {
      throw _wrapError(
        'Failed to upload $imageType for $language in edit $editId',
        error,
        path: filePath,
      );
    }
  }

  /// Lists all release tracks and their releases inside [editId].
  Future<List<Track>> getTracks(String editId) async {
    try {
      final response = await _api.edits.tracks.list(packageName, editId);
      return response.tracks ?? const <Track>[];
    } on Object catch (error) {
      throw _wrapError('Failed to get release tracks in edit $editId', error);
    }
  }

  /// Uploads an Android App Bundle (`.aab`) at [aabPath] inside [editId].
  Future<Bundle> uploadBundle({required String editId, required String aabPath}) async {
    final file = _fileSystem.file(aabPath);
    if (!file.existsSync()) {
      throw StoreshipConfigException('AAB bundle file does not exist.', path: aabPath);
    }

    try {
      final length = await file.length();
      final media = Media(file.openRead(), length);
      return await _api.edits.bundles.upload(packageName, editId, uploadMedia: media);
    } on Object catch (error) {
      throw _wrapError('Failed to upload AAB bundle in edit $editId', error, path: aabPath);
    }
  }

  /// Uploads a ProGuard/R8 deobfuscation mapping file for [versionCode] inside [editId].
  Future<DeobfuscationFilesUploadResponse> uploadDeobfuscationFile({
    required String editId,
    required int versionCode,
    required String mappingPath,
    String deobfuscationFileType = 'proguard',
  }) async {
    final file = _fileSystem.file(mappingPath);
    if (!file.existsSync()) {
      throw StoreshipConfigException(
        'Deobfuscation mapping file does not exist.',
        path: mappingPath,
      );
    }

    try {
      final length = await file.length();
      final media = Media(file.openRead(), length);
      return await _api.edits.deobfuscationfiles.upload(
        packageName,
        editId,
        versionCode,
        deobfuscationFileType,
        uploadMedia: media,
      );
    } on Object catch (error) {
      throw _wrapError(
        'Failed to upload $deobfuscationFileType mapping for versionCode $versionCode '
        'in edit $editId',
        error,
        path: mappingPath,
      );
    }
  }

  /// Updates [trackName] inside [editId] with [versionCodes], [status], and optional
  /// [userFraction], [releaseName], and [releaseNotesByLocale].
  Future<Track> updateTrack({
    required String editId,
    required String trackName,
    required List<int> versionCodes,
    required String status,
    double? userFraction,
    String? releaseName,
    Map<String, String> releaseNotesByLocale = const {},
  }) async {
    final effectiveFraction = (status == 'inProgress' || status == 'halted') ? userFraction : null;
    final notes = releaseNotesByLocale.entries
        .map((entry) => LocalizedText(language: entry.key, text: entry.value))
        .toList(growable: false);

    final track = Track(
      track: trackName,
      releases: [
        TrackRelease(
          name: releaseName,
          status: status,
          versionCodes: versionCodes.map((code) => '$code').toList(growable: false),
          userFraction: effectiveFraction,
          releaseNotes: notes.isEmpty ? null : notes,
        ),
      ],
    );

    try {
      return await _api.edits.tracks.update(track, packageName, editId, trackName);
    } on Object catch (error) {
      throw _wrapError('Failed to update track "$trackName" in edit $editId', error);
    }
  }

  StoreshipApiException _wrapError(String context, Object original, {String? path}) {
    if (original is DetailedApiRequestError) {
      return StoreshipApiException(
        '$context: [HTTP ${original.status}] ${original.message ?? original.toString()}',
        statusCode: original.status,
        path: path,
      );
    }
    return StoreshipApiException('$context: $original', path: path);
  }
}
