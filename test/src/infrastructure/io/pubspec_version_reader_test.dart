import 'package:file/memory.dart';
import 'package:storeship/storeship.dart';
import 'package:test/test.dart';

void main() {
  group('FilePubspecVersionReader', () {
    test('reads version and ignores commented version lines', () {
      final fs = MemoryFileSystem();
      fs.file('/mobile/pubspec.yaml')
        ..createSync(recursive: true)
        ..writeAsStringSync('''
name: tax_code_mobile
# version: 1.0.0+1
version: 2.2.1+65
''');

      final reader = FilePubspecVersionReader(fileSystem: fs);
      final version = reader.readVersion('/mobile/pubspec.yaml');

      expect(version, equals(SemanticVersion(major: 2, minor: 2, patch: 1, buildNumber: 65)));
    });

    test('throws StoreshipConfigException when file or version is missing', () {
      final fs = MemoryFileSystem();
      final reader = FilePubspecVersionReader(fileSystem: fs);

      expect(
        () => reader.readVersion('/missing/pubspec.yaml'),
        throwsA(isA<StoreshipConfigException>()),
      );

      fs.file('/no_version/pubspec.yaml')
        ..createSync(recursive: true)
        ..writeAsStringSync('name: foo\n');
      expect(
        () => reader.readVersion('/no_version/pubspec.yaml'),
        throwsA(isA<StoreshipConfigException>()),
      );
    });
  });
}
