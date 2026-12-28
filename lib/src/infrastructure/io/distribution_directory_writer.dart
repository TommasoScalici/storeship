import 'package:file/file.dart';
import 'package:file/local.dart';
import 'package:storeship/src/domain/entities/store_listing.dart';
import 'package:storeship/src/domain/ports/distribution_writer.dart';

/// File-backed [DistributionWriter] using `package:file`.
final class FileDistributionWriter implements DistributionWriter {
  /// Creates a [FileDistributionWriter] using [fileSystem].
  const FileDistributionWriter({FileSystem fileSystem = const LocalFileSystem()})
    : _fileSystem = fileSystem;

  final FileSystem _fileSystem;

  @override
  void writeListing(String distributionDir, StoreListing listing) {
    final pathContext = _fileSystem.path;
    final localeDirPath = pathContext.join(distributionDir, listing.locale.value);
    _fileSystem.directory(localeDirPath).createSync(recursive: true);

    _writeTextFile(pathContext.join(localeDirPath, 'title.txt'), listing.title);
    _writeTextFile(
      pathContext.join(localeDirPath, 'short_description.txt'),
      listing.shortDescription,
    );
    _writeTextFile(
      pathContext.join(localeDirPath, 'full_description.txt'),
      listing.fullDescription,
    );
  }

  void _writeTextFile(String path, String content) {
    final normalized = content.trim();
    final output = normalized.isEmpty ? '' : '$normalized\n';
    _fileSystem.file(path).writeAsStringSync(output);
  }
}
