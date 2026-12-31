import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kadenz_scanner/models/queued_scan.dart';
import 'package:kadenz_scanner/models/reconcile_result.dart';
import 'package:kadenz_scanner/models/scan_status.dart';
import 'package:kadenz_scanner/services/api_service.dart';
import 'package:kadenz_scanner/services/auth_service.dart';

ApiService apiAnswering(
  Future<http.Response> Function(http.Request request) handler, {
  ApiTimeouts timeouts = const ApiTimeouts(),
}) {
  FlutterSecureStorage.setMockInitialValues({
    'auth_token': 'tok',
    'device_id': 'dev-1',
  });
  return ApiService(
    AuthService(),
    client: MockClient(handler),
    timeouts: timeouts,
  );
}

http.Response json(
  Object body, [
  int status = 200,
  Map<String, String> headers = const {},
]) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: headers,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('refusals', () {
    for (final code in [404, 422]) {
      test('$code with a status is that refusal', () async {
        final api = apiAnswering(
          (_) async => json({'ok': false, 'status': 'revoked'}, code),
        );
        final result = await api.validate(payload: 'p', eventId: 'e1');
        expect(result.ok, isFalse);
        expect(result.scanStatus, ScanStatus.revoked);
      });
    }

    test('a refusal that claims ok stays a refusal', () {
      final result = ApiService.parseValidation(
        json({'ok': true, 'status': 'ok'}, 422),
      );
      expect(result.ok, isFalse);
    });

    test('404 without a status is not an answer about the ticket', () async {
      final api = apiAnswering(
        (_) async => json({
          'error': {'code': 'not_found'},
        }, 404),
      );
      await expectLater(
        api.validate(payload: 'p', eventId: 'e1'),
        throwsA(
          isA<UnexpectedAnswerException>().having(
            (e) => e.statusCode,
            'status',
            404,
          ),
        ),
      );
    });

    test('every status of the server has its own value', () {
      for (final wire in [
        'ok',
        'already_used',
        'not_for_this_event',
        'unknown',
        'version_mismatch',
        'event_cancelled',
        'event_not_scannable',
        'event_cutoff_reached',
        'revoked',
        'door_closed',
        'invalid_signature',
      ]) {
        expect(ScanStatus.fromWire(wire).wire, wire);
      }
      expect(ScanStatus.fromWire('left'), ScanStatus.unrecognised);
      expect(ScanStatus.fromWire(null), ScanStatus.unrecognised);
      expect(ScanStatus.fromWire(''), ScanStatus.unrecognised);
    });

    test('reads number, source, holder and the optional guest_of', () async {
      final api = apiAnswering(
        (_) async => json({
          'ok': true,
          'status': 'ok',
          'ticket': {
            'id': 't1',
            'number': 3,
            'source': 'free_place',
            'holder_name': 'Łucja Śliwa',
            'guest_of': 'Die Band',
            'ticket_type': {'id': null, 'name': 'Frei'},
          },
        }),
      );
      final result = await api.validate(payload: 'p', eventId: 'e1');
      expect(result.number, 3);
      expect(result.source, 'free_place');
      expect(result.holderName, 'Łucja Śliwa');
      expect(result.guestOf, 'Die Band');
    });

    test('fields of an unexpected type count as absent', () async {
      final api = apiAnswering(
        (_) async => json({
          'ok': true,
          'status': 'ok',
          'ticket': {'id': 7, 'number': '2', 'holder_name': null, 'event': 'x'},
        }),
      );
      final result = await api.validate(payload: 'p', eventId: 'e1');
      expect(result.ticketId, isNull);
      expect(result.number, isNull);
      expect(result.holderName, '');
      expect(result.eventTitle, '');
    });
  });

  group('no answer', () {
    Future<void> expectFor(int status, Matcher matcher) async {
      final api = apiAnswering((_) async => json({}, status));
      await expectLater(
        api.validate(payload: 'p', eventId: 'e1'),
        throwsA(matcher),
      );
    }

    test(
      '401 ends the session',
      () => expectFor(401, isA<SessionEndedException>()),
    );
    test('403 is forbidden', () => expectFor(403, isA<ForbiddenException>()));
    test(
      '429 means not now',
      () => expectFor(429, isA<ServerSilentException>()),
    );
    test(
      '500 means not now',
      () => expectFor(500, isA<ServerSilentException>()),
    );

    test('a failed connection is no network', () async {
      final api = apiAnswering((_) async => throw http.ClientException('down'));
      await expectLater(api.events(), throwsA(isA<NoNetworkException>()));
    });

    test('a request that hangs times out', () async {
      final api = apiAnswering(
        (_) => Future.delayed(const Duration(seconds: 1), () => json({})),
        timeouts: const ApiTimeouts(request: Duration(milliseconds: 20)),
      );
      await expectLater(api.events(), throwsA(isA<ServerSilentException>()));
    });

    test('a body that is not what was asked for is unexpected', () async {
      final api = apiAnswering((_) async => http.Response('<html>', 200));
      await expectLater(
        api.events(),
        throwsA(isA<UnexpectedAnswerException>()),
      );
    });
  });

  group('name or code', () {
    test('searches with the term and reads the bookings', () async {
      late http.Request sent;
      final api = apiAnswering((request) async {
        sent = request;
        return json({
          'bookings': [
            {
              'id': 'b1',
              'name': 'Jule Brandt',
              'tickets': [
                {'id': 'd1', 'number': 1, 'admitted': false},
                {'id': 'd2', 'number': 2, 'admitted': true},
              ],
            },
          ],
          'more': true,
        });
      });

      final result = await api.searchDoor('e1', 'bran');

      expect(sent.method, 'POST');
      expect(sent.url.path, '/api/v1/scanner/events/e1/door_codes/search');
      expect(jsonDecode(sent.body), {'q': 'bran'});
      expect(sent.headers['Authorization'], 'Bearer tok');
      expect(result.more, isTrue);
      expect(result.bookings.single.tickets.map((t) => t.admitted), [
        false,
        true,
      ]);
    });

    test('lets in with a PUT that says admitted', () async {
      late http.Request sent;
      final api = apiAnswering((request) async {
        sent = request;
        return json({
          'ticket': {'id': 'd1', 'number': 1, 'admitted': true},
        });
      });

      await api.letIn('e1', 'd1');

      expect(sent.method, 'PUT');
      expect(sent.url.path, '/api/v1/scanner/events/e1/door_codes/d1');
      expect(jsonDecode(sent.body), {'admitted': true});
    });

    test('carries the code of a refusal', () async {
      final api = apiAnswering(
        (_) async => json({
          'error': {'code': 'door_closed', 'messages': <String>[]},
        }, 422),
      );
      await expectLater(
        api.letIn('e1', 'd1'),
        throwsA(
          isA<UnexpectedAnswerException>().having(
            (e) => e.code,
            'code',
            'door_closed',
          ),
        ),
      );
    });
  });

  test('takes the server\'s clock from the Date header', () async {
    final api = apiAnswering(
      (_) async => json(
        {'events': <Object>[]},
        200,
        {'date': 'Sat, 16 Jan 2027 19:42:00 GMT'},
      ),
    )..clock = () => DateTime.utc(2027, 1, 16, 19, 40);
    await api.events();
    expect(api.serverOffset, const Duration(minutes: 2));
  });

  group('waiting entries', () {
    test(
      'are sent with a scan_id and without what only the phone needs',
      () async {
        late Map<String, dynamic> sent;
        final api = apiAnswering((request) async {
          sent = jsonDecode(request.body) as Map<String, dynamic>;
          return json({'accepted_count': 1, 'conflicts': <Object>[]});
        });
        final scan = QueuedScan(
          ticketId: 't1',
          scannedAt: DateTime.utc(2027, 1, 16, 19),
          deviceId: 'dev-1',
          scanId: 'uuid-1',
          attemptedAt: DateTime.utc(2027, 1, 16, 18, 59),
        );

        await api.reconcile('e1', [scan]);

        expect((sent['scans'] as List).single, {
          'scan_id': 'uuid-1',
          'ticket_id': 't1',
          'scanned_at': '2027-01-16T19:00:00.000Z',
          'device_id': 'dev-1',
        });
        expect(
          QueuedScan.fromJson(scan.toJson()).attemptedAt,
          scan.attemptedAt,
        );
      },
    );

    test('a repeated send counts its duplicates as their first outcome', () {
      final result = ReconcileResult.fromJson({
        'accepted_count': 0,
        'conflicts': <Object>[],
        'duplicates': [
          {'ticket_id': 't1', 'idempotent': true},
          {'ticket_id': 't2', 'reason': 'already_used', 'idempotent': true},
        ],
      });
      expect(result.acceptedCount, 1);
      expect(result.conflicts.single.ticketId, 't2');
    });
  });
}
