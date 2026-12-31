// Typed codes in and out without a network, and what becomes of them when sent.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/widgets.dart';
import 'package:kadenz_scanner/dev/fake_server.dart';
import 'package:kadenz_scanner/l10n/app_localizations.dart';
import 'package:kadenz_scanner/models/door_way.dart';
import 'package:kadenz_scanner/models/offline_manifest.dart';
import 'package:kadenz_scanner/scanning/door_machine.dart';
import 'package:kadenz_scanner/scanning/verdict.dart';
import 'package:kadenz_scanner/screens/scanner_status_labels.dart';
import 'package:kadenz_scanner/services/offline_controller.dart';
import 'package:kadenz_scanner/services/offline_store.dart';

import 'door_machine_test.dart' show Rig;
import 'support/door.dart';

const String code = 'TIX-WXYZ1234ABCD';

/// A rig whose list knows the code of the `good` ticket, at a door with a way
/// out. [kept] is what the phone holds in its secure storage.
Future<(Rig, InMemoryKeyValueStore kept, InMemoryKeyValueStore open)> door(
  WidgetTester tester, {
  String state = 'before',
}) async {
  final open = InMemoryKeyValueStore();
  final kept = InMemoryKeyValueStore();
  final rig = Rig(tester, store: OfflineStore(open, secrets: kept));
  rig.server.listExtra = {'exits': true, 'reentry': 'scan'};
  rig.server.entryExtra = {
    'good': {
      'code_digest': OfflineManifest.codeDigestOf(code),
      'state': state,
      'may_return': true,
    },
  };
  await rig.open();
  return (rig, kept, open);
}

Future<void> type(Rig rig, [String typed = code]) async {
  await rig.machine.typed(typed);
  await rig.flush();
}

Future<List<String>> codesIn(InMemoryKeyValueStore store) async => [
  for (final key in await store.keys()) ?await store.read(key),
].where((value) => value.contains('WXYZ1234ABCD')).toList();

List<Map<String, dynamic>> sent(Rig rig) =>
    (rig.server.bodies.last['scans'] as List).cast<Map<String, dynamic>>();

void main() {
  testWidgets('typed out without a network', (tester) async {
    final (rig, kept, open) = await door(tester, state: 'inside');
    rig.machine.setWay(Direction.leave);
    rig.server.network = false;
    await type(rig);

    expect(rig.verdict, Verdict.wentOut);
    final wire = (await rig.store.loadQueue('e1')).single.toWire();
    expect(wire['ticket_id'], 't-good');
    expect(wire['code'], code);
    expect(wire['direction'], 'out');
    expect(wire.containsKey('token'), isFalse);
    // The code is in the secure storage, and nowhere else.
    expect(await codesIn(kept), [code]);
    expect(await codesIn(open), isEmpty);

    await type(rig);
    expect(rig.verdict, Verdict.alreadyOut);
    await rig.close();
  });

  testWidgets('in, out and in again by typing, then sent in order', (
    tester,
  ) async {
    final (rig, kept, _) = await door(tester);
    rig.server.network = false;
    await type(rig);
    expect(rig.verdict, Verdict.yes);

    // Already in: whoever comes from inside goes out by the button.
    await type(rig);
    expect(rig.verdict, Verdict.alreadyIn);
    expect(rig.outcome!.action, AnswerAction.goesOut);
    await rig.machine.act((rig.machine.state as Answered).serial);
    await rig.flush();
    expect(rig.verdict, Verdict.wentOut);

    rig.machine.setWay(Direction.enter);
    await type(rig);
    expect(rig.verdict, Verdict.justLeft);
    await rig.machine.act((rig.machine.state as Answered).serial);
    await rig.flush();
    expect(rig.verdict, Verdict.yes);
    expect(rig.outcome!.reason, Reason.back);

    rig.server.network = true;
    await rig.list.reconcile();
    final scans = sent(rig);
    expect(scans.map((s) => s['direction']), ['in', 'out', 'in']);
    expect(scans.map((s) => s['code']), everyElement(code));
    expect(scans.map((s) => s['ticket_id']), everyElement('t-good'));
    expect(scans.map((s) => s['scan_id']).toSet(), hasLength(3));
    expect(scans.last['confirm'], isTrue);
    expect(await rig.store.loadQueue('e1'), isEmpty);
    expect(await codesIn(kept), isEmpty);
    await rig.close();
  });

  for (final (way, state, verdict) in const [
    (Direction.enter, 'before', Verdict.yes),
    (Direction.leave, 'inside', Verdict.wentOut),
  ]) {
    testWidgets('a lost answer on the way ${way.wire} is sent as the same scan', (
      tester,
    ) async {
      final (rig, _, _) = await door(tester, state: state);
      rig.machine.setWay(way);
      // The server gets it; the answer does not come back.
      rig.server.onCheck = (_) => throw http.ClientException('lost');
      await type(rig);
      final asked = rig.server.bodies.last;
      expect(rig.verdict, verdict);

      rig.server.onReconcile = (body) => rig.server.json({
        'accepted_count': 0,
        'conflicts': <Object>[],
        'duplicates': [
          {'ticket_id': 't-good', 'idempotent': true},
        ],
      });
      final result = await rig.list.reconcile();
      final scan = sent(rig).single;
      expect(scan['scan_id'], asked['scan_id']);
      expect(scan['ticket_id'], 't-good');
      expect(scan['code'], code);
      expect(scan['direction'], way.wire);
      expect(result.acceptedCount, 1);
      expect(result.conflicts, isEmpty);
      await rig.close();
    });
  }

  // An older server does not read `code`; a wrong code is refused without the
  // ticket's.
  for (final reason in const ['token_required', 'signature_mismatch']) {
    testWidgets('$reason: listed as a conflict, and not sent again', (
      tester,
    ) async {
      final (rig, kept, _) = await door(tester);
      rig.server.network = false;
      await type(rig);

      rig.server.onReconcile = (_) => rig.server.json({
        'accepted_count': 0,
        'conflicts': [
          {'ticket_id': 't-good', 'reason': reason},
        ],
        'duplicates': <Object>[],
      });
      rig.server.network = true;
      // The heartbeat finds the network again and sends.
      await tester.pump(const Duration(seconds: 11));
      await rig.flush();

      final conflict = rig.machine.doubles!.conflicts.single;
      expect(conflict.reason, reason);
      expect(conflict.ticketCode, isNull);
      expect(await rig.store.loadQueue('e1'), isEmpty);
      expect(await codesIn(kept), isEmpty);
      await tester.pump(const Duration(seconds: 90));
      await rig.flush();
      expect(rig.server.count('reconcile'), 1);
      await rig.close();
    });
  }

  testWidgets('no answer in time: asked again, then the list, same scan', (
    tester,
  ) async {
    final (rig, _, _) = await door(tester);
    rig.server.onCheck = (_) => rig.server.json({}, 503);
    await type(rig);

    expect(rig.server.count('validate_code'), 2);
    final ids = [
      for (final body in rig.server.bodies)
        if (body.containsKey('code')) body['scan_id'],
    ];
    expect(ids.toSet(), hasLength(1));
    expect(rig.verdict, Verdict.yes);
    final queued = (await rig.store.loadQueue('e1')).single;
    expect(queued.scanId, ids.first);
    expect(queued.ticketId, 't-good');
    await rig.close();
  });

  testWidgets('"too many requests" keeps nothing and says so', (tester) async {
    final (rig, _, _) = await door(tester);
    rig.server.onCheck = (_) => rig.server.json({}, 429);
    await type(rig);

    expect(rig.server.count('validate_code'), 1);
    expect(rig.verdict, Verdict.notChecked);
    expect(rig.outcome!.notKept, isTrue);
    expect(await rig.store.loadQueue('e1'), isEmpty);
    await rig.close();
  });

  for (final lost in const [false, true]) {
    testWidgets(
      'without a list a typed code is not kept '
      '(${lost ? 'no answer' : 'no network'})',
      (tester) async {
        final rig = Rig(tester);
        rig.server.onManifest = (_) => rig.server.json({}, 500);
        await rig.open();
        if (lost) {
          rig.server.onCheck = (_) => throw http.ClientException('lost');
        } else {
          rig.server.network = false;
        }
        await type(rig);

        expect(rig.verdict, Verdict.notChecked);
        expect(rig.outcome!.reason, Reason.noList);
        expect(rig.outcome!.notKept, isTrue);
        expect(await rig.store.loadQueue('e1'), isEmpty);
        await rig.close();
      },
    );
  }

  testWidgets('the screen says that the code is not saved', (tester) async {
    usePhone(tester);
    for (final (reason, note) in const [
      (Reason.noList, 'Tipp den Code noch mal, sobald Netz da ist.'),
      (Reason.serverSilent, 'Nicht gespeichert. Tipp den Code noch mal.'),
    ]) {
      late String? said;
      await tester.pumpWidget(
        inApp(
          Builder(
            builder: (context) {
              said = OutcomeText.of(
                AppLocalizations.of(context)!,
                Outcome(Verdict.notChecked, reason: reason, notKept: true),
                eventTitle: 'Pflasterkrawall',
                now: DateTime(2027),
              ).note;
              return const SizedBox();
            },
          ),
        ),
      );
      await tester.pump();
      expect(said, contains(note));
    }
  });

  testWidgets('against the made-up server: typed offline, then sent', (
    tester,
  ) async {
    final phone = Door.make(tester, exits: true);
    final list = OfflineController(
      api: phone.services.api,
      eventId: phone.event.id,
      deviceId: 'dev-test',
      store: phone.store,
      clock: phone.services.clock,
    );
    final machine = DoorMachine(
      api: phone.services.api,
      list: list,
      event: phone.event,
      clock: phone.services.clock,
    );
    unawaited(machine.open());
    await settle(tester);

    phone.server.offline = true;
    await machine.typed(FakeServer.ticketCode);
    await settle(tester);
    machine.setWay(Direction.leave);
    await machine.typed(FakeServer.ticketCode);
    await settle(tester);
    expect((machine.state as Answered).outcome.verdict, Verdict.wentOut);
    expect(list.queuedCount, 2);

    phone.server.offline = false;
    final result = await list.reconcile();
    expect(result.acceptedCount, 2);
    expect(result.conflicts, isEmpty);
    machine.dispose();
    list.dispose();
    await tester.pump(const Duration(seconds: 20));
  });
}
