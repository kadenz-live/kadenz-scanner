import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:kadenz_scanner/services/auth_service.dart';
import 'package:mocktail/mocktail.dart';

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

class _MockHttpClient extends Mock implements http.Client {}

class _FakeUri extends Fake implements Uri {}

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeUri());
  });

  group('AuthService server address', () {
    test('an address stored by an older version is not read', () async {
      final storage = _MockSecureStorage();
      when(
        () => storage.read(key: any(named: 'key')),
      ).thenAnswer((_) async => 'http://example.test');
      final auth = AuthService(storage: storage);

      expect(await auth.baseUrl(), 'https://kadenz.live');
      verifyNever(() => storage.read(key: any(named: 'key')));
    });

    test('a release build takes nothing but https', () {
      bool allowed(String address) =>
          AuthService.isAllowedServerAddress(address, release: true);

      expect(allowed('https://kadenz.live'), isTrue);
      expect(allowed('http://kadenz.live'), isFalse);
      expect(allowed('http://localhost:3000'), isFalse);
      expect(allowed('kadenz.live'), isFalse);
      expect(allowed(''), isFalse);
    });

    test('a debug build may use a local server', () {
      expect(
        AuthService.isAllowedServerAddress(
          'http://localhost:3000',
          release: false,
        ),
        isTrue,
      );
    });
  });

  group('AuthService.isApiReachable', () {
    late _MockSecureStorage storage;
    late _MockHttpClient client;
    late AuthService auth;

    setUp(() {
      storage = _MockSecureStorage();
      client = _MockHttpClient();
      auth = AuthService(storage: storage, httpClient: client);
      when(
        () => storage.read(key: any(named: 'key')),
      ).thenAnswer((_) async => null);
    });

    test('returns true on 200', () async {
      when(
        () => client.get(any()),
      ).thenAnswer((_) async => http.Response('ok', 200));

      expect(await auth.isApiReachable(), isTrue);
    });

    test('returns false on 500', () async {
      when(
        () => client.get(any()),
      ).thenAnswer((_) async => http.Response('bang', 500));

      expect(await auth.isApiReachable(), isFalse);
    });

    test('returns false on network exception', () async {
      when(() => client.get(any())).thenThrow(Exception('connection refused'));

      expect(await auth.isApiReachable(), isFalse);
    });

    test('hits the /healthz endpoint on the server address', () async {
      when(
        () => client.get(any()),
      ).thenAnswer((_) async => http.Response('ok', 200));

      await auth.isApiReachable();

      final captured = verify(() => client.get(captureAny())).captured;
      final uri = captured.single as Uri;
      expect(uri.toString(), 'https://kadenz.live/healthz');
    });
  });

  test('clearStoredBaseUrl deletes the old storage key', () async {
    final storage = _MockSecureStorage();
    when(() => storage.delete(key: any(named: 'key'))).thenAnswer((_) async {});

    await AuthService(storage: storage).clearStoredBaseUrl();

    verify(() => storage.delete(key: 'api_base_url')).called(1);
  });
}
