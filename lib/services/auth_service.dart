import 'dart:async';
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../models/scanner_user.dart';

/// What went wrong while signing in. The screens say it in the user's
/// language.
enum AuthProblem {
  wrongCredentials,
  noScanAccess,
  wrongCode,
  codeExpired,
  codeUnreadable,
  locked,
  tooManyTries,
  unexpected,
}

class AuthException implements Exception {
  AuthException([
    this.message,
    this.problem = AuthProblem.unexpected,
    this.pending,
  ]);

  /// The server's own words, if it sent any.
  final String? message;
  final AuthProblem problem;

  /// With [AuthProblem.noScanAccess]: the proven sign-in, held in memory only,
  /// so that "look again" needs no second password or code.
  final PendingSession? pending;

  @override
  String toString() => message ?? problem.name;
}

/// The password was right and the account asks for a second step.
class SecondFactorRequired implements Exception {
  const SecondFactorRequired({required this.token, required this.methods});

  final String token;
  final List<String> methods;

  bool get hasTotp => methods.contains('totp');
  bool get hasRecoveryCode => methods.contains('recovery_code');

  /// Only a passkey (or something newer): the app cannot do that step.
  bool get unsupported => !hasTotp && !hasRecoveryCode;
}

/// A session the server issued that the app has not stored.
class PendingSession {
  const PendingSession({required this.token, required this.user, this.endsAt});

  final String token;
  final ScannerUser user;

  /// In phone time.
  final DateTime? endsAt;
}

/// Where the resolved API base URL came from.
enum ApiUrlSource {
  /// Injected at build time via `--dart-define=KADENZ_API=...`. Wins over any
  /// stored value, so a release build cannot be redirected.
  buildEnv,

  /// Persisted to flutter_secure_storage.
  storedOverride,

  /// Compiled-in fallback (`https://kadenz.live`).
  defaultProd,
}

class ResolvedApiUrl {
  const ResolvedApiUrl(this.url, this.source);
  final String url;
  final ApiUrlSource source;
}

class AuthService {
  AuthService({FlutterSecureStorage? storage, http.Client? httpClient})
    : _storage = storage ?? const FlutterSecureStorage(),
      _http = httpClient ?? http.Client();

  static const _kToken = 'auth_token';
  static const _kUser = 'auth_user';
  static const _kSessionEnds = 'auth_session_ends';
  static const _kBaseUrl = 'api_base_url';
  static const _kDeviceId = 'device_id';

  /// Compile-time API URL injected via `--dart-define=KADENZ_API=...`.
  static const String _buildEnvApiUrl = String.fromEnvironment(
    'KADENZ_API',
    defaultValue: '',
  );

  static const String defaultApiUrl = 'https://kadenz.live';

  final FlutterSecureStorage _storage;
  final http.Client _http;

  /// Language for the server's own messages.
  String? language;

  /// The phone's clock, injectable for tests.
  DateTime Function() clock = DateTime.now;

  Future<ResolvedApiUrl> resolveBaseUrl() async {
    if (_buildEnvApiUrl.isNotEmpty) {
      return const ResolvedApiUrl(_buildEnvApiUrl, ApiUrlSource.buildEnv);
    }
    final stored = await _storage.read(key: _kBaseUrl);
    if (stored != null && stored.trim().isNotEmpty) {
      return ResolvedApiUrl(stored.trim(), ApiUrlSource.storedOverride);
    }
    return const ResolvedApiUrl(defaultApiUrl, ApiUrlSource.defaultProd);
  }

  Future<String> baseUrl() async => (await resolveBaseUrl()).url;

  Future<void> setBaseUrl(String url) =>
      _storage.write(key: _kBaseUrl, value: url.trim());

  Future<void> clearStoredBaseUrl() => _storage.delete(key: _kBaseUrl);

  Future<String?> token() => _storage.read(key: _kToken);

  /// Stable per-install device id used to attribute offline scans during
  /// reconcile (so cross-device double-scans can be told apart).
  Future<String> deviceId() async {
    final existing = await _storage.read(key: _kDeviceId);
    if (existing != null) return existing;
    final generated =
        'dev-${DateTime.now().microsecondsSinceEpoch.toRadixString(16)}';
    await _storage.write(key: _kDeviceId, value: generated);
    return generated;
  }

  Future<ScannerUser?> currentUser() async {
    final raw = await _storage.read(key: _kUser);
    if (raw == null) return null;
    return ScannerUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  /// When the stored session ends, in phone time. Null if unknown.
  Future<DateTime?> sessionEndsAt() async {
    try {
      final raw = await _storage.read(key: _kSessionEnds);
      return raw == null ? null : DateTime.tryParse(raw);
    } catch (_) {
      return null;
    }
  }

  /// Reachability probe against `/healthz`; `true` only on a 2xx.
  Future<bool> isApiReachable({
    Duration timeout = const Duration(seconds: 4),
  }) async {
    try {
      final url = Uri.parse('${await baseUrl()}/healthz');
      final res = await _http.get(url).timeout(timeout);
      return res.statusCode >= 200 && res.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  /// Sign in and confirm with the SERVER that this account may scan something.
  /// The app models no authority of its own.
  ///
  /// Throws [SecondFactorRequired] when a code is needed, [AuthException] on a
  /// refusal, and the transport's own error when there is no answer.
  Future<ScannerUser> signIn(String email, String password) async {
    final res = await _post('auth/sign_in', {
      'user': {'email': email, 'password': password},
    });

    if (res.statusCode != 200 && res.statusCode != 201) {
      throw AuthException(_errorMessage(res), switch (res.statusCode) {
        401 => AuthProblem.wrongCredentials,
        429 => AuthProblem.tooManyTries,
        _ => AuthProblem.unexpected,
      });
    }

    final body = _body(res);
    if (body['mfa_required'] == true) {
      final methods = body['methods'];
      throw SecondFactorRequired(
        token: body['mfa_token'] as String,
        methods: methods is List
            ? methods.whereType<String>().toList()
            : const [],
      );
    }
    return _finish(res, body);
  }

  /// The second step: a code from the authenticator app or a recovery code.
  Future<ScannerUser> verifySecondFactor(
    SecondFactorRequired challenge, {
    String? totp,
    String? recoveryCode,
  }) async {
    final res = await _post('auth/mfa/verify', {
      'mfa_token': challenge.token,
      'totp': ?totp,
      'recovery_code': ?recoveryCode,
    });

    if (res.statusCode != 200) {
      final problem = switch (_errorType(res)) {
        'invalid_mfa_code' => AuthProblem.wrongCode,
        'invalid_mfa_token' => AuthProblem.codeExpired,
        'totp_unreadable' => AuthProblem.codeUnreadable,
        'locked' => AuthProblem.locked,
        _ =>
          res.statusCode == 429
              ? AuthProblem.tooManyTries
              : AuthProblem.unexpected,
      };
      throw AuthException(_errorMessage(res), problem);
    }
    return _finish(res, _body(res));
  }

  /// Asks again whether a proven sign-in may scan by now.
  Future<ScannerUser> completePending(PendingSession pending) async {
    await _assertScannerAccess(pending);
    await _store(pending);
    return pending.user;
  }

  /// Ends a session that was never stored.
  Future<void> discardPending(PendingSession pending) =>
      _endSession(pending.token);

  Future<ScannerUser> _finish(
    http.Response res,
    Map<String, dynamic> body,
  ) async {
    final user = ScannerUser.fromJson(body['user'] as Map<String, dynamic>);
    final token =
        res.headers['authorization']?.replaceFirst(RegExp(r'^Bearer\s+'), '') ??
        body['token'] as String?;
    if (token == null) throw AuthException();

    final session = PendingSession(
      token: token,
      user: user,
      endsAt: _endsAt(body),
    );
    // Nothing is stored for an account the server turns away.
    await _assertScannerAccess(session);
    await _store(session);
    return user;
  }

  Future<void> _store(PendingSession session) async {
    await _storage.write(key: _kToken, value: session.token);
    await _storage.write(key: _kUser, value: jsonEncode(session.user.toJson()));
    final endsAt = session.endsAt;
    if (endsAt != null) {
      await _storage.write(key: _kSessionEnds, value: endsAt.toIso8601String());
    } else {
      await _storage.delete(key: _kSessionEnds);
    }
  }

  /// The end the server names, moved onto this phone's clock.
  DateTime? _endsAt(Map<String, dynamic> body) {
    final session = body['session'];
    if (session is! Map<String, dynamic>) return null;
    final ends = DateTime.tryParse('${session['ends_at']}');
    if (ends == null) return null;
    final server = DateTime.tryParse('${session['server_time']}');
    return server == null
        ? ends
        : ends.add(clock().toUtc().difference(server.toUtc()));
  }

  /// Server-authoritative scan-access probe against the scanner event list.
  ///
  /// Only an explicit **403** means "this account may not scan". A server fault
  /// or a timeout is not an authorization answer: turning one into a refusal
  /// would lock door staff out during an outage.
  Future<void> _assertScannerAccess(PendingSession session) async {
    final http.Response res;
    try {
      res = await _http
          .get(
            Uri.parse('${await baseUrl()}/api/v1/scanner/events'),
            headers: {
              ...await _headers(),
              'Authorization': 'Bearer ${session.token}',
            },
          )
          .timeout(_timeout);
    } catch (_) {
      return;
    }

    if (res.statusCode == 403) {
      throw AuthException(null, AuthProblem.noScanAccess, session);
    }
  }

  static const Duration _timeout = Duration(seconds: 8);
  static const Duration _signOutTimeout = Duration(seconds: 4);

  Future<Map<String, String>> _headers() async => {
    'Accept': 'application/json',
    'X-Kadenz-Client': 'mobile-scanner/1.8.2',
    'X-Device-Id': await deviceId(),
    'Accept-Language': ?language,
  };

  Future<http.Response> _post(String path, Map<String, Object?> body) async {
    final url = Uri.parse('${await baseUrl()}/api/v1/$path');
    final headers = {'Content-Type': 'application/json', ...await _headers()};
    return _http
        .post(url, headers: headers, body: jsonEncode(body))
        .timeout(_timeout);
  }

  /// Ends the session on the server, then forgets it on the phone. The phone
  /// forgets it even when the server cannot be reached.
  Future<void> signOut() async {
    try {
      final current = await token();
      if (current != null) await _endSession(current);
    } finally {
      await _storage.delete(key: _kToken);
      await _storage.delete(key: _kUser);
      await _storage.delete(key: _kSessionEnds);
    }
  }

  Future<void> _endSession(String sessionToken) async {
    try {
      await _http
          .delete(
            Uri.parse('${await baseUrl()}/api/v1/auth/sign_out'),
            headers: {
              ...await _headers(),
              'Authorization': 'Bearer $sessionToken',
            },
          )
          .timeout(_signOutTimeout);
    } catch (_) {
      // Best effort; the session ends by itself.
    }
  }

  static Map<String, dynamic> _body(http.Response res) =>
      jsonDecode(utf8.decode(res.bodyBytes, allowMalformed: true))
          as Map<String, dynamic>;

  static Map<String, dynamic>? _error(http.Response res) {
    try {
      final error = _body(res)['error'];
      return error is Map<String, dynamic> ? error : null;
    } catch (_) {
      return null;
    }
  }

  static String? _errorType(http.Response res) {
    final type = _error(res)?['type'];
    return type is String ? type : null;
  }

  static String? _errorMessage(http.Response res) {
    final error = _error(res);
    final messages = error?['messages'];
    if (messages is List) return messages.join(', ');
    final message = error?['message'];
    return message is String ? message : null;
  }
}
