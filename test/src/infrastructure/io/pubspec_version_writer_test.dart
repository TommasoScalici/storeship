import 'package:file/memory.dart';
import 'package:storeship/storeship.dart';
import 'package:test/test.dart';

void main() {
  group('FilePubspecVersionWriter', () {
    test('updates top-level version while preserving comments and other keys', () {
      final fs = MemoryFileSystem();
      fs.file('/mobile/pubspec.yaml')
        ..createSync(recursive: true)
        ..writeAsStringSync('''
name: mobile
# version: 0.0.1+1
version: 2.2.1+65
publish_to: none
''');

      FilePubspecVersionWriter(fileSystem: fs).writeVersion(
        '/mobile/pubspec.yaml',
        SemanticVersion(major: 2, minor: 3, patch: 0, buildNumber: 67),
      );

      final updated = fs.file('/mobile/pubspec.yaml').readAsStringSync();
      expect(updated, contains('# version: 0.0.1+1'));
      expect(updated, contains('version: 2.3.0+67'));
      expect(updated, contains('publish_to: none'));
    });

    test('throws StoreshipConfigException when file or version field is missing', () {
      final fs = MemoryFileSystem();
      final writer = FilePubspecVersionWriter(fileSystem: fs);

      expect(
        () => writer.writeVersion('/missing.yaml', SemanticVersion.parse('1.0.0+1')),
        throwsA(isA<StoreshipConfigException>()),
      );

      fs.file('/no_ver.yaml').writeAsStringSync('name: foo\n');
      expect(
        () => writer.writeVersion('/no_ver.yaml', SemanticVersion.parse('1.0.0+1')),
        throwsA(isA<StoreshipConfigException>()),
      );
    });
  });
}
