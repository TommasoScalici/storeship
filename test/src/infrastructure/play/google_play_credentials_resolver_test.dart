import 'dart:convert';

import 'package:file/memory.dart';
import 'package:storeship/storeship.dart';
import 'package:test/test.dart';

String _dummyServiceAccountJson() {
  List<int> derLen(int len) => len < 128 ? [len] : [0x81, len];
  List<int> derSeq(List<int> body) => [0x30, ...derLen(body.length), ...body];

  // Minimal valid ASN.1 DER PKCS#8 PrivateKeyInfo wrapping a dummy 1024-bit RSAPrivateKey.
  final modulus = <int>[0x02, 0x81, 0x81, 0x00, 0x80, ...List<int>.filled(127, 0x01)];
  final pkcs1 = derSeq([
    0x02, 0x01, 0x00, // version = 0
    ...modulus,
    0x02, 0x01, 0x03, // publicExponent
    0x02, 0x01, 0x03, // privateExponent
    0x02, 0x01, 0x03, // prime1
    0x02, 0x01, 0x03, // prime2
    0x02, 0x01, 0x03, // exponent1
    0x02, 0x01, 0x03, // exponent2
    0x02, 0x01, 0x03, // coefficient
  ]);
  final pkcs8 = derSeq([
    0x02, 0x01, 0x00, // version = 0
    0x30, 0x0D, // AlgorithmIdentifier
    0x06, 0x09, 0x2A, 0x86, 0x48, 0x86, 0xF7, 0x0D, 0x01, 0x01, 0x01, // rsaEncryption OID
    0x05, 0x00, // NULL
    0x04, ...derLen(pkcs1.length), ...pkcs1,
  ]);
  final body = base64.encode(pkcs8);
  final pem = '-----BEGIN PRIVATE KEY-----\n$body\n-----END PRIVATE KEY-----\n';

  return json.encode({
    'type': 'service_account',
    'project_id': 'storeship-test',
    'private_key_id': 'key-id-1',
    'private_key': pem,
    'client_email': 'deployer@storeship-test.iam.gserviceaccount.com',
    'client_id': '1234567890',
    'auth_uri': 'https://accounts.google.com/o/oauth2/auth',
    'token_uri': 'https://oauth2.googleapis.com/token',
  });
}

void main() {
  group('GooglePlayCredentialsResolver', () {
    final validJson = _dummyServiceAccountJson();

    test('resolves explicit JSON first', () {
      final fs = MemoryFileSystem();
      final resolver = GooglePlayCredentialsResolver(fileSystem: fs, environment: const {});

      final resolved = resolver.resolveCredentials(explicitJson: validJson);
      expect(resolved.sourceDescription, equals('in-memory JSON'));
      expect(resolved.credentials.email, equals('deployer@storeship-test.iam.gserviceaccount.com'));
    });

    test('resolves from PLAY_STORE_CREDENTIALS_JSON and GOOGLE_APPLICATION_CREDENTIALS', () {
      final fs = MemoryFileSystem();
      fs.file('/secrets/sa.json')
        ..createSync(recursive: true)
        ..writeAsStringSync(validJson);

      final fromEnvJson = GooglePlayCredentialsResolver(
        fileSystem: fs,
        environment: {GooglePlayCredentialsResolver.envCredentialsJson: validJson},
      ).resolveCredentials();
      expect(fromEnvJson.sourceDescription, contains('PLAY_STORE_CREDENTIALS_JSON'));

      final fromEnvPath = GooglePlayCredentialsResolver(
        fileSystem: fs,
        environment: const {GooglePlayCredentialsResolver.envCredentialsPath: '/secrets/sa.json'},
      ).resolveCredentials();
      expect(fromEnvPath.sourceDescription, contains('GOOGLE_APPLICATION_CREDENTIALS'));
    });

    test(
      'resolves from configPaths fallback and throws StoreshipAuthException on invalid/missing',
      () {
        final fs = MemoryFileSystem();
        fs.file('/repo/creds.json')
          ..createSync(recursive: true)
          ..writeAsStringSync(validJson);

        final resolver = GooglePlayCredentialsResolver(fileSystem: fs, environment: const {});
        final resolved = resolver.resolveCredentials(configPaths: const ['/repo/creds.json']);
        expect(resolved.sourceDescription, contains('/repo/creds.json'));

        expect(
          () => resolver.resolveCredentials(explicitPath: '/missing.json'),
          throwsA(isA<StoreshipAuthException>()),
        );
        expect(
          () => resolver.resolveCredentials(explicitJson: json.encode({'foo': 'bar'})),
          throwsA(isA<StoreshipAuthException>()),
        );
      },
    );
  });
}
