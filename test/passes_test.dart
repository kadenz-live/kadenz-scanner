// Passes at the door: where the phone stands, the list on the phone, and what
// is sent.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:kadenz_scanner/models/door_way.dart';
import 'package:kadenz_scanner/models/offline_manifest.dart';
import 'package:kadenz_scanner/scanning/door_machine.dart';
import 'package:kadenz_scanner/scanning/verdict.dart';

import 'door_machine_test.dart' show Rig;

/// A signed code as far as the app reads it: what it is, not who signed it.
String signed(Map<String, Object> claims) =>
    '${base64Url.encode(utf8.encode(jsonEncode(claims))).replaceAll('=', '')}'
    '.signature';

final String passToken = signed({'t': 'p', 'tid': 'p1'});
final String oddToken = signed({'tid': 't9'});

const String code = 'PASS-ABCDEFGH1234';

Map<String, Object?> passEntry(Rig rig, {Map<String, Object?> more = const {}}) {
  final now = rig.now().toUtc();
  return {
    'id': 'p1',
    'digest': OfflineManifest.digestOf(passToken),
    'code_digest': OfflineManifest.codeDigestOf(code),
    'version': 1,
    'kind': 'crew',
    'areas': ['backstage'],
    'valid_from': now.subtract(const Duration(hours: 6)).toIso8601String(),
    'valid_until': now.add(const Duration(hours: 12)).toIso8601String(),
    'status': 'active',
    'event_name_id': 'n1',
    ...more,
  };
}

Future<Rig> open(
  WidgetTester tester, {
  Map<String, Object?> pass = const {},
  Place place = Place.door,
}) async {
  final rig = Rig(tester);
  rig.server.listExtra = {
    'passes': [passEntry(rig, more: pass)],
  };
  await rig.open();
  rig.machine.setPlace(place);
  return rig;
}

void main() {
  testWidgets('nothing is checked before the phone knows where it stands', (
    tester,
  ) async {
    final rig = Rig(tester);
    rig.server.listExtra = {
      'passes': [passEntry(rig)],
    };
    await rig.open();
    expect(rig.machine.askPlace, isTrue);
    await rig.see('good');
    expect(rig.server.count('tickets/validate'), 0);

    rig.machine.setPlace(Place.backstage);
    expect(rig.machine.askPlace, isFalse);
    expect(await rig.list.storedPlace(), Place.backstage);
    await rig.close();
  });

  testWidgets('the place goes with the check; backstage has no ways', (
    tester,
  ) async {
    final rig = await open(tester, place: Place.backstage);
    rig.server.onCheck = (_) => rig.server.refuse('pass_only');
    await rig.see('good');

    expect(rig.server.bodies.last['place'], 'backstage');
    expect(rig.server.bodies.last['direction'], 'in');
    expect(rig.machine.showWays, isFalse);
    expect(rig.verdict, Verdict.passOnly);
    await rig.close();
  });

  testWidgets('a yes to a pass carries what the server says, and no count', (
    tester,
  ) async {
    final rig = await open(tester, place: Place.backstage);
    rig.server.onCheck = (_) => rig.server.json({
      'ok': true,
      'status': 'pass_ok',
      'ticket': null,
      'pass': {
        'id': 'p1',
        'event_name_id': 'n1',
        'kind': 'press',
        'number': 1,
        'companion': true,
        'areas': ['pit'],
        'name': 'Jule Brandt',
        'outlet': 'Beispielmagazin',
      },
    });
    await rig.see(passToken);

    expect(rig.verdict, Verdict.yes);
    final pass = rig.outcome!.pass!;
    expect(pass.name, 'Jule Brandt');
    expect(pass.companion, isTrue);
    expect(pass.goodFor(Place.door), isTrue);
    expect(pass.goodFor(Place.backstage), isFalse);
    expect(rig.machine.inside, 137);
    await rig.close();
  });

  testWidgets('a pass of another event is worded as a pass', (tester) async {
    final rig = await open(tester);
    rig.server.onCheck = (_) => rig.server.refuse('not_for_this_event');
    await rig.see(passToken);

    expect(rig.verdict, Verdict.otherEvent);
    expect(rig.outcome!.pass, isNotNull);
    await rig.close();
  });

  testWidgets('a place the server does not know is asked for again', (
    tester,
  ) async {
    final rig = await open(tester, place: Place.pit);
    rig.server.onCheck = (_) => rig.server.refuse('invalid_place');
    await rig.see(passToken);

    expect(rig.verdict, Verdict.notChecked);
    expect(rig.outcome!.reason, Reason.appTooOld);
    expect(rig.machine.askPlace, isTrue);
    await rig.close();
  });

  testWidgets('without a network: a yes without a name, one arrival a day', (
    tester,
  ) async {
    final rig = await open(tester, place: Place.backstage);
    rig.server.network = false;
    await rig.see(passToken);
    expect(rig.verdict, Verdict.yes);
    expect(rig.outcome!.pass!.kind, 'crew');
    expect(rig.outcome!.pass!.name, isNull);
    expect(rig.outcome!.fromList, isTrue);

    await tester.pump(const Duration(seconds: 10));
    await rig.see(passToken);

    final arrivals = await rig.store.loadArrivals('e1');
    expect(arrivals.map((a) => a.eventNameId), ['n1']);
    expect(await rig.store.loadQueue('e1'), isEmpty);

    rig.server.network = true;
    await rig.list.reconcile();
    final sent = rig.server.bodies.last;
    expect(sent['scans'], isEmpty);
    expect((sent['passes_arrived'] as List).single, {
      'event_name_id': 'n1',
      'scanned_at': isA<String>(),
    });
    expect(jsonEncode(sent), isNot(contains(passToken)));
    expect(await rig.store.loadArrivals('e1'), isEmpty);
    await rig.close();
  });

  testWidgets('a typed pass code is looked up by its digest', (tester) async {
    final rig = await open(tester, place: Place.pit);
    rig.server.network = false;
    await rig.machine.typed(code);
    await rig.flush();

    expect(rig.verdict, Verdict.frontOnly);
    await rig.close();
  });

  testWidgets('the list says when a pass is too early, over or ended', (
    tester,
  ) async {
    final now = DateTime.utc(2027, 1, 16, 19, 40);
    for (final (more, verdict, reason) in [
      (
        {'valid_from': now.add(const Duration(days: 2)).toIso8601String()},
        Verdict.passNotYet,
        Reason.none,
      ),
      (
        {'valid_until': now.subtract(const Duration(days: 2)).toIso8601String()},
        Verdict.passOver,
        Reason.none,
      ),
      ({'status': 'void'}, Verdict.notValid, Reason.passEnded),
    ]) {
      final rig = await open(tester, pass: more);
      rig.server.network = false;
      await rig.see(passToken);
      expect(rig.verdict, verdict);
      expect(rig.outcome!.reason, reason);
      await rig.close();
    }
  });

  testWidgets('a ticket is never looked up among passes', (tester) async {
    final rig = await open(
      tester,
      pass: {'digest': OfflineManifest.digestOf(oddToken)},
    );
    rig.server.network = false;
    await rig.see(oddToken);

    expect(rig.verdict, Verdict.notInList);
    await rig.close();
  });

  testWidgets('a pass is let in by name at the place of the phone', (
    tester,
  ) async {
    final rig = await open(tester, place: Place.backstage);
    rig.server.onCheck = (_) => rig.server.json({
      'ok': true,
      'status': 'pass_ok',
      'ticket': null,
      'pass': {'kind': 'act', 'areas': <String>[]},
    });
    final outcome = await rig.machine.admitPass('p1');

    expect(outcome, LetIn.admitted);
    expect(rig.server.calls.last, 'POST scanner/passes/admit');
    expect(rig.server.bodies.last, {
      'event_id': 'e1',
      'pass_id': 'p1',
      'place': 'backstage',
    });
    expect(rig.verdict, Verdict.yes);
    await rig.close();
  });
}
