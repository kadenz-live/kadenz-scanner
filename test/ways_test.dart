// Out and in again: the two ways, online and without a network.
import 'package:flutter_test/flutter_test.dart';
import 'package:kadenz_scanner/models/door_way.dart';
import 'package:kadenz_scanner/models/offline_manifest.dart';
import 'package:kadenz_scanner/scanning/door_machine.dart';
import 'package:kadenz_scanner/scanning/presence.dart';
import 'package:kadenz_scanner/scanning/verdict.dart';
import 'package:kadenz_scanner/services/offline_store.dart';

import 'door_machine_test.dart' show Rig;

/// An event with a way out, whose list says so.
Future<Rig> open(WidgetTester tester, {String reentry = 'scan'}) async {
  final rig = Rig(tester);
  rig.server.listExtra = {'exits': true, 'reentry': reentry};
  rig.server.entryExtra = {
    'good': {'state': 'before'},
  };
  rig.server.onEvents = (_) => rig.server.json({
    'events': [
      {
        'id': 'e1',
        'title': 'Pflasterkrawall',
        'starts_at': '2027-01-16T19:00:00Z',
        'tickets_total': 240,
        'tickets_used': 137,
        'exits': true,
        'reentry': reentry,
      },
    ],
  });
  await rig.open();
  return rig;
}

/// The next showing: the code leaves the view and comes back.
Future<void> again(WidgetTester tester, Rig rig, [int seconds = 5]) async {
  await tester.pump(Duration(seconds: seconds));
  await rig.flush();
  await rig.see('good');
}

int serialOf(Rig rig) => (rig.machine.state as Answered).serial;

void main() {
  testWidgets('every scan says the way, its id and the phone', (tester) async {
    final rig = await open(tester);
    rig.server.onCheck = (_) => rig.server.admit();
    await rig.see('good');

    final sent = rig.server.bodies.last;
    expect(sent['direction'], 'in');
    expect(sent['place'], 'door');
    expect(sent['scan_id'], isNotEmpty);
    expect(sent['device_id'], 'dev-1');
    expect(sent.containsKey('confirm'), isFalse);
    await rig.close();
  });

  testWidgets('an answer that does not say the way back is never a yes', (
    tester,
  ) async {
    final rig = await open(tester);
    rig.server
      ..echoesWay = false
      ..onCheck = (_) => rig.server.admit();
    await rig.see('good');

    expect(rig.verdict, Verdict.notChecked);
    expect(rig.outcome!.reason, Reason.unknownAnswer);
    expect(rig.machine.inside, 137);
    expect(rig.list.hasAdmitted('t-good'), isFalse);
    await rig.close();
  });

  testWidgets('going out is its own answer and does not count', (tester) async {
    final rig = await open(tester);
    rig.machine.setWay(Direction.leave);
    rig.server.onCheck = (_) => rig.server.json({
      'ok': true,
      'status': 'went_out',
      'ticket': {'id': 't-good', 'source': 'free_place'},
    });
    await rig.see('good');

    expect(rig.server.bodies.last['direction'], 'out');
    expect(rig.verdict, Verdict.wentOut);
    expect(rig.machine.inside, 137);
    expect(rig.machine.insideNow, 136);
    await rig.close();
  });

  testWidgets('"already in" offers the way out, without switching', (
    tester,
  ) async {
    final rig = await open(tester);
    rig.server.onCheck = (body) => body['direction'] == 'out'
        ? rig.server.json({'ok': true, 'status': 'went_out'})
        : rig.server.refuse(
            'already_used',
            ticket: {'id': 't-good', 'source': 'free_place'},
          );
    await rig.see('good');
    expect(rig.outcome!.action, AnswerAction.goesOut);
    final asked = rig.server.bodies.last['scan_id'];

    await rig.machine.act(serialOf(rig));
    await rig.flush();

    expect(rig.verdict, Verdict.wentOut);
    expect(rig.server.bodies.last['direction'], 'out');
    expect(rig.server.bodies.last['scan_id'], isNot(asked));
    expect(rig.machine.way, Direction.enter);
    await rig.close();
  });

  testWidgets('a ticket that cannot go out has no button', (tester) async {
    final rig = await open(tester);
    rig.server.onCheck = (_) =>
        rig.server.refuse('already_used', ticket: {'id': 't-good'});
    await rig.see('good');

    expect(rig.verdict, Verdict.alreadyIn);
    expect(rig.outcome!.action, isNull);
    await rig.close();
  });

  testWidgets('with stamps there is no way out and no button', (tester) async {
    final rig = await open(tester, reentry: 'stamp');
    rig.server.onCheck = (_) =>
        rig.server.refuse(
          'already_used',
          ticket: {'id': 't-good', 'source': 'free_place'},
        );
    await rig.see('good');

    expect(rig.machine.showWays, isFalse);
    expect(rig.outcome!.action, isNull);
    await rig.close();
  });

  testWidgets('"let in anyway" asks again under the same scan id', (
    tester,
  ) async {
    final rig = await open(tester);
    rig.server.onCheck = (body) => body['confirm'] == true
        ? rig.server.json({
            'ok': true,
            'status': 'returned',
            'ticket': {'id': 't-good'},
          })
        : rig.server.refuse('just_left', ticket: {'id': 't-good'});
    await rig.see('good');
    expect(rig.verdict, Verdict.justLeft);
    expect(rig.outcome!.action, AnswerAction.comeInAnyway);
    final asked = rig.server.bodies.last['scan_id'];

    await rig.machine.act(serialOf(rig));
    await rig.flush();

    expect(rig.server.bodies.last['confirm'], isTrue);
    expect(rig.server.bodies.last['scan_id'], asked);
    expect(rig.verdict, Verdict.yes);
    expect(rig.outcome!.reason, Reason.back);
    expect(rig.machine.inside, 137);
    await rig.close();
  });

  testWidgets('a repeat shows the first answer again, without a sound', (
    tester,
  ) async {
    final rig = await open(tester);
    var asked = 0;
    rig.server.onCheck = (_) => ++asked == 1
        ? rig.server.admit()
        : rig.server.json({
            'ok': true,
            'status': 'ok',
            'repeat': true,
            'ticket': {'id': 't-good'},
          });
    await rig.see('good');
    await again(tester, rig, 4);

    expect(rig.verdict, Verdict.yes);
    expect((rig.machine.state as Answered).silent, isTrue);
    expect(rig.machine.history.length, 1);
    expect(rig.machine.inside, 138);
    await rig.close();
  });

  testWidgets('without a network only who was seen going out comes back', (
    tester,
  ) async {
    final rig = await open(tester);
    rig.server.entryExtra = {
      'good': {'state': 'inside'},
    };
    expect(await rig.machine.reloadList(), isTrue);
    rig.server.network = false;

    await rig.see('good');
    expect(rig.verdict, Verdict.alreadyIn);
    expect(rig.outcome!.action, AnswerAction.goesOut);

    await rig.machine.act(serialOf(rig));
    await rig.flush();
    expect(rig.verdict, Verdict.wentOut);

    // Straight back: asked once.
    await again(tester, rig);
    expect(rig.verdict, Verdict.justLeft);
    await rig.machine.act(serialOf(rig));
    await rig.flush();
    expect(rig.verdict, Verdict.yes);
    expect(rig.outcome!.reason, Reason.back);

    final queue = await rig.store.loadQueue('e1');
    expect(
      [for (final s in queue) s.direction],
      [Direction.leave.wire, Direction.enter.wire],
    );
    expect(queue.last.confirm, isTrue);
    expect(queue.last.firstEntry, isFalse);
    for (final scan in queue) {
      final wire = scan.toWire();
      expect(wire['token'], 'good');
      expect(wire['scan_id'], isNotEmpty);
      expect(wire['list_loaded_at'], isNotNull);
      expect(wire.containsKey('clock_offset'), isTrue);
    }
    // Nobody new: the counter stands.
    expect(rig.machine.inside, 137);
    await rig.close();
  });

  testWidgets('the way is kept for the event and is "in" for another one', (
    tester,
  ) async {
    final store = OfflineStore(InMemoryKeyValueStore());
    expect(await store.takeWay('e1'), 'in');
    await store.saveWay('e1', 'out');
    expect(await store.takeWay('e1'), 'out');
    expect(await store.takeWay('e2'), 'in');
    expect(await store.takeWay('e1'), 'in');
  });

  test('a new day at the door, and one way in per day without a way back', () {
    ManifestEntry entry(String state, {DateTime? lastIn}) => ManifestEntry(
      id: 't1',
      digest: 'd',
      status: 'active',
      state: state,
      lastInAt: lastIn,
    );
    OfflineManifest list({Reentry reentry = Reentry.scan, DateTime? border}) =>
        OfflineManifest(
          eventId: 'e1',
          eventTitle: 't',
          generatedAt: DateTime.utc(2027, 1, 16, 18),
          validUntil: DateTime.utc(2027, 1, 18),
          entries: const <ManifestEntry>[],
          exits: true,
          reentry: reentry,
          dayBorder: border,
        );
    final evening = DateTime.utc(2027, 1, 16, 19);

    // Past the border everybody is out and comes in without having gone out.
    final next = standingOf(
      entry('inside', lastIn: evening),
      list(border: DateTime.utc(2027, 1, 17, 5)),
      now: DateTime.utc(2027, 1, 17, 12),
    );
    expect(next.state, Inside.out);
    expect(next.mayReturn, isTrue);
  });
}
