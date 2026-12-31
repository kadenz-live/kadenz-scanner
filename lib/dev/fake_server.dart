/// A server that exists only in memory, for pictures and tests. Reachable
/// solely through [kUseFakeServer] in a debug or profile build, and from tests.
///
/// Scanned payloads of the form `fake:<name>` pick the answer. Signing in:
/// any address and any password but `wrong`; an address containing `code` asks
/// for the second
/// step (any six digits but 000000), `passkey` offers only a passkey, `none`
/// has no door, `short` gets a session that ends in an hour.
library;

import 'dart:convert';
import 'dart:io' show HttpDate;

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../models/offline_manifest.dart';

class FakeServer {
  FakeServer({DateTime Function()? clock}) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  /// While true every request fails as without a network.
  bool offline = false;

  String _email = 'senta@example.org';
  int _used = 137;
  final Set<String> _admitted = {};

  static const String eventId = 'fake-event';
  static const String eventTitle = 'Pflasterkrawall';

  /// The buttons of the made-up camera.
  static const List<String> payloads = [
    'ok',
    'already_used',
    'not_for_this_event',
    'door_closed',
    'revoked',
    'version_mismatch',
    'event_cancelled',
    'event_not_scannable',
    'event_cutoff_reached',
    'unknown',
    'invalid_signature',
    'something_new',
    'silent',
    'signed_out',
  ];

  late final http.Client client = MockClient((request) async {
    final path = request.url.path;
    final body = request.body.isEmpty
        ? const <String, dynamic>{}
        : jsonDecode(request.body) as Map<String, dynamic>;

    if (offline) throw http.ClientException('no network', request.url);

    if (path.endsWith('/healthz')) return http.Response('ok', 200);
    if (path.endsWith('/auth/sign_in')) return _signIn(body);
    if (path.endsWith('/auth/mfa/verify')) return _verify(body);
    if (path.endsWith('/auth/sign_out')) return http.Response('', 204);
    if (path.endsWith('/scanner/events')) return _events();
    if (path.endsWith('/manifest')) return _manifest();
    if (path.endsWith('/tickets/validate')) {
      return _validate(body['payload'] as String);
    }
    if (path.endsWith('/validate_code')) return _validate('fake:ok');
    if (path.endsWith('/door_codes/search')) {
      return _search(body['q'] as String);
    }
    if (path.contains('/door_codes/')) {
      return _letIn(request.url.pathSegments.last);
    }
    if (path.endsWith('/reconcile')) return _reconcile(body);
    return http.Response('{}', 404);
  });

  http.Response _json(Object body, [int status = 200]) => http.Response.bytes(
    utf8.encode(jsonEncode(body)),
    status,
    headers: {
      'content-type': 'application/json; charset=utf-8',
      'date': HttpDate.format(_clock().toUtc()),
    },
  );

  http.Response _signIn(Map<String, dynamic> body) {
    final user = body['user'] as Map<String, dynamic>;
    _email = user['email'] as String;
    if (user['password'] == 'wrong') {
      return _json({
        'error': {'type': 'invalid_credentials', 'message': 'invalid'},
      }, 401);
    }
    if (_email.contains('code') || _email.contains('passkey')) {
      return _json({
        'mfa_required': true,
        'mfa_token': 'fake-challenge',
        'methods': _email.contains('passkey')
            ? ['webauthn']
            : ['totp', 'webauthn', 'recovery_code'],
      });
    }
    return _session();
  }

  http.Response _verify(Map<String, dynamic> body) => body['totp'] == '000000'
      ? _json({
          'error': {'type': 'invalid_mfa_code', 'message': 'invalid'},
        }, 401)
      : _session();

  http.Response _session() {
    final now = _clock().toUtc();
    final hours = _email.contains('short') ? 1 : 24;
    return _json({
      'user': {'id': 'fake-user', 'email': _email, 'role': 'einlass'},
      'token': 'fake-token',
      'session': {
        'ends_at': now.add(Duration(hours: hours)).toIso8601String(),
        'server_time': now.toIso8601String(),
      },
    });
  }

  http.Response _events() {
    if (_email.contains('none')) {
      return _json({'error': <String, Object>{}}, 403);
    }
    final now = _clock();
    Map<String, Object?> event(
      String id,
      String title,
      DateTime start,
      String venue,
      int total,
      int used,
    ) => {
      'id': id,
      'title': title,
      'starts_at': start.toUtc().toIso8601String(),
      'venue': venue,
      'tickets_total': total,
      'tickets_used': used,
    };
    final today = DateTime(now.year, now.month, now.day, 20);
    return _json({
      'events': [
        event(eventId, eventTitle, today, 'Zeche Nord', 240, _used),
        event(
          'fake-event-2',
          'Kellerkonzert',
          today.add(const Duration(hours: 1)),
          'Blechraum Ost',
          80,
          0,
        ),
        event(
          'fake-event-3',
          'Lautes Wochenende',
          today.add(const Duration(days: 20)),
          'Zeche Nord',
          600,
          0,
        ),
      ],
    });
  }

  http.Response _manifest() {
    final now = _clock().toUtc();
    Map<String, String> entry(String id, String payload, String status) => {
      'id': id,
      'digest': OfflineManifest.digestOf(payload),
      'status': status,
    };
    return _json({
      'event_id': eventId,
      'event_title': eventTitle,
      'manifest_version': 1,
      'generated_at': now.toIso8601String(),
      'valid_until': now.add(const Duration(days: 7)).toIso8601String(),
      'event_state': 'open',
      'tickets': [
        entry('t-ok', 'fake:ok', 'active'),
        entry('t-used', 'fake:already_used', 'used'),
        entry('t-void', 'fake:revoked', 'void'),
      ],
    });
  }

  http.Response _validate(String payload) {
    final name = payload.startsWith('fake:') ? payload.substring(5) : 'unknown';
    final now = _clock().toUtc();
    Map<String, Object?> ticket({String? checkedInAt, int number = 2}) => {
      'id': 't-$name',
      'code': 'TIX-AAAABBBB7NE4',
      'status': 'active',
      'holder_name': 'Jule Brandt',
      'number': number,
      'source': 'free_place',
      'checked_in_at': ?checkedInAt,
      'ticket_type': {'id': null, 'name': 'Frei'},
      'event': {
        'id': eventId,
        'title': 'Lautes Wochenende',
        'starts_at': now.add(const Duration(days: 20)).toIso8601String(),
      },
    };
    http.Response refusal(String status, {Object? ticket, int code = 422}) =>
        _json({
          'ok': false,
          'status': status,
          'message': status,
          'ticket': ?ticket,
        }, code);

    switch (name) {
      case 'ok':
        _used++;
        return _json({
          'ok': true,
          'status': 'ok',
          'message': 'OK',
          'ticket': ticket(),
        });
      case 'already_used':
        return refusal(
          name,
          ticket: ticket(
            checkedInAt: now
                .subtract(const Duration(minutes: 3))
                .toIso8601String(),
            number: 1,
          ),
        );
      case 'door_closed':
        return refusal(name, ticket: ticket());
      case 'unknown':
        return refusal(name, code: 404);
      case 'silent':
        return _json({}, 503);
      case 'signed_out':
        return _json({}, 401);
      case 'something_new':
        return _json({
          'ok': false,
          'status': 'something_new',
          'message': 'Diese Antwort kennt die App noch nicht.',
        }, 422);
      default:
        return refusal(name);
    }
  }

  http.Response _search(String query) {
    if (!query.toLowerCase().contains('bran')) {
      return _json({'bookings': <Object>[], 'more': false});
    }
    Map<String, Object> ticket(String id, int number) => {
      'id': id,
      'number': number,
      'admitted': _admitted.contains(id),
    };
    return _json({
      'bookings': [
        {
          'id': 'b1',
          'name': 'Jule Brandt',
          'tickets': [ticket('d1', 1), ticket('d2', 2)],
        },
        {
          'id': 'b2',
          'name': 'Ole Brandes',
          'tickets': [ticket('d3', 1)],
        },
      ],
      'more': false,
    });
  }

  http.Response _letIn(String id) {
    if (_admitted.add(id)) _used++;
    return _json({
      'ticket': {'id': id, 'number': 1, 'admitted': true},
    });
  }

  http.Response _reconcile(Map<String, dynamic> body) {
    final scans = (body['scans'] as List).length;
    _used += scans;
    return _json({
      'accepted_count': scans,
      'conflicts': <Object>[],
      'duplicates': <Object>[],
    });
  }
}
