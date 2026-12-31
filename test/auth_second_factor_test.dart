import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kadenz_scanner/services/auth_service.dart';

const _storage = FlutterSecureStorage();

http.Response _json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

Map<String, Object> _session({String endsAt = '2027-01-17T19:00:00Z'}) => {
  'user': {'id': 'u1', 'email': 'senta@example.org', 'role': 'einlass'},
  'token': 'tok',
  'session': {'ends_at': endsAt, 'server_time': '2027-01-16T19:00:00Z'},
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  late List<http.Request> requests;
  AuthService auth(http.Response Function(http.Request) handler) {
    requests = [];
    return AuthService(
        httpClient: MockClient((request) async {
          requests.add(request);
          return handler(request);
        }),
      )
      // The phone is two minutes behind the server.
      ..clock = () => DateTime.utc(2027, 1, 16, 18, 58);
  }

  test('asks for the second step with the server\'s methods', () async {
    final service = auth(
      (_) => _json({
        'mfa_required': true,
        'mfa_token': 'challenge',
        'methods': ['totp', 'webauthn', 'recovery_code'],
      }),
    );

    await expectLater(
      service.signIn('senta@example.org', 'secret'),
      throwsA(
        isA<SecondFactorRequired>()
            .having((c) => c.token, 'token', 'challenge')
            .having((c) => c.hasTotp, 'totp', isTrue)
            .having((c) => c.unsupported, 'unsupported', isFalse),
      ),
    );
    expect(await service.token(), isNull);
  });

  test('a passkey alone is something the app cannot do', () async {
    final service = auth(
      (_) => _json({
        'mfa_required': true,
        'mfa_token': 'challenge',
        'methods': ['webauthn'],
      }),
    );
    await expectLater(
      service.signIn('a@example.org', 'x'),
      throwsA(
        isA<SecondFactorRequired>().having(
          (c) => c.unsupported,
          'unsupported',
          isTrue,
        ),
      ),
    );
  });

  test('signing in again ends the session before it', () async {
    await _storage.write(key: 'auth_token', value: 'old');
    final service = auth(
      (request) =>
          request.url.path.endsWith('/sign_in') ? _json(_session()) : _json({}),
    );

    await service.signIn('senta@example.org', 'secret');
    await pumpEventQueue();

    final ended = requests.singleWhere((r) => r.method == 'DELETE');
    expect(ended.url.path, '/api/v1/auth/sign_out');
    expect(ended.headers['Authorization'], 'Bearer old');
    expect(await service.token(), 'tok');
  });

  const challenge = SecondFactorRequired(
    token: 'challenge',
    methods: ['totp', 'recovery_code'],
  );

  for (final (name, totp, recovery, expected) in [
    ('a code from the app', '123456', null, {'totp': '123456'}),
    ('a recovery code', null, 'abcd-efgh', {'recovery_code': 'abcd-efgh'}),
  ]) {
    test('signs in with $name', () async {
      final service = auth(
        (request) => request.url.path.endsWith('mfa/verify')
            ? _json(_session())
            : _json({'events': <Object>[]}),
      );

      final user = await service.verifySecondFactor(
        challenge,
        totp: totp,
        recoveryCode: recovery,
      );

      expect(user.email, 'senta@example.org');
      expect(jsonDecode(requests.first.body), {
        'mfa_token': 'challenge',
        ...expected,
      });
      expect(await service.token(), 'tok');
    });
  }

  for (final (type, problem) in [
    ('invalid_mfa_code', AuthProblem.wrongCode),
    ('invalid_mfa_token', AuthProblem.codeExpired),
    ('totp_unreadable', AuthProblem.codeUnreadable),
    ('locked', AuthProblem.locked),
  ]) {
    test('says what went wrong: $type', () async {
      final service = auth(
        (_) => _json({
          'error': {'type': type, 'message': 'words'},
        }, 401),
      );
      await expectLater(
        service.verifySecondFactor(challenge, totp: '1'),
        throwsA(
          isA<AuthException>().having((e) => e.problem, 'problem', problem),
        ),
      );
      expect(await service.token(), isNull);
    });
  }

  test('keeps the end of the session in the phone\'s time', () async {
    final service = auth(
      (request) => request.url.path.endsWith('sign_in')
          ? _json(_session())
          : _json({'events': <Object>[]}),
    );
    await service.signIn('senta@example.org', 'secret');

    expect(await service.sessionEndsAt(), DateTime.utc(2027, 1, 17, 18, 58));
  });

  test('signing out ends the session on the server and forgets it', () async {
    FlutterSecureStorage.setMockInitialValues({
      'auth_token': 'tok',
      'auth_user': '{}',
    });
    final service = auth((_) => http.Response('', 204));

    await service.signOut();

    expect(requests.single.method, 'DELETE');
    expect(requests.single.url.path, '/api/v1/auth/sign_out');
    expect(requests.single.headers['Authorization'], 'Bearer tok');
    expect(await _storage.read(key: 'auth_token'), isNull);
  });

  test('signing out forgets the session without a network too', () async {
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'tok'});
    final service = auth((_) => throw http.ClientException('down'));
    await service.signOut();
    expect(await _storage.read(key: 'auth_token'), isNull);
  });

  test(
    'no door: nothing is stored, and looking again needs no password',
    () async {
      var allowed = false;
      final service = auth((request) {
        if (request.url.path.endsWith('sign_in')) return _json(_session());
        return allowed
            ? _json({'events': <Object>[]})
            : _json({'error': <String, Object>{}}, 403);
      });

      AuthException? refusal;
      try {
        await service.signIn('senta@example.org', 'secret');
      } on AuthException catch (e) {
        refusal = e;
      }
      expect(refusal!.problem, AuthProblem.noScanAccess);
      expect(await service.token(), isNull);

      allowed = true;
      await service.completePending(refusal.pending!);
      expect(await service.token(), 'tok');
      expect(
        requests.where((r) => r.url.path.endsWith('sign_in')),
        hasLength(1),
      );
    },
  );
}
