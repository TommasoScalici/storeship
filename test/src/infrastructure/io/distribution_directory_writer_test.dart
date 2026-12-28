import 'package:file/memory.dart';
import 'package:storeship/storeship.dart';
import 'package:test/test.dart';

void main() {
  group('FileDistributionWriter', () {
    test('writes title, short_description, and full_description for a locale', () {
      final fs = MemoryFileSystem();
      FileDistributionWriter(fileSystem: fs).writeListing(
        '/repo/distribution/play_store',
        StoreListing(
          locale: LocaleCode('it-IT'),
          title: '  Codice Fiscale  ',
          shortDescription: 'Calcola il codice fiscale.',
          fullDescription: 'Descrizione completa.',
        ),
      );

      expect(
        fs.file('/repo/distribution/play_store/it-IT/title.txt').readAsStringSync(),
        equals('Codice Fiscale\n'),
      );
      expect(
        fs.file('/repo/distribution/play_store/it-IT/short_description.txt').readAsStringSync(),
        equals('Calcola il codice fiscale.\n'),
      );
      expect(
        fs.file('/repo/distribution/play_store/it-IT/full_description.txt').readAsStringSync(),
        equals('Descrizione completa.\n'),
      );
    });
  });
}
