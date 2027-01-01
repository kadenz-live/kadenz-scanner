// Chips that stand for a ticket, without any widget: what is asked, what is
// kept, and what counts once.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:kadenz_scanner/models/offline_manifest.dart';
import 'package:kadenz_scanner/models/queued_scan.dart';
import 'package:kadenz_scanner/scanning/door_machine.dart';
import 'package:kadenz_scanner/scanning/verdict.dart';
import 'package:kadenz_scanner/services/offline_store.dart';

import 'door_machine_test.dart' show Rig;

// Invented. The digests were made with openssl, not with the code under test.
const String uid = '04A1A2A3A4A5A6';
const String otherUid = '04B1B2B3B4B5B6';
final String chipKey = base64.encode([for (var i = 0; i < 32; i++) i]);
const String scanDigest =
    '4c297faa099e1d273cd26645af8ca79c218a1aa2ef303de6d196f46b095a2bce';
const String listDigest =
    'edb2da477f6b3644a071ffd0c782c74d9fe5bf795ae763507a36a0e7bf7af8a2';

void main() {
  Future<Rig> start(
    WidgetTester tester, {
    bool listKnowsChip = true,
    bool listHasKey = true,
    OfflineStore? store,
    bool names = false,
  }) async {
    final rig = Rig(tester, store: store, names: names);
    rig.server.listExtra = {if (listHasKey) 'chip_key': chipKey};
    rig.server.entryExtra = {
      if (listKnowsChip) 'good': {'chip': listDigest},
    };
    await rig.open();
    rig.machine.readsChips = true;
    return rig;
  }

  Future<void> tap(Rig rig, [String number = uid]) async {
    rig.machine.seeChip(number);
    await rig.flush();
  }

  Map<String, Object?> freeTicket({
    String name = 'Jule Brandt',
    String? chip,
  }) => {
    'source': 'free_place',
    'holder_name': name,
    if (chip != null) 'chip': {'id': chip},
  };

  http.Response unknownChip(Rig rig) => rig.server.json({
    'ok': false,
    'status': 'unknown',
    'reason': 'chip_unknown',
    'ticket': null,
    'message': 'unknown',
  }, 404);

  http.Response refusal(Rig rig, String type, {String? chip}) =>
      rig.server.json({
        'error': {
          'type': type,
          'code': type,
          'messages': [type],
          if (chip != null) 'chip': {'id': chip},
        },
      }, 422);

  Map<String, dynamic> lastBody(Rig rig, String path) =>
      rig.server.bodies[rig.server.calls.lastIndexWhere(
        (call) => call.endsWith(path),
      )];

  group('digests', () {
    final list = OfflineManifest.fromJson({
      'event_id': 'e1',
      'generated_at': '2027-01-16T18:00:00Z',
      'valid_until': '2027-01-18T18:00:00Z',
      'chip_key': chipKey,
      'tickets': <Object>[],
    });

    test('number, then HMAC, then SHA-256 of its hex', () {
      expect(list.chipDigestOf(uid), scanDigest);
      expect(OfflineManifest.digestOf(scanDigest), listDigest);
    });
  });

  group('with a network', () {
    testWidgets('a chip is asked about like a code, without one', (
      tester,
    ) async {
      final rig = await start(tester);
      // The answer to a chip has no `code`.
      rig.server.onCheck = (_) => rig.server.admit(freeTicket(chip: 'c1'));
      await tap(rig);

      final body = lastBody(rig, 'tickets/validate');
      expect(body['chip'], uid);
      expect(body['event_id'], 'e1');
      expect(body['direction'], 'in');
      expect(body['place'], 'door');
      expect(body['scan_id'], isNotEmpty);
      expect(body.keys, isNot(contains('payload')));
      expect(body.keys, isNot(contains('code')));
      expect(rig.verdict, Verdict.yes);
      expect(rig.outcome!.holderName, 'Jule Brandt');
      expect(rig.machine.inside, 138);
      await rig.close();
    });

    testWidgets('an unknown chip is no ticket, and no forgery', (tester) async {
      final rig = await start(tester);
      rig.server.onCheck = (_) => unknownChip(rig);
      await tap(rig);
      expect(rig.verdict, Verdict.noTicket);
      expect(rig.outcome!.reason, Reason.chipUnknown);
      await rig.close();
    });

    testWidgets('only who reads names is sent to the search', (tester) async {
      for (final names in [true, false]) {
        final rig = await start(tester, names: names);
        rig.server.onCheck = (_) => unknownChip(rig);
        await tap(rig);
        expect(rig.outcome!.orByName, names);
        await rig.close();
      }
    });

    testWidgets('a scanned text is never taken for a search by name', (
      tester,
    ) async {
      final rig = await start(tester);
      await rig.see('door:t-good');
      expect(rig.server.count('tickets/validate'), 1);
      expect(rig.server.calls.where((c) => c.contains('door_codes')), isEmpty);
      await rig.close();
    });

    testWidgets('a chip left on the phone counts once', (tester) async {
      final rig = await start(tester);
      rig.server.onCheck = (_) => rig.server.admit(freeTicket());
      for (var i = 0; i < 4; i++) {
        await tap(rig);
        await tester.pump(const Duration(seconds: 1));
      }
      expect(rig.server.count('tickets/validate'), 1);
      expect(rig.machine.history.length, 1);
      await rig.close();
    });

    testWidgets('code and chip of one ticket are one showing', (tester) async {
      final rig = await start(tester);
      rig.server.onCheck = (body) => body['chip'] == null
          ? rig.server.admit(freeTicket(chip: 'c1'))
          : rig.server.refuse(
              'already_used',
              ticket: {
                'id': 't-good',
                ...freeTicket(chip: 'c1'),
              },
            );
      await rig.see('good');
      final first = rig.machine.state as Answered;
      expect(first.again, isFalse);
      await tap(rig);
      expect(rig.verdict, Verdict.yes);
      expect(rig.machine.inside, 138);
      expect(rig.machine.history.length, 1);

      // The same answer with the same buttons, and it says so.
      final second = rig.machine.state as Answered;
      expect(second.again, isTrue);
      expect(second.silent, isTrue);
      expect(second.serial, isNot(first.serial));
      expect(second.outcome, same(first.outcome));
      expect(second.asked, same(first.asked));
      expect(second.chipId, 'c1');
      rig.machine.tapAnswer();
      expect((rig.machine.state as Answered).again, isTrue);

      // Later it is somebody else with the same ticket.
      await tester.pump(const Duration(seconds: 4));
      await tap(rig);
      expect(rig.verdict, Verdict.alreadyIn);
      expect((rig.machine.state as Answered).again, isFalse);
      await rig.close();
    });

    testWidgets('another ticket right after is not the same again', (
      tester,
    ) async {
      final rig = await start(tester);
      rig.server.onCheck = (body) => body['chip'] == null
          ? rig.server.admit(freeTicket())
          : rig.server.refuse(
              'already_used',
              ticket: {'id': 't-two', ...freeTicket()},
            );
      await rig.see('good');
      await tap(rig);
      expect(rig.verdict, Verdict.alreadyIn);
      expect((rig.machine.state as Answered).again, isFalse);
      await rig.close();
    });

    testWidgets('a chip held there during a check is read after it', (
      tester,
    ) async {
      final rig = await start(tester);
      rig.server.onCheck = (body) async {
        if (body['chip'] == null) {
          await Future<void>.delayed(const Duration(milliseconds: 500));
        }
        return rig.server.admit({
          ...freeTicket(),
          'id': body['chip'] == null ? 't-good' : 't-two',
        });
      };
      rig.machine.see('good');
      await tester.pump(const Duration(milliseconds: 100));
      rig.machine.seeChip(uid);
      await tester.pump(const Duration(milliseconds: 600));
      await rig.flush();
      expect(rig.server.count('tickets/validate'), 1);
      await tester.pump(const Duration(seconds: 1));
      await rig.flush();
      expect(rig.server.count('tickets/validate'), 2);
      expect(rig.machine.inside, 139);
      await rig.close();
    });
  });

  group('without a network', () {
    testWidgets('the list knows the chip, and the scan shows its digest', (
      tester,
    ) async {
      final rig = await start(tester);
      rig.server.network = false;
      await tap(rig);
      expect(rig.verdict, Verdict.yes);

      final waiting = (await rig.store.loadQueue('e1')).single;
      expect(waiting.ticketId, 't-good');
      expect(waiting.token, isNull);
      expect(waiting.code, isNull);
      expect(waiting.chipDigest, scanDigest);
      expect(jsonEncode(waiting.toJson()), isNot(contains(scanDigest)));

      rig.server.network = true;
      await rig.list.reconcile();
      await rig.flush();
      final body = lastBody(rig, '/reconcile');
      final sent = (body['scans'] as List).single as Map<String, dynamic>;
      expect(sent['chip_digest'], scanDigest);
      expect(jsonEncode(body), isNot(contains(uid)));
      expect(jsonEncode(body), isNot(contains(listDigest)));
      await rig.close();
    });

    testWidgets('a chip the list does not know is not in the list', (
      tester,
    ) async {
      final rig = await start(tester);
      rig.server.network = false;
      await tap(rig, otherUid);
      expect(rig.verdict, Verdict.notInList);
      expect(rig.outcome!.reason, Reason.chipUnknown);
      expect(rig.list.queuedCount, 0);
      await rig.close();
    });

    testWidgets('no key in the list: the same, and the code still counts', (
      tester,
    ) async {
      final rig = await start(tester, listHasKey: false);
      expect(rig.machine.hasChips, isFalse);
      rig.server.network = false;
      await tap(rig);
      expect(rig.verdict, Verdict.notInList);
      await rig.see('good');
      expect(rig.verdict, Verdict.yes);
      await rig.close();
    });

    testWidgets('the digest in the list is no chip by itself', (tester) async {
      final rig = await start(tester);
      // An older list, with the digest not hashed once more.
      rig.server.entryExtra = {
        'good': {'chip': scanDigest},
      };
      await rig.list.prepareOffline();
      rig.server.network = false;
      await tap(rig);
      expect(rig.verdict, Verdict.notInList);
      await rig.close();
    });

    testWidgets('chip and code of one ticket let in once', (tester) async {
      final rig = await start(tester);
      rig.server.network = false;
      await tap(rig);
      expect((rig.machine.state as Answered).again, isFalse);
      await rig.see('good');
      expect(rig.verdict, Verdict.yes);
      expect((rig.machine.state as Answered).again, isTrue);
      expect((rig.machine.state as Answered).silent, isTrue);
      expect(rig.machine.history.length, 1);
      expect(rig.machine.inside, 138);
      expect(rig.list.queuedCount, 1);
      await tester.pump(const Duration(seconds: 4));
      await rig.see('good');
      expect(rig.verdict, Verdict.alreadyIn);
      expect(rig.list.queuedCount, 1);
      await rig.close();
    });
  });

  group('tying', () {
    Future<Answered> letIn(Rig rig, {String? chip}) async {
      rig.server.onCheck = (_) => rig.server.admit(freeTicket(chip: chip));
      await rig.see('good');
      return rig.machine.state as Answered;
    }

    http.Response tied(Rig rig) => rig.server.json({
      'chip': {'id': 'c9', 'door_code_id': 't-good'},
    }, 201);

    testWidgets('what the code held goes along', (tester) async {
      final rig = await start(tester);
      final answer = await letIn(rig);
      expect(rig.machine.tiesFrom(answer), 't-good');
      rig.server.onTieChip = (_) => tied(rig);
      final result = await rig.machine.tieChip(
        't-good',
        uid,
        shown: answer.asked,
      );
      expect(result, (result: ChipResult.done, chipId: 'c9'));
      expect(lastBody(rig, '/chips'), {
        'door_code_id': 't-good',
        'uid': uid,
        'payload': 'good',
      });
      await rig.close();
    });

    testWidgets('a typed code goes along as a code', (tester) async {
      final rig = await start(tester);
      rig.server.onTieChip = (_) => tied(rig);
      await rig.machine.tieChip(
        't-good',
        uid,
        shown: ScanRequest('TIX-AAAABBBBCCCC', typed: true),
      );
      expect(lastBody(rig, '/chips'), {
        'door_code_id': 't-good',
        'uid': uid,
        'code': 'TIX-AAAABBBBCCCC',
      });
      await rig.close();
    });

    testWidgets('by name and by chip there is nothing to send along', (
      tester,
    ) async {
      final rig = await start(tester);
      rig.server.onTieChip = (_) => tied(rig);
      for (final shown in [null, ScanRequest(otherUid, chip: true)]) {
        await rig.machine.tieChip('t-good', uid, shown: shown);
        expect(lastBody(rig, '/chips'), {'door_code_id': 't-good', 'uid': uid});
      }
      await rig.close();
    });

    testWidgets('after a chip only who reads names may tie another', (
      tester,
    ) async {
      for (final (names, offered) in [(false, null), (true, 't-good')]) {
        final rig = await start(tester, names: names);
        rig.server.onCheck = (_) => rig.server.admit(freeTicket(chip: 'c1'));
        await tap(rig);
        final answer = rig.machine.state as Answered;
        expect(rig.machine.tiesFrom(answer), offered);
        // Ending it is open to everybody at the door.
        expect(answer.chipId, 'c1');
        await rig.close();
      }
    });

    testWidgets('a ticket that is in already may have one too', (tester) async {
      final rig = await start(tester);
      rig.server.onCheck = (_) => rig.server.refuse(
        'already_used',
        ticket: {'id': 't-good', ...freeTicket()},
      );
      await rig.see('good');
      final answer = rig.machine.state as Answered;
      expect(answer.outcome.verdict, Verdict.alreadyIn);
      expect(rig.machine.tiesFrom(answer), 't-good');
      await rig.close();
    });

    testWidgets(
      'one that is in with a chip keeps it, but for who reads names',
      (tester) async {
        for (final (names, offered) in [(false, null), (true, 't-good')]) {
          // The server says it has one.
          final rig = await start(tester, listKnowsChip: false, names: names);
          rig.server.onCheck = (_) => rig.server.refuse(
            'already_used',
            ticket: {
              'id': 't-good',
              ...freeTicket(chip: 'c1'),
            },
          );
          await rig.see('good');
          expect(rig.verdict, Verdict.alreadyIn);
          expect(rig.machine.tiesFrom(rig.machine.state as Answered), offered);
          await rig.close();
        }
      },
    );

    testWidgets('and so without a network, where the list says it', (
      tester,
    ) async {
      for (final (names, listed, offered) in [
        (false, true, null),
        (true, true, 't-good'),
        (false, false, 't-good'),
      ]) {
        final rig = await start(tester, names: names);
        rig.server.entryExtra = {
          'good': {'state': 'inside', if (listed) 'chip': listDigest},
        };
        await rig.list.prepareOffline();
        rig.server.network = false;
        await rig.see('good');
        expect(rig.verdict, Verdict.alreadyIn);
        expect(rig.machine.tiesFrom(rig.machine.state as Answered), offered);
        await rig.close();
      }
    });

    testWidgets('right after removing one, the ticket takes another', (
      tester,
    ) async {
      // The list in hand still has the old chip.
      final rig = await start(tester);
      rig.server.onEndChip = (_) => http.Response('', 204);
      expect(await rig.machine.endChip('c1'), ChipResult.done);
      rig.server.onCheck = (_) => rig.server.refuse(
        'already_used',
        ticket: {'id': 't-good', ...freeTicket()},
      );
      await rig.see('good');
      final answer = rig.machine.state as Answered;
      expect(rig.list.hasChip('t-good'), isTrue);
      expect(rig.machine.replacesChip(answer), isFalse);
      expect(rig.machine.tiesFrom(answer), 't-good');
      await rig.close();
    });

    testWidgets('a bought ticket carries no chip', (tester) async {
      final rig = await start(tester);
      rig.server.onCheck = (_) => rig.server.admit({'source': 'paid'});
      await rig.see('good');
      expect(rig.machine.tiesFrom(rig.machine.state as Answered), isNull);
      await rig.close();
    });

    for (final (type, result) in const [
      ('chip_not_fit', ChipResult.notFit),
      ('chip_taken', ChipResult.taken),
      ('chip_ticket_out', ChipResult.ticketOut),
      ('chip_not_in', ChipResult.notIn),
      ('chip_ticket_not_shown', ChipResult.notShown),
      ('something_new', ChipResult.failed),
    ]) {
      testWidgets('refused with $type', (tester) async {
        final rig = await start(tester);
        rig.server.onTieChip = (_) => refusal(rig, type);
        expect(await rig.machine.tieChip('t-good', uid), (
          result: result,
          chipId: null,
        ));
        await rig.close();
      });
    }

    testWidgets('a taken chip comes with its id', (tester) async {
      final rig = await start(tester);
      rig.server.onTieChip = (_) => refusal(rig, 'chip_taken', chip: 'c7');
      expect(await rig.machine.tieChip('t-good', uid), (
        result: ChipResult.taken,
        chipId: 'c7',
      ));
      await rig.close();
    });

    testWidgets('no network and no answer are told apart', (tester) async {
      final rig = await start(tester);
      rig.server.onTieChip = (_) => http.Response('', 503);
      expect(
        (await rig.machine.tieChip('t-good', uid)).result,
        ChipResult.noAnswer,
      );
      rig.server.network = false;
      expect(
        (await rig.machine.tieChip('t-good', uid)).result,
        ChipResult.noNetwork,
      );
      await rig.close();
    });

    testWidgets('the chip just tied is no guest while it lies there', (
      tester,
    ) async {
      final rig = await start(tester);
      await letIn(rig);
      rig.server.onTieChip = (_) => tied(rig);
      await rig.machine.tieChip('t-good', uid);
      await tap(rig);
      expect(rig.server.count('tickets/validate'), 1);
      await rig.close();
    });

    testWidgets('a chip that is gone has ended', (tester) async {
      final rig = await start(tester);
      for (final answer in [
        http.Response('', 204),
        rig.server.json({
          'error': {'type': 'chip_unknown', 'message': 'gone'},
        }, 404),
      ]) {
        rig.server.onEndChip = (_) => answer;
        expect(await rig.machine.endChip('c1'), ChipResult.done);
      }
      expect(rig.server.calls.last, 'DELETE scanner/events/e1/chips/c1');
      await rig.close();
    });

    testWidgets('every other answer leaves it in place', (tester) async {
      final rig = await start(tester);
      for (final answer in [
        http.Response('', 404),
        http.Response('<html></html>', 404),
        rig.server.json({'error': 'chip_unknown'}, 404),
        rig.server.json({
          'error': {'type': 'not_found', 'message': ''},
        }, 404),
        rig.server.json({
          'error': {'type': 'chip_unknown', 'message': ''},
        }, 422),
        http.Response('<html></html>', 200),
      ]) {
        rig.server.onEndChip = (_) => answer;
        expect(
          await rig.machine.endChip('c1'),
          ChipResult.failed,
          reason: '${answer.statusCode} ${answer.body}',
        );
      }
      await rig.close();
    });

    testWidgets('the list is renewed soon after', (tester) async {
      final rig = await start(tester);
      final before = rig.server.count('/manifest');
      await tester.pump(const Duration(seconds: 90));
      await rig.flush();
      expect(rig.server.count('/manifest'), before);
      rig.server.onTieChip = (_) => tied(rig);
      await rig.machine.tieChip('t-good', uid);
      for (var i = 0; i < 9; i++) {
        await tester.pump(const Duration(seconds: 10));
        await rig.flush();
      }
      expect(rig.server.count('/manifest'), before + 1);
      await rig.close();
    });

    testWidgets('a yes stays longer only where chips are in use', (
      tester,
    ) async {
      for (final (used, seconds) in [(true, 5), (false, 2)]) {
        final rig = await start(tester, listHasKey: used, listKnowsChip: used);
        await letIn(rig);
        await tester.pump(Duration(milliseconds: seconds * 1000 - 200));
        expect(rig.verdict, Verdict.yes);
        await tester.pump(const Duration(milliseconds: 400));
        expect(rig.verdict, isNull);
        await rig.close();
      }
    });

    testWidgets('an admission taken back takes the chip along', (tester) async {
      final rig = await start(tester);
      expect((await letIn(rig, chip: 'c1')).chipId, 'c1');
      await tester.pump(const Duration(seconds: 9));
      // Let in again after that, the ticket names no chip.
      expect((await letIn(rig)).chipId, isNull);
      await rig.close();
    });
  });

  group('forgetting', () {
    Future<(OfflineStore, InMemoryKeyValueStore)> filled(
      WidgetTester tester,
    ) async {
      final kv = InMemoryKeyValueStore();
      final store = OfflineStore(kv);
      final rig = await start(tester, store: store);
      await rig.close();
      return (store, kv);
    }

    Future<String> everything(InMemoryKeyValueStore kv) async =>
        [for (final key in await kv.keys()) await kv.read(key)].join('\n');

    testWidgets('signing out takes key and digests along', (tester) async {
      final (store, kv) = await filled(tester);
      expect(await everything(kv), contains(chipKey));
      await store.forgetSession();
      final left = await everything(kv);
      expect(left, isNot(contains(chipKey)));
      expect(left, isNot(contains(listDigest)));
    });

    testWidgets('and so does the end of the event', (tester) async {
      final (store, kv) = await filled(tester);
      await store.noteEventStarts({'e1': DateTime(2027, 1, 16, 20)});
      await store.purgeEnded(listed: const {}, isOver: (_) => true);
      final left = await everything(kv);
      expect(left, isNot(contains(chipKey)));
      expect(left, isNot(contains(listDigest)));
    });

    test('a scan that was sent leaves no digest', () async {
      final kv = InMemoryKeyValueStore();
      final store = OfflineStore(kv);
      await store.enqueue(
        'e1',
        QueuedScan(
          ticketId: 't-good',
          scannedAt: DateTime.utc(2027, 1, 16, 20),
          deviceId: 'dev-1',
          scanId: 's1',
          chipDigest: scanDigest,
        ),
      );
      expect(await everything(kv), contains(scanDigest));
      await store.removeFromQueue('e1', await store.loadQueue('e1'));
      expect(await everything(kv), isNot(contains(scanDigest)));
    });
  });
}
