/// A server that exists only in memory, for pictures and tests. Reachable
/// solely through [kUseFakeServer] in a debug build, and from tests.
///
/// Scanned payloads of the form `fake:<name>` pick the answer. Signing in:
/// any address and any password but `wrong`; an address containing `code` asks
/// for the second
/// step (any six digits but 000000), `passkey` offers only a passkey, `none`
/// has no door, `short` gets a session that ends in an hour.
///
/// With [FakeServer.exits] the `ok` ticket can go out and come back in. With
/// [FakeServer.passes] the event has passes; the `pass_…` payloads are a crew
/// pass for backstage, so at the pit it is for the front only. Typed by hand:
/// `TIX-FAKE-TICK-0001` and `PASS-FAKE-PASS-0001`. Without a network the
/// typed ticket goes in and out like the scanned one and is sent later.
///
/// Search: `bran` finds bookings, `mara` guests, `kim` passes. Each ticket says
/// where its holder is, and by name they go out and back in.
///
/// Chips can be tied to whoever was let in, and ended from the search.
library;

import 'dart:convert';
import 'dart:io' show HttpDate;

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../models/offline_manifest.dart';

class FakeServer {
  FakeServer({
    DateTime Function()? clock,
    this.exits = true,
    this.passes = true,
  }) : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;

  final bool exits;
  final bool passes;

  static const String passCode = 'PASS-FAKEPASS0001';
  static const String ticketCode = 'TIX-FAKETICK0001';

  /// Where the holder of the `ok` ticket is: null before the first time in.
  bool? _inside;
  DateTime? _lastIn;
  DateTime? _lastOut;

  /// First answers by scan id, for a repeat.
  final Map<String, http.Response> _answered = {};

  /// While true every request fails as without a network.
  bool offline = false;

  String _email = 'senta@example.org';
  int _used = 137;
  final Set<String> _admitted = {};

  /// Where each one let in by name is, and since when they are out.
  final Map<String, DateTime?> _outSince = {};

  /// Made up, like the chips.
  static final List<int> chipKey = List.generate(32, (i) => i);

  /// The chips that count: number to id and ticket.
  final Map<String, ({String id, String ticket})> _chips = {};
  int _chipCount = 0;

  /// Scans taken from a phone, so that none counts twice.
  final Set<String> _reconciled = {};

  static const String eventId = 'fake-event';
  static const String eventTitle = 'Pflasterkrawall';

  /// The buttons of the made-up camera.
  static const List<String> payloads = [
    'ok',
    'already_used',
    'no_reentry',
    'no_exit',
    'scan_id_used',
    'pass_ok',
    'pass_not_yet',
    'pass_over',
    'pass_ended',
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
    if (path.endsWith('/chips')) return _tieChip(body);
    if (path.contains('/chips/')) {
      final id = request.url.pathSegments.last;
      final before = _chips.length;
      _chips.removeWhere((_, chip) => chip.id == id);
      return _chips.length < before
          ? http.Response('', 204)
          : _json({
              'error': {'type': 'chip_unknown', 'message': ''},
            }, 404);
    }
    if (path.endsWith('/tickets/validate')) {
      final chip = body['chip'] as String?;
      if (chip != null) return _scanChip(chip, body);
      return _scan(body['payload'] as String, body);
    }
    if (path.endsWith('/validate_code')) {
      final code = body['code'] as String;
      // With its kind, or the twelve characters of the pass alone.
      final pass = code.startsWith('PASS-') || passCode.endsWith('-$code');
      return _scan(pass ? 'fake:pass_ok' : 'fake:ok', body);
    }
    if (path.endsWith('/passes/admit')) return _scan('fake:pass_ok', body);
    if (path.contains('/guest_invitations/')) {
      return _admitGuest(
        request.url.pathSegments[request.url.pathSegments.length - 2],
        body['number'] as int,
      );
    }
    if (path.endsWith('/door_codes/search')) {
      return _search(body['q'] as String);
    }
    if (path.contains('/door_codes/')) {
      final id = request.url.pathSegments.last;
      return body['direction'] == null ? _letIn(id) : _scanByName(id, body);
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
      'exits': exits,
      if (exits) 'reentry': 'scan',
      'names': true,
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

  http.Response _tieChip(Map<String, dynamic> body) {
    final uid = body['uid'] as String;
    final ticket = body['door_code_id'] as String;
    http.Response refusal(String type, {String? chip}) => _json({
      'error': {
        'type': type,
        'code': type,
        'messages': [type],
        if (chip != null) 'chip': {'id': chip},
      },
    }, 422);
    final held = _chips[uid];
    if (held != null && held.ticket != ticket) {
      return refusal('chip_taken', chip: held.id);
    }
    if (!_admitted.contains(ticket)) return refusal('chip_not_in');
    if (held == null) {
      // A second chip ends the first.
      _chips
        ..removeWhere((_, chip) => chip.ticket == ticket)
        ..[uid] = (id: 'chip-${++_chipCount}', ticket: ticket);
    }
    return _json({
      'chip': {'id': _chips[uid]!.id, 'door_code_id': ticket},
    }, held == null ? 201 : 200);
  }

  Map<String, Object>? _chipOf(String ticket) {
    for (final chip in _chips.values) {
      if (chip.ticket == ticket) return {'id': chip.id};
    }
    return null;
  }

  http.Response _scanChip(String uid, Map<String, dynamic> body) {
    final chip = _chips[uid];
    if (chip == null) {
      return _json({
        'ok': false,
        'status': 'unknown',
        'reason': 'chip_unknown',
        'ticket': null,
        'message': 'unknown',
      }, 404);
    }
    // A chip does not tell the code of its ticket.
    if (chip.ticket == 't-ok') {
      final answer = _scan('fake:ok', body);
      final said = jsonDecode(answer.body) as Map<String, dynamic>;
      (said['ticket'] as Map<String, dynamic>?)?.remove('code');
      return _json(said, answer.statusCode);
    }
    // The others are found by name only; what happens to them is the same.
    final answer = _scanByName(chip.ticket, body);
    final said = jsonDecode(answer.body) as Map<String, dynamic>;
    final error = said['error'] as Map<String, dynamic>?;
    return _json({
      'ok': error == null,
      'status': error?['code'] ?? said['status'],
      'message': '',
      'direction': body['direction'],
      'ticket': _ticket(chip.ticket)..remove('code'),
    }, answer.statusCode);
  }

  http.Response _manifest() {
    final now = _clock().toUtc();
    final digests = {
      for (final chip in _chips.entries)
        chip.value.ticket: OfflineManifest.digestOf(
          Hmac(sha256, chipKey).convert(ascii.encode(chip.key)).toString(),
        ),
    };
    Map<String, Object> entry(String id, String payload, String status) => {
      'id': id,
      'digest': OfflineManifest.digestOf(payload),
      'code_digest': OfflineManifest.codeDigestOf(
        id == 't-ok' ? ticketCode : 'TIX-$id',
      ),
      'status': status,
      if (exits)
        'state': status == 'used'
            ? 'inside'
            : _inside == null || id != 't-ok'
            ? 'before'
            : _inside!
            ? 'inside'
            : 'out',
      'chip': ?digests[id],
    };
    Map<String, Object> pass(
      String name, {
      DateTime? from,
      DateTime? until,
      String status = 'active',
    }) => {
      'id': 'p-$name',
      'digest': OfflineManifest.digestOf('fake:$name'),
      'code_digest': OfflineManifest.codeDigestOf(
        name == 'pass_ok' ? passCode : 'PASS-$name',
      ),
      'version': 1,
      'kind': 'crew',
      'areas': ['backstage'],
      'valid_from': (from ?? now.subtract(const Duration(hours: 6)))
          .toIso8601String(),
      'valid_until': (until ?? now.add(const Duration(hours: 12)))
          .toIso8601String(),
      'status': status,
      'event_name_id': 'n-$name',
    };
    return _json({
      'event_id': eventId,
      'event_title': eventTitle,
      'manifest_version': 1,
      'generated_at': now.toIso8601String(),
      'valid_until': now.add(const Duration(days: 7)).toIso8601String(),
      'event_state': 'open',
      'exits': exits,
      if (exits) 'reentry': 'scan',
      if (digests.isNotEmpty) 'chip_key': base64.encode(chipKey),
      'tickets': [
        entry('t-ok', 'fake:ok', 'active'),
        entry('t-used', 'fake:already_used', 'used'),
        entry('t-void', 'fake:revoked', 'void'),
      ],
      if (passes)
        'passes': [
          pass('pass_ok'),
          pass('pass_not_yet', from: now.add(const Duration(hours: 9))),
          pass('pass_over', until: now.subtract(const Duration(hours: 1))),
          pass('pass_ended', status: 'void'),
        ],
    });
  }

  /// One check: the answer says the way back, and the first answer of a scan id
  /// is given again.
  http.Response _scan(String payload, Map<String, dynamic> body) {
    final name = payload.startsWith('fake:') ? payload.substring(5) : 'unknown';
    final scanId = body['scan_id'] as String?;
    final first = scanId == null ? null : _answered[scanId];
    // "Let in anyway" asks again with the id of the question.
    if (first != null && body['confirm'] != true) return first;

    final place = body['place'] as String? ?? 'door';
    final direction = body['direction'] as String?;
    final http.Response answer;
    if (name.startsWith('pass_') || name == 'front_only') {
      answer = _pass(name, place);
    } else if (place != 'door') {
      answer = _json({
        'ok': false,
        'status': 'pass_only',
        'message': 'pass_only',
      }, 422);
    } else if (name == 'ok' && exits && direction != null) {
      answer = _comeAndGo(direction == 'out', body['confirm'] == true);
    } else {
      answer = _validate(payload);
    }
    final said = jsonDecode(answer.body) as Map<String, dynamic>;
    final echoed = direction != null && said.containsKey('status')
        ? _json({...said, 'direction': direction}, answer.statusCode)
        : answer;
    if (scanId != null && answer.statusCode < 500) _answered[scanId] = echoed;
    return echoed;
  }

  Map<String, Object?> _ticket(String id, {int number = 2}) => {
    'id': id,
    'code': 'TIX-AAAABBBB7NE4',
    'status': 'active',
    'holder_name': 'Jule Brandt',
    'number': number,
    'source': 'free_place',
    'ticket_type': {'id': null, 'name': 'Frei'},
    'chip': ?_chipOf(id),
    'event': {
      'id': eventId,
      'title': 'Lautes Wochenende',
      'starts_at': _clock()
          .toUtc()
          .add(const Duration(days: 20))
          .toIso8601String(),
    },
  };

  http.Response _comeAndGo(bool out, bool confirm) {
    final now = _clock().toUtc();
    final String status;
    if (out) {
      status = switch (_inside) {
        true => 'went_out',
        false => 'already_out',
        null => 'not_in_yet',
      };
    } else if (_inside == null) {
      status = 'ok';
    } else if (_inside!) {
      status = 'already_used';
    } else if (!confirm &&
        now.difference(_lastOut!) < const Duration(minutes: 2)) {
      status = 'just_left';
    } else {
      status = 'returned';
    }
    switch (status) {
      case 'ok' || 'returned':
        if (status == 'ok') _used++;
        _admitted.add('t-ok');
        _inside = true;
        _lastIn = now;
      case 'went_out':
        _inside = false;
        _lastOut = now;
    }
    final ok = const {'ok', 'returned', 'went_out'}.contains(status);
    return _json({
      'ok': ok,
      'status': status,
      'message': status,
      'ticket': _ticket('t-ok'),
      'last_in_at': ?_lastIn?.toIso8601String(),
      'last_out_at': ?_lastOut?.toIso8601String(),
    }, ok ? 200 : 422);
  }

  http.Response _pass(String name, String place) {
    final now = _clock().toUtc();
    final status = name == 'pass_ok' && place == 'pit' ? 'front_only' : name;
    final ok = status == 'pass_ok';
    return _json({
      'ok': ok,
      'status': status,
      'message': status,
      'ticket': null,
      // A pass that no longer works tells nothing.
      if (status != 'pass_ended')
        'pass': {
          'id': 'p-$name',
          'event_name_id': 'n-$name',
          'kind': 'crew',
          'number': 0,
          'companion': false,
          'areas': ['backstage'],
          'valid_from': now
              .add(Duration(hours: status == 'pass_not_yet' ? 9 : -6))
              .toIso8601String(),
          'valid_until': now
              .add(Duration(hours: status == 'pass_over' ? -1 : 12))
              .toIso8601String(),
          'name': 'Kim Sander',
          'act': 'Pflasterkrawall',
        },
    }, ok ? 200 : 422);
  }

  http.Response _admitGuest(String invitation, int number) {
    final id = 'g-$invitation-$number';
    final already = !_admitted.add(id);
    if (!already) _used++;
    return _json({
      'ticket': {'id': id, 'number': 1, 'admitted': true},
      'already_in': already,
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
      'chip': ?_chipOf('t-$name'),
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
      case 'no_reentry' || 'no_exit':
        return refusal(name, ticket: ticket());
      case 'ok':
        _used++;
        _admitted.add('t-ok');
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
    final term = query.toLowerCase();
    if (term.contains('mara')) return _guests();
    if (passes && term.contains('kim')) {
      return _json({
        'bookings': <Object>[],
        'passes': [
          {
            'event_name_id': 'n-pass_ok',
            'name': 'Kim Sander',
            'kind': 'crew',
            'act': 'Pflasterkrawall',
            'passes': [
              {'id': 'p-pass_ok', 'number': 0},
              {'id': 'p-pass_ok-1', 'number': 1},
            ],
          },
        ],
        'more': false,
      });
    }
    if (!term.contains('bran')) {
      return _json({'bookings': <Object>[], 'more': false});
    }
    Map<String, Object> ticket(String id, int number) => _row(id, number);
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

  http.Response _guests() => _json({
    'bookings': [
      {
        'id': 'gb1',
        'name': 'Mara Stein',
        'guest_of': 'Zeche Nord',
        'companion': false,
        'tickets': [_row('gt1', 1)],
      },
    ],
    'guests': [
      {
        'id': 'i1',
        'name': 'Mara Holt',
        'guest_of': 'Pflasterkrawall',
        'open_numbers': [
          for (final number in const [0, 1])
            if (!_admitted.contains('g-i1-$number')) number,
        ],
      },
    ],
    'more': false,
  });

  /// A ticket as the search shows it.
  Map<String, Object> _row(String id, int number) => {
    'id': id,
    'number': number,
    'admitted': _admitted.contains(id),
    'where': !_admitted.contains(id)
        ? 'before'
        : _outSince[id] == null
        ? 'inside'
        : 'out',
    'chip': ?_chipOf(id),
  };

  http.Response _letIn(String id) {
    final already = _admitted.contains(id) && _outSince[id] == null;
    if (_admitted.add(id)) _used++;
    _outSince.remove(id);
    return _json({
      'ticket': {'id': id, 'number': 1, 'admitted': true},
      'already_in': already,
    });
  }

  /// Out, or back in, by name. A refusal names its reason like any other error.
  http.Response _scanByName(String id, Map<String, dynamic> body) {
    final scanId = body['scan_id'] as String?;
    final first = scanId == null ? null : _answered[scanId];
    if (first != null && body['confirm'] != true) return first;

    final now = _clock().toUtc();
    final direction = body['direction'] as String;
    final known = _admitted.contains(id);
    final since = _outSince[id];
    final String status;
    if (direction == 'out') {
      status = !exits
          ? 'no_exit'
          : !known
          ? 'not_in_yet'
          : since != null
          ? 'already_out'
          : 'went_out';
    } else if (!known) {
      status = 'ok';
    } else if (since == null) {
      status = 'already_used';
    } else if (body['confirm'] != true &&
        now.difference(since) < const Duration(minutes: 2)) {
      status = 'just_left';
    } else {
      status = 'returned';
    }
    switch (status) {
      case 'ok' || 'returned':
        if (_admitted.add(id)) _used++;
        _outSince.remove(id);
      case 'went_out':
        _outSince[id] = now;
    }
    final answer = const {'ok', 'returned', 'went_out'}.contains(status)
        ? _json({
            'ticket': {'id': id, 'number': 1, 'admitted': true},
            'ok': true,
            'status': status,
            'direction': direction,
          })
        : _json({
            'error': {
              'type': 'unprocessable',
              'code': status,
              'messages': [status],
            },
          }, 422);
    if (scanId != null) _answered[scanId] = answer;
    return answer;
  }

  /// The code of each ticket on the list, without prefix, blanks and hyphens.
  static String _bare(String code) {
    final plain = code.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');
    return plain.length == 15 ? plain.substring(3) : plain;
  }

  http.Response _reconcile(Map<String, dynamic> body) {
    var accepted = 0;
    final conflicts = <Object>[];
    final duplicates = <Object>[];
    for (final scan in (body['scans'] as List).cast<Map<String, dynamic>>()) {
      final scanId = scan['scan_id'] as String?;
      final ticketId = scan['ticket_id'] as String;
      final code = scan['code'] as String?;
      Map<String, Object?> entry([String? reason]) => {
        'ticket_id': ticketId,
        'scan_id': ?scanId,
        'scanned_at': scan['scanned_at'],
        'reason': ?reason,
      };
      if (scanId != null &&
          (_answered.containsKey(scanId) || !_reconciled.add(scanId))) {
        duplicates.add(entry());
        continue;
      }
      final own = ticketId == 't-ok' ? ticketCode : 'TIX-$ticketId';
      if (code != null && _bare(code) != _bare(own)) {
        conflicts.add(entry('signature_mismatch'));
        continue;
      }
      accepted++;
      final out = scan['direction'] == 'out';
      final time = DateTime.parse(scan['scanned_at'] as String);
      if (!out && (ticketId != 't-ok' || _inside == null)) _used++;
      if (ticketId == 't-ok') {
        _inside = !out;
        out ? _lastOut = time : _lastIn = time;
      }
    }
    return _json({
      'accepted_count': accepted,
      'conflicts': conflicts,
      'duplicates': duplicates,
    });
  }
}
