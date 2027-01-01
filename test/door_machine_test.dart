// The scanning state machine, without any widget. `testWidgets` is used only
// for its controllable clock.
import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadenz_scanner/models/queued_scan.dart';
import 'package:kadenz_scanner/models/scanner_event.dart';
import 'package:kadenz_scanner/scanning/door_machine.dart';
import 'package:kadenz_scanner/scanning/verdict.dart';
import 'package:kadenz_scanner/services/api_service.dart';
import 'package:kadenz_scanner/services/auth_service.dart';
import 'package:kadenz_scanner/services/offline_controller.dart';
import 'package:kadenz_scanner/services/offline_store.dart';

import 'support/script.dart';

class Rig {
  Rig(this.tester, {OfflineStore? store, this.names = false})
    : store = store ?? OfflineStore(InMemoryKeyValueStore()) {
    FlutterSecureStorage.setMockInitialValues({
      'auth_token': 't',
      'device_id': 'dev-1',
    });
    final origin = DateTime(2027, 1, 16, 20, 40);
    final began = tester.binding.clock.now();
    DateTime clock() =>
        origin.add(tester.binding.clock.now().difference(began));
    now = clock;
    server = Script(clock);
    api = ApiService(AuthService(), client: server.client)..clock = clock;
  }

  final WidgetTester tester;

  /// Whether the account may read the names at the door.
  final bool names;
  final OfflineStore store;
  late final DateTime Function() now;
  late final Script server;
  late final ApiService api;
  late final OfflineController list;
  late final DoorMachine machine;

  Future<void> flush() async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 1));
    }
  }

  Future<void> open() async {
    var n = 0;
    list = OfflineController(
      api: api,
      eventId: 'e1',
      deviceId: 'dev-1',
      store: store,
      clock: now,
      newScanId: () => 'scan-${++n}',
    );
    machine = DoorMachine(
      api: api,
      list: list,
      event: ScannerEvent(
        id: 'e1',
        title: 'Pflasterkrawall',
        startsAt: DateTime(2027, 1, 16, 20),
        ticketsTotal: 240,
        ticketsUsed: 137,
        names: names,
      ),
      clock: now,
    );
    unawaited(machine.open());
    await flush();
  }

  Future<void> see(String code) async {
    machine.see(code);
    await flush();
  }

  /// The camera keeps reporting [code] for [seconds].
  Future<void> hold(String code, int seconds) async {
    for (var i = 0; i < seconds * 2; i++) {
      machine.see(code);
      await tester.pump(const Duration(milliseconds: 500));
      await flush();
    }
  }

  Outcome? get outcome => switch (machine.state) {
    Answered(:final outcome) => outcome,
    _ => null,
  };
  Verdict? get verdict => outcome?.verdict;

  Future<void> close() async {
    machine.dispose();
    list.dispose();
    // Lets request timeouts that are still running fire.
    await tester.pump(const Duration(seconds: 20));
  }
}

void main() {
  group('one showing, one check', () {
    testWidgets('a code that stays in view counts once', (tester) async {
      final rig = Rig(tester);
      await rig.open();
      rig.server.onCheck = (_) => rig.server.admit();

      await rig.hold('good', 20);

      expect(rig.server.count('tickets/validate'), 1);
      expect(rig.machine.history.length, 1);
      expect(rig.machine.inside, 138);
      await rig.close();
    });

    testWidgets('the same code after leaving the view is checked again', (
      tester,
    ) async {
      final rig = Rig(tester);
      await rig.open();
      rig.server.onCheck = (_) => rig.server.admit();
      await rig.see('good');
      await tester.pump(const Duration(seconds: 4));
      await rig.see('good');

      expect(rig.server.count('tickets/validate'), 2);
      await rig.close();
    });

    testWidgets('two codes in view at once are each checked once', (
      tester,
    ) async {
      final rig = Rig(tester);
      await rig.open();
      rig.server.onCheck = (_) => rig.server.refuse('unknown', code: 404);
      for (var i = 0; i < 6; i++) {
        await rig.see('a');
        await rig.see('b');
      }

      expect(rig.server.count('tickets/validate'), 2);
      await rig.close();
    });

    testWidgets('a code seen while another is checked is picked up after', (
      tester,
    ) async {
      final rig = Rig(tester);
      await rig.open();
      final first = Completer<void>();
      rig.server.onCheck = (body) async {
        if (body['payload'] == 'a') await first.future;
        return rig.server.admit({'id': 't-${body['payload']}'});
      };
      await rig.see('a');
      await rig.see('b');
      expect(rig.server.count('tickets/validate'), 1);
      expect(rig.machine.state, isA<Checking>());

      first.complete();
      await rig.flush();
      await rig.see('b');
      expect(rig.server.count('tickets/validate'), 2);
      await rig.close();
    });

    testWidgets('yes goes away after two seconds, a no after eight', (
      tester,
    ) async {
      final rig = Rig(tester);
      await rig.open();
      rig.server.onCheck = (_) => rig.server.admit();
      await rig.see('good');
      await tester.pump(const Duration(milliseconds: 1900));
      expect(rig.verdict, Verdict.yes);
      await tester.pump(const Duration(milliseconds: 200));
      expect(rig.machine.state, isA<Watching>());

      rig.server.onCheck = (_) => rig.server.refuse('revoked');
      await rig.see('other');
      await tester.pump(const Duration(milliseconds: 7900));
      expect(rig.verdict, Verdict.notValid);
      await tester.pump(const Duration(milliseconds: 200));
      expect(rig.machine.state, isA<Watching>());
      await rig.close();
    });
  });

  group('what the server says', () {
    const table = {
      'already_used': (Verdict.alreadyIn, Reason.none),
      'not_for_this_event': (Verdict.otherEvent, Reason.none),
      'door_closed': (Verdict.otherDay, Reason.none),
      'revoked': (Verdict.notValid, Reason.withdrawn),
      'version_mismatch': (Verdict.notValid, Reason.outdatedCode),
      'event_cancelled': (Verdict.notValid, Reason.cancelled),
      'event_not_scannable': (Verdict.notValid, Reason.held),
      'event_cutoff_reached': (Verdict.notValid, Reason.over),
      'unknown': (Verdict.noTicket, Reason.none),
      'invalid_signature': (Verdict.noTicket, Reason.none),
    };
    for (final MapEntry(key: status, value: (verdict, reason))
        in table.entries) {
      testWidgets(status, (tester) async {
        final rig = Rig(tester);
        await rig.open();
        rig.server.onCheck = (_) => rig.server.refuse(status);
        await rig.see('good');

        expect(rig.verdict, verdict);
        expect(rig.outcome!.reason, reason);
        expect(rig.machine.inside, 137);
        await rig.close();
      });
    }

    testWidgets('a status this build does not know is a neutral no with the '
        'server\'s words', (tester) async {
      final rig = Rig(tester);
      await rig.open();
      for (final (code, answer) in [
        ('a', () => rig.server.refuse('checked_out', code: 422)),
        ('b', () => rig.server.refuse('checked_out', code: 409)),
        // Even a claimed success does not let anyone in.
        (
          'c',
          () => rig.server.json({
            'ok': true,
            'status': 'back_in',
            'message': 'says checked_out',
          }),
        ),
      ]) {
        rig.server.onCheck = (_) => answer();
        await rig.see(code);
        expect(rig.verdict, Verdict.notChecked, reason: code);
      }
      expect(rig.machine.inside, 137);
      await rig.close();
    });

    testWidgets('`ok` without the status `ok`, and the reverse, never admit', (
      tester,
    ) async {
      final rig = Rig(tester);
      await rig.open();
      rig.server.onCheck = (_) =>
          rig.server.json({'ok': false, 'status': 'ok'});
      await rig.see('a');
      expect(rig.verdict, Verdict.notChecked);
      rig.server.onCheck = (_) =>
          rig.server.json({'ok': true, 'status': 'revoked'});
      await rig.see('b');
      expect(rig.verdict, Verdict.notValid);
      await rig.close();
    });

    testWidgets('the name, number and guest line come with a yes', (
      tester,
    ) async {
      final rig = Rig(tester);
      await rig.open();
      rig.server.onCheck = (_) => rig.server.admit({'guest_of': 'Die Vorband'});
      await rig.see('good');

      expect(rig.outcome!.holderName, 'Jule Brandt');
      expect(rig.outcome!.number, 2);
      expect(rig.outcome!.guestOf, 'Die Vorband');
      await rig.close();
    });

    testWidgets('a vanished event is no verdict on the guest', (tester) async {
      final rig = Rig(tester);
      await rig.open();
      rig.server.onCheck = (_) =>
          rig.server.json({'error': <String, Object>{}}, 404);
      await rig.see('b');
      expect(rig.verdict, Verdict.notChecked);
      expect(rig.outcome!.reason, Reason.eventGone);
      await rig.close();
    });

    testWidgets('an ended session stops the door until signed in again', (
      tester,
    ) async {
      final rig = Rig(tester);
      await rig.open();
      rig.server.onCheck = (_) =>
          rig.server.json({'error': <String, Object>{}}, 401);
      await rig.see('a');
      expect(rig.machine.sessionEnded, isTrue);
      expect(rig.verdict, isNull);

      await rig.see('b');
      expect(rig.server.count('tickets/validate'), 1);

      rig.server.onCheck = (_) => rig.server.admit();
      unawaited(rig.machine.resumeSession());
      await rig.flush();
      await rig.see('good');
      expect(rig.verdict, Verdict.yes);
      await rig.close();
    });
  });

  group('a check without an answer', () {
    testWidgets('a repeat that finds its own admission is a yes, once', (
      tester,
    ) async {
      final rig = Rig(tester);
      await rig.open();
      final sent = <Object?>[];
      var asked = 0;
      // The server had let the ticket in: asked again under the same scan id it
      // gives that answer once more.
      rig.server.onCheck = (body) {
        sent.add(body['scan_id']);
        if (++asked == 1) return never(body);
        return asked == 2
            ? rig.server.admit()
            : rig.server.refuse('already_used', ticket: {'id': 't-good'});
      };

      await rig.see('good');
      await rig.hold('good', 4);
      expect(rig.verdict, Verdict.notChecked);
      expect((rig.machine.state as Answered).retrying, isTrue);

      await rig.hold('good', 2);
      expect(rig.verdict, Verdict.yes);
      expect(rig.machine.inside, 138);

      expect(sent[1], sent[0]);

      // The next showing of the same code is somebody else.
      await tester.pump(const Duration(seconds: 4));
      await rig.see('good');
      expect(rig.verdict, Verdict.alreadyIn);
      expect(sent[2], isNot(sent[0]));
      await rig.close();
    });

    testWidgets('an admission from before the attempt stays "already in"', (
      tester,
    ) async {
      final rig = Rig(tester);
      await rig.open();
      final earlier = rig.now().toUtc().subtract(const Duration(minutes: 3));
      var asked = 0;
      rig.server.onCheck = (body) => ++asked == 1
          ? never(body)
          : rig.server.refuse(
              'already_used',
              ticket: {
                'id': 't-good',
                'checked_in_at': earlier.toIso8601String(),
              },
            );
      await rig.see('good');
      await rig.hold('good', 6);

      expect(rig.verdict, Verdict.alreadyIn);
      await rig.close();
    });

    testWidgets('after two attempts the list takes over', (tester) async {
      final rig = Rig(tester);
      await rig.open();
      rig.server.onCheck = never;
      await rig.see('good');
      await rig.hold('good', 10);

      expect(rig.machine.offline, isTrue);
      expect(rig.server.count('tickets/validate'), 2);
      expect(rig.machine.history.entries.first.verdict, Verdict.yes);
      final queued = await rig.store.loadQueue('e1');
      // Under the id the server was asked with: it knows if it let them in.
      expect(queued.single.scanId, rig.server.bodies.last['scan_id']);
      await rig.close();
    });

    testWidgets('nobody is let in who has walked away', (tester) async {
      final rig = Rig(tester);
      await rig.open();
      rig.server.onCheck = never;
      await rig.see('good');
      // The code is gone from view; the check times out and nothing repeats.
      await tester.pump(const Duration(seconds: 8));

      expect(rig.server.count('tickets/validate'), 1);
      expect(rig.verdict, Verdict.notChecked);
      expect((rig.machine.state as Answered).retrying, isFalse);
      expect(await rig.store.loadQueue('e1'), isEmpty);
      await rig.close();
    });

    testWidgets('one answer, not one per attempt, in the history', (
      tester,
    ) async {
      final rig = Rig(tester);
      rig.server.onManifest = (_) => rig.server.json({}, 500);
      await rig.open();
      rig.server.onCheck = (_) => rig.server.json({}, 503);
      await rig.see('good');
      await rig.hold('good', 8);

      expect(rig.server.count('tickets/validate'), greaterThan(1));
      expect(rig.machine.history.length, 1);
      expect(rig.outcome!.reason, Reason.serverSilent);
      await rig.close();
    });
  });

  group('without a network', () {
    testWidgets('the list loads by itself and takes over by itself', (
      tester,
    ) async {
      final rig = Rig(tester);
      await rig.open();
      expect(rig.server.count('/manifest'), 1);

      rig.server.network = false;
      await rig.see('good');

      expect(rig.machine.offline, isTrue);
      expect(rig.verdict, Verdict.yes);
      expect(rig.outcome!.listAt, isNotNull);
      expect(rig.outcome!.holderName, isNull);
      await rig.close();
    });

    testWidgets('missing in the list is "not in the list", not "no ticket"', (
      tester,
    ) async {
      final rig = Rig(tester);
      await rig.open();
      rig.server.network = false;
      for (final (code, verdict, reason) in [
        ('booked-late', Verdict.notInList, Reason.none),
        ('dead', Verdict.notValid, Reason.listInvalid),
        ('gone-in', Verdict.alreadyIn, Reason.none),
        ('odd', Verdict.notChecked, Reason.unknownAnswer),
      ]) {
        await rig.see(code);
        expect(rig.verdict, verdict, reason: code);
        expect(rig.outcome!.reason, reason, reason: code);
      }
      await rig.close();
    });

    testWidgets('a second showing says since when', (tester) async {
      final rig = Rig(tester);
      await rig.open();
      rig.server.onCheck = (_) => rig.server.admit();
      final admitted = rig.now();
      await rig.see('good');
      await tester.pump(const Duration(seconds: 4));

      rig.server.network = false;
      await rig.see('good');

      expect(rig.verdict, Verdict.alreadyIn);
      expect(rig.outcome!.since!.difference(admitted).inSeconds, 0);
      await rig.close();
    });

    testWidgets('without a list there is no verdict, and it asks again', (
      tester,
    ) async {
      final rig = Rig(tester);
      rig.server.network = false;
      await rig.open();
      await rig.see('good');
      expect(rig.verdict, Verdict.notChecked);
      expect(rig.outcome!.reason, Reason.noList);

      rig.server.network = true;
      rig.server.onCheck = (_) => rig.server.admit();
      await rig.hold('good', 2);
      expect(rig.verdict, Verdict.yes);
      await rig.close();
    });

    testWidgets('a list past its end admits nobody', (tester) async {
      final rig = Rig(tester);
      rig.server.listValidFor = const Duration(minutes: 1);
      await rig.open();
      rig.server.network = false;
      await tester.pump(const Duration(minutes: 2));
      await rig.see('good');

      expect(rig.verdict, Verdict.notChecked);
      expect(rig.outcome!.reason, Reason.listTooOld);
      await rig.close();
    });

    testWidgets('the list is renewed while the door is open', (tester) async {
      final rig = Rig(tester);
      await rig.open();
      for (var i = 0; i < 11; i++) {
        await tester.pump(const Duration(seconds: 30));
        await rig.flush();
      }
      expect(rig.server.count('/manifest'), 2);
      await rig.close();
    });

    testWidgets('a typed code needs the network', (tester) async {
      final rig = Rig(tester);
      await rig.open();
      rig.server.network = false;
      unawaited(rig.machine.typed('TIX-AAAABBBBCCCC'));
      await rig.flush();

      expect(rig.outcome!.reason, Reason.codeNeedsNetwork);
      await rig.close();
    });
  });

  group('waiting entries', () {
    testWidgets('come back by themselves and go out with their scan ids', (
      tester,
    ) async {
      final rig = Rig(tester);
      await rig.open();
      rig.server.network = false;
      await rig.see('good');
      expect(rig.machine.waiting, 1);
      expect(rig.machine.inside, 138);

      rig.server.network = true;
      rig.server.onReconcile = (body) {
        rig.server.used = 138;
        return rig.server.accept(body);
      };
      await tester.pump(const Duration(seconds: 11));
      await rig.flush();

      expect(rig.machine.offline, isFalse);
      expect(rig.machine.waiting, 0);
      expect(rig.machine.inside, 138);
      final sent = rig
          .server
          .bodies[rig.server.calls.indexWhere((c) => c.endsWith('/reconcile'))];
      expect((sent['scans'] as List).single, containsPair('scan_id', 'scan-1'));
      expect(rig.machine.sending, 1);
      await tester.pump(const Duration(seconds: 5));
      expect(rig.machine.sending, isNull);
      await rig.close();
    });

    testWidgets('go out before the server is asked again', (tester) async {
      final store = OfflineStore(InMemoryKeyValueStore());
      await store.enqueue('e1', _waiting('t-early'));
      final rig = Rig(tester, store: store);
      // Sending is refused while the door opens.
      rig.server.onReconcile = (_) =>
          rig.server.json({'error': <String, Object>{}}, 400);
      await rig.open();
      rig.server.calls.clear();
      rig.server.onReconcile = null;
      rig.server.onCheck = (_) => rig.server.admit();
      await rig.see('good');

      expect(rig.server.calls, [
        'POST scanner/events/e1/reconcile',
        'POST scanner/tickets/validate',
      ]);
      await rig.close();
    });

    testWidgets('that are slow to send do not hold up the door', (
      tester,
    ) async {
      final store = OfflineStore(InMemoryKeyValueStore());
      await store.enqueue('e1', _waiting('t-early'));
      final rig = Rig(tester, store: store);
      rig.server.onReconcile = (_) =>
          rig.server.json({'error': <String, Object>{}}, 400);
      await rig.open();
      rig.server.onReconcile = never;
      await rig.see('good');
      await tester.pump(const Duration(seconds: 5));
      await rig.flush();

      expect(rig.machine.offline, isTrue);
      expect(rig.verdict, Verdict.yes);
      expect(rig.server.count('tickets/validate'), 0);
      await rig.close();
    });

    testWidgets('that the server refuses to take still count on this phone', (
      tester,
    ) async {
      final store = OfflineStore(InMemoryKeyValueStore());
      await store.enqueue('e1', _waiting('t-good'));
      final rig = Rig(tester, store: store);
      rig.server.onReconcile = (_) =>
          rig.server.json({'error': <String, Object>{}}, 400);
      await rig.open();
      rig.server.onCheck = (_) => rig.server.admit();
      await rig.see('good');

      expect(rig.verdict, Verdict.alreadyIn);
      expect(rig.machine.waiting, 1);
      await rig.close();
    });

    testWidgets('report the doubles the server names, under the id it was '
        'asked with', (tester) async {
      final rig = Rig(tester);
      await rig.open();
      final serverTime = rig.now().toUtc().add(const Duration(seconds: 1));
      rig.server.onCheck = never;
      await rig.see('good');
      await rig.hold('good', 10);
      final asked = rig.server.bodies
          .where((b) => b['payload'] == 'good')
          .last['scan_id'];
      Object? sent;
      rig.server.onReconcile = (body) {
        sent = ((body['scans'] as List).single as Map)['scan_id'];
        return rig.server.json({
          'accepted_count': 0,
          'conflicts': [
            {
              'ticket_id': 't-else',
              'reason': 'already_used',
              'already_checked_in_at': serverTime.toIso8601String(),
            },
          ],
          'duplicates': <Object>[],
        });
      };
      await tester.pump(const Duration(seconds: 11));
      await rig.flush();

      // By that id the server knows its own answer from a double.
      expect(sent, asked);
      expect(rig.machine.doubles!.conflicts.map((c) => c.ticketId), ['t-else']);
      rig.machine.dismissDoubles();
      expect(rig.machine.doubles, isNull);
      await rig.close();
    });
  });

  group('letting in by name', () {
    testWidgets('counts, and the list refuses the ticket afterwards', (
      tester,
    ) async {
      final rig = Rig(tester);
      rig.server.listed['free'] = ('d1', 'active');
      await rig.open();
      rig.server.onLetIn = (_) => rig.server.json({
        'ticket': {'id': 'd1', 'number': 1, 'admitted': true},
      });
      LetIn? result;
      unawaited(rig.machine.letIn('d1').then((r) => result = r));
      await rig.flush();

      expect(result, LetIn.admitted);
      expect(rig.machine.inside, 138);
      expect(rig.machine.history.entries.single.verdict, Verdict.yes);
      rig.server.network = false;
      await rig.see('free');
      expect(rig.verdict, Verdict.alreadyIn);
      await rig.close();
    });

    testWidgets('says why it did not work', (tester) async {
      final rig = Rig(tester);
      await rig.open();
      for (final (answer, expected) in [
        (
          () => rig.server.json({
            'error': {'code': 'door_closed'},
          }, 422),
          LetIn.otherDay,
        ),
        (
          () => rig.server.json({
            'error': {'code': 'x'},
          }, 404),
          LetIn.gone,
        ),
        (() => rig.server.json({}, 503), LetIn.noAnswer),
        (
          () => rig.server.json({
            'ticket': {'admitted': false},
          }),
          LetIn.failed,
        ),
      ]) {
        rig.server.onLetIn = (_) => answer();
        LetIn? result;
        unawaited(rig.machine.letIn('d1').then((r) => result = r));
        await rig.flush();
        expect(result, expected);
      }
      expect(rig.machine.inside, 137);
      await rig.close();
    });
  });

  testWidgets('nothing is read while another screen covers the camera', (
    tester,
  ) async {
    final rig = Rig(tester);
    await rig.open();
    rig.server.onCheck = (_) => rig.server.admit();
    rig.machine.pause();
    await rig.see('good');
    expect(rig.server.count('tickets/validate'), 0);

    rig.machine.resume();
    await rig.see('good');
    expect(rig.verdict, Verdict.yes);
    await rig.close();
  });

  _securityRules();
}

Map<String, Object?> _usedAt(DateTime t) => {
  'id': 't-good',
  'checked_in_at': t.toUtc().toIso8601String(),
};

void _securityRules() {
  group('"already used" is yes only for an attempt that got no answer', () {
    testWidgets('a 429 is an answer and is not remembered', (tester) async {
      final rig = Rig(tester);
      await rig.open();
      final other = rig.now().add(const Duration(milliseconds: 400));
      var asked = 0;
      rig.server.onCheck = (_) => ++asked == 1
          ? rig.server.json(<String, Object>{}, 429)
          : rig.server.refuse('already_used', ticket: _usedAt(other));
      await rig.hold('good', 3);

      expect(rig.machine.history.entries.first.verdict, Verdict.alreadyIn);
      await rig.close();
    });

    testWidgets('an old attempt does not widen the time of a new one', (
      tester,
    ) async {
      final rig = Rig(tester);
      await rig.open();
      rig.server.onCheck = never;
      await rig.see('good');
      await tester.pump(const Duration(seconds: 5));
      await rig.flush();
      final other = rig.now().add(const Duration(minutes: 5));
      await tester.pump(const Duration(minutes: 30));
      await rig.flush();
      var asked = 0;
      rig.server.onCheck = (body) => ++asked == 1
          ? never(body)
          : rig.server.refuse('already_used', ticket: _usedAt(other));
      await rig.hold('good', 7);

      expect(asked, greaterThan(1));
      expect(rig.machine.history.entries.first.verdict, Verdict.alreadyIn);
      await rig.close();
    });

    testWidgets('a ticket this phone let in is never a second yes', (
      tester,
    ) async {
      final rig = Rig(tester);
      await rig.open();
      final first = rig.now();
      rig.server.onCheck = (_) => rig.server.admit();
      await rig.see('good');
      expect(rig.verdict, Verdict.yes);
      await tester.pump(const Duration(milliseconds: 3200));
      await rig.see('good');
      expect(rig.verdict, Verdict.alreadyIn);
      expect(rig.outcome!.since, isNotNull);
      await tester.pump(const Duration(milliseconds: 3200));

      var asked = 0;
      rig.server.onCheck = (body) => ++asked == 1
          ? never(body)
          : rig.server.refuse('already_used', ticket: _usedAt(first));
      await rig.hold('good', 7);

      expect(rig.machine.history.entries.first.verdict, Verdict.alreadyIn);
      expect(rig.machine.inside, 138);
      await rig.close();
    });

    testWidgets('an admission refused at sending stays blocked here', (
      tester,
    ) async {
      final rig = Rig(tester);
      await rig.open();
      rig.server.network = false;
      await rig.see('good');
      expect(rig.verdict, Verdict.yes);
      rig.server.network = true;
      rig.server.onReconcile = (_) => rig.server.json({
        'accepted_count': 0,
        'conflicts': [
          {'ticket_id': 't-good', 'reason': 'invalid_timestamp'},
        ],
        'duplicates': <Object>[],
      });
      await tester.pump(const Duration(seconds: 11));
      await rig.flush();
      expect(rig.machine.waiting, 0);
      rig.machine.dismissDoubles();

      rig.server.onCheck = (_) => rig.server.admit();
      await rig.see('good');
      expect(rig.verdict, Verdict.alreadyIn);
      await rig.close();
    });
  });

  group('the right to the door is taken away', () {
    testWidgets('by a check: the list goes and nothing more is read', (
      tester,
    ) async {
      final rig = Rig(tester);
      await rig.open();
      rig.server.onCheck = (_) => rig.server.json(<String, Object>{}, 403);
      await rig.see('good');

      expect(rig.machine.accessLost, isTrue);
      expect(rig.list.isReady, isFalse);
      expect(await rig.store.loadRawManifest('e1'), isNull);
      await rig.see('other');
      expect(rig.server.count('tickets/validate'), 1);
      await rig.close();
    });

    testWidgets('while without a network: noticed when it is back', (
      tester,
    ) async {
      final rig = Rig(tester);
      await rig.open();
      rig.server.network = false;
      await rig.see('nobody');
      rig.server.network = true;
      rig.server.onEvents = (_) => rig.server.json(<String, Object>{}, 403);
      await tester.pump(const Duration(seconds: 25));
      await rig.flush();
      await rig.see('good');

      expect(rig.machine.accessLost, isTrue);
      expect(rig.verdict, isNull);
      expect(await rig.store.loadRawManifest('e1'), isNull);
      await rig.close();
    });
  });

  group('the clock', () {
    testWidgets('set back before the list was made: the list admits nobody', (
      tester,
    ) async {
      final rig = Rig(tester);
      await rig.open();
      final list = OfflineController(
        api: rig.api,
        eventId: 'e1',
        deviceId: 'd',
        store: rig.store,
        clock: () => rig.now().subtract(const Duration(days: 3)),
      );
      await list.restore();

      expect((await list.validateOffline('good')).ok, isFalse);
      list.dispose();
      await rig.close();
    });

    testWidgets('set back after the list ran out: it stays run out', (
      tester,
    ) async {
      final rig = Rig(tester);
      rig.server.listValidFor = const Duration(hours: 1);
      await rig.open();
      var back = Duration.zero;
      final list = OfflineController(
        api: rig.api,
        eventId: 'e1',
        deviceId: 'd',
        store: rig.store,
        clock: () => rig.now().subtract(back),
      );
      await list.restore();
      await tester.pump(const Duration(hours: 2));
      await list.noteTime();
      back = const Duration(minutes: 90);

      expect((await list.validateOffline('good')).status, 'manifest_stale');
      list.dispose();
      await rig.close();
    });

    testWidgets('a scan carries the time of the server', (tester) async {
      final rig = Rig(tester);
      await rig.open();
      // The phone runs ten minutes ahead.
      final store = OfflineStore(InMemoryKeyValueStore());
      DateTime fast() => rig.now().add(const Duration(minutes: 10));
      rig.api.clock = fast;
      final list = OfflineController(
        api: rig.api,
        eventId: 'e1',
        deviceId: 'd',
        store: store,
        clock: fast,
      );
      await list.prepareOffline();
      await list.validateOffline('good');

      // The phone's own reading, and beside it what the server adds.
      final scan = (await store.loadQueue('e1')).single;
      final at = scan.scannedAt.add(scan.clockOffset);
      expect(at.difference(rig.now()).inMinutes.abs(), lessThan(2));
      expect(scan.toWire()['clock_offset'], closeTo(-600, 60));
      expect((await store.serverOffset())!.inMinutes, closeTo(-10, 1));
      list.dispose();
      await rig.close();
    });
  });

  testWidgets('a waiting scan goes out only under its own account', (
    tester,
  ) async {
    final rig = Rig(tester);
    String user(String id) => '{"id":"$id","email":"a@b.de","role":"einlass"}';
    const storage = FlutterSecureStorage();
    await storage.write(key: 'auth_user', value: user('u1'));
    await rig.open();
    rig.server.network = false;
    await rig.see('good');
    rig.server.network = true;

    await storage.write(key: 'auth_user', value: user('u2'));
    await rig.list.reconcile();
    expect(rig.server.count('reconcile'), 0);
    expect(await rig.store.loadQueue('e1'), hasLength(1));

    await storage.write(key: 'auth_user', value: user('u1'));
    await rig.list.reconcile();
    expect(rig.server.count('reconcile'), 1);
    expect(await rig.store.loadQueue('e1'), isEmpty);
    await rig.close();
  });

  group('letting in by name, somebody was faster', () {
    Map<String, Object?> faster(DateTime at) => {
      'already_in': true,
      'last_in_at': at.toUtc().toIso8601String(),
      'ticket': {'id': 'd1', 'number': 1, 'admitted': true},
    };

    testWidgets('is said, and is not counted as let in here', (tester) async {
      final rig = Rig(tester);
      await rig.open();
      final earlier = rig.now().subtract(const Duration(minutes: 7));
      rig.server.onLetIn = (_) => rig.server.json(faster(earlier));
      LetIn? result;
      unawaited(rig.machine.letIn('d1').then((r) => result = r));
      await rig.flush();

      expect(result, LetIn.someoneFaster);
      expect(rig.machine.inside, 137);
      expect(rig.machine.history.entries.single.verdict, Verdict.alreadyIn);
      final at = (await rig.list.admissionTimes())['d1']!;
      expect(at.difference(earlier).inSeconds.abs(), 0);
      await rig.close();
    });

    testWidgets('a repeat after a lost answer carries the same scan id', (
      tester,
    ) async {
      final rig = Rig(tester);
      await rig.open();
      final sent = <Object?>[];
      rig.server.onLetIn = (body) {
        sent.add(body['scan_id']);
        return rig.server.json(<String, Object>{}, 503);
      };
      unawaited(rig.machine.letIn('d1'));
      await rig.flush();
      // The server gives its first answer again.
      rig.server.onLetIn = (body) {
        sent.add(body['scan_id']);
        return rig.server.json({
          'already_in': false,
          'ticket': {'id': 'd1', 'number': 1, 'admitted': true},
        });
      };
      LetIn? result;
      unawaited(rig.machine.letIn('d1').then((r) => result = r));
      await rig.flush();

      expect(sent[1], sent[0]);
      expect(result, LetIn.admitted);
      await rig.close();
    });
  });
}

QueuedScan _waiting(String ticketId) => QueuedScan(
  ticketId: ticketId,
  scannedAt: DateTime.utc(2027, 1, 16, 19),
  deviceId: 'dev-1',
  scanId: 'earlier',
);
