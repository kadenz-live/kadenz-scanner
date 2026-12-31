// A code typed by hand: with its kind or without, with and without a network.
import 'package:flutter_test/flutter_test.dart';
import 'package:kadenz_scanner/models/door_way.dart';
import 'package:kadenz_scanner/models/offline_manifest.dart';
import 'package:kadenz_scanner/scanning/verdict.dart';
import 'package:kadenz_scanner/screens/name_or_code_screen.dart';

import 'door_machine_test.dart' show Rig;

/// The pass of the list; its page writes `ABCD EFGH 1234`.
const String passCode = 'PASS-ABCDEFGH1234';

/// The ticket of the list, where the list knows ticket codes.
const String ticketCode = 'TIX-WXYZ1234ABCD';

/// [codes]: the code of the `good` ticket in the list; none for a list from an
/// older server. [more] goes into that entry.
Future<Rig> open(
  WidgetTester tester, {
  String? codes,
  Map<String, Object?> more = const {},
  Place place = Place.door,
}) async {
  final rig = Rig(tester);
  if (codes != null) {
    rig.server.entryExtra = {
      'good': {
        'code_digest': OfflineManifest.codeDigestOf(codes),
        'state': 'before',
        ...more,
      },
    };
  }
  final now = rig.now().toUtc();
  rig.server.listExtra = {
    'passes': [
      {
        'id': 'p1',
        'digest': 'none',
        'code_digest': OfflineManifest.codeDigestOf(passCode),
        'version': 1,
        'kind': 'crew',
        'areas': <String>[],
        'valid_from': now.subtract(const Duration(hours: 1)).toIso8601String(),
        'valid_until': now.add(const Duration(hours: 9)).toIso8601String(),
        'status': 'active',
        'event_name_id': 'n1',
      },
    ],
  };
  await rig.open();
  rig.machine.setPlace(place);
  return rig;
}

Future<void> type(WidgetTester tester, Rig rig, String input) async {
  await rig.machine.typed(wholeCode(input)!);
  await rig.flush();
}

void main() {
  for (final (input, sent, pass) in const [
    ('tix-abcd efgh 1234', 'TIX-ABCDEFGH1234', false),
    ('pass-abcd-efgh-1234', passCode, true),
    ('abcd efgh 1234', 'ABCDEFGH1234', true),
  ]) {
    testWidgets('"$input" goes to the server as $sent', (tester) async {
      final rig = await open(tester);
      rig.server.onCheck = (_) => pass
          ? rig.server.json({
              'ok': true,
              'status': 'pass_ok',
              'ticket': null,
              'pass': {'kind': 'crew', 'areas': <String>[]},
            })
          : rig.server.admit();
      await type(tester, rig, input);

      expect(rig.server.calls.last, 'POST scanner/events/e1/validate_code');
      expect(rig.server.bodies.last['code'], sent);
      expect(rig.verdict, Verdict.yes);
      expect(rig.outcome!.pass != null, pass);
      await rig.close();
    });
  }

  for (final input in const ['pass-abcd-efgh-1234', 'abcd efgh 1234']) {
    testWidgets('without a network "$input" finds the pass', (tester) async {
      final rig = await open(tester);
      rig.server.network = false;
      await type(tester, rig, input);

      expect(rig.verdict, Verdict.yes);
      expect(rig.outcome!.pass!.kind, 'crew');
      final arrivals = await rig.store.loadArrivals('e1');
      expect(arrivals.map((a) => a.eventNameId), ['n1']);
      await rig.close();
    });
  }

  for (final input in const ['tix-wxyz 1234 abcd', 'WXYZ-1234-ABCD']) {
    testWidgets('without a network "$input" is judged and queued as a scan', (
      tester,
    ) async {
      final rig = await open(tester, codes: ticketCode);
      rig.server.network = false;
      await type(tester, rig, input);

      expect(rig.verdict, Verdict.yes);
      expect(rig.outcome!.pass, isNull);
      expect(rig.machine.inside, 138);
      final queued = (await rig.store.loadQueue('e1')).single;
      expect(queued.ticketId, 't-good');
      expect(queued.scanId, isNotEmpty);
      // No code from a QR, so no way either: the server takes it as a way in.
      final wire = queued.toWire();
      expect(wire.containsKey('token'), isFalse);
      expect(wire.containsKey('direction'), isFalse);
      expect(wire.containsKey('clock_offset'), isFalse);

      // Typed again, or scanned: the same ticket.
      await type(tester, rig, input);
      expect(rig.verdict, Verdict.alreadyIn);
      expect(rig.outcome!.action, isNull);
      await rig.see('good');
      expect(rig.verdict, Verdict.alreadyIn);

      rig.server.network = true;
      await rig.list.reconcile();
      final sent = (rig.server.bodies.last['scans'] as List).single as Map;
      expect(sent['ticket_id'], 't-good');
      expect(await rig.store.loadQueue('e1'), isEmpty);
      await rig.close();
    });
  }

  testWidgets('the twelve characters are a ticket before they are a pass', (
    tester,
  ) async {
    final rig = await open(tester, codes: 'TIX-ABCDEFGH1234');
    rig.server.network = false;
    await type(tester, rig, 'abcd efgh 1234');

    expect(rig.verdict, Verdict.yes);
    expect(rig.outcome!.pass, isNull);
    expect(await rig.store.loadArrivals('e1'), isEmpty);
    await rig.close();
  });

  testWidgets('a typed ticket is judged like a scanned one', (tester) async {
    for (final (more, place, way, verdict) in const [
      (
        <String, Object?>{'status': 'void'},
        Place.door,
        Direction.enter,
        Verdict.notValid,
      ),
      (<String, Object?>{}, Place.pit, Direction.enter, Verdict.passOnly),
      // Going out takes the code from the QR.
      (
        <String, Object?>{'state': 'inside'},
        Place.door,
        Direction.leave,
        Verdict.notChecked,
      ),
    ]) {
      final rig = await open(
        tester,
        codes: ticketCode,
        more: more,
        place: place,
      );
      rig.machine.setWay(way);
      rig.server.network = false;
      await type(tester, rig, ticketCode);

      expect(rig.verdict, verdict);
      expect(await rig.store.loadQueue('e1'), isEmpty);
      await rig.close();
    }
  });

  testWidgets('a code the list does not know is "not in the list"', (
    tester,
  ) async {
    final rig = await open(tester, codes: ticketCode);
    rig.server.network = false;
    await type(tester, rig, 'wxyz wxyz 9999');

    expect(rig.verdict, Verdict.notInList);
    await rig.close();
  });

  // A list from an older server knows no ticket codes.
  for (final input in const ['tix-abcd efgh 1234', 'wxyz wxyz 9999']) {
    testWidgets('with an older list "$input" needs the network', (tester) async {
      final rig = await open(tester);
      rig.server.network = false;
      await type(tester, rig, input);

      // It may be a ticket's: no verdict, and nothing kept.
      expect(rig.verdict, Verdict.notChecked);
      expect(rig.outcome!.reason, Reason.codeNeedsNetwork);
      expect(await rig.store.loadQueue('e1'), isEmpty);
      expect(await rig.store.loadArrivals('e1'), isEmpty);
      await rig.close();
    });
  }
}
