// The search says who is not in yet, inside or outside, and by name they go out
// and back in.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:kadenz_scanner/models/door_search.dart';
import 'package:kadenz_scanner/models/door_way.dart';
import 'package:kadenz_scanner/scanning/door_machine.dart';
import 'package:kadenz_scanner/scanning/verdict.dart';
import 'package:kadenz_scanner/screens/name_or_code_screen.dart';

import 'door_machine_test.dart' show Rig;
import 'support/door.dart';

Map<String, Object?> ticket(String id, int number, [String? where]) => {
  'id': id,
  'number': number,
  'admitted': where == 'inside' || where == 'out',
  'where': ?where,
};

Map<String, Object?> booking(
  String name,
  List<Map<String, Object?>> tickets, {
  String? guestOf,
}) => {
  'id': 'b-$name',
  'name': name,
  'guest_of': ?guestOf,
  'tickets': tickets,
};

final List<Map<String, Object?>> everywhere = [
  booking('Jule Brandt', [
    ticket('d1', 1, 'before'),
    ticket('d2', 2, 'inside'),
    ticket('d3', 3, 'out'),
  ]),
];

/// The search over a door whose list says there is a way out, unless not
/// [exits].
Future<Rig> show(
  WidgetTester tester, {
  List<Map<String, Object?>>? bookings,
  bool exits = true,
  double textScale = 1,
}) async {
  usePhone(tester);
  final rig = Rig(tester);
  if (exits) rig.server.listExtra = {'exits': true, 'reentry': 'scan'};
  rig.server.onSearch = (_) => rig.server.json({
    'bookings': bookings ?? everywhere,
    'guests': <Object>[],
    'more': false,
  });
  await rig.open();
  // Pushed, so that the screen can close onto something.
  await tester.pumpWidget(
    inApp(
      Builder(
        builder: (context) => TextButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute<String>(
              builder: (_) => NameOrCodeScreen(
                machine: rig.machine,
                feedback: RecordingFeedback(),
              ),
            ),
          ),
          child: const Text('open'),
        ),
      ),
      textScale: textScale,
    ),
  );
  await tester.tap(find.text('open'));
  await settle(tester);
  await search(tester);
  return rig;
}

Future<void> search(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField), 'bran');
  await tester.pump(const Duration(milliseconds: 400));
  await settle(tester);
}

Finder button(String key) => find.byKey(ValueKey(key));

Future<void> tap(WidgetTester tester, String key) async {
  await tester.ensureVisible(button(key));
  await tester.tap(button(key));
  await settle(tester, 20);
}

/// The answer of the server to a scan by name.
http.Response yes(Rig rig, String status, String direction) => rig.server.json({
  'ticket': {'id': 'd', 'number': 1, 'admitted': true},
  'ok': true,
  'status': status,
  'direction': direction,
});

/// A refusal names its reason as an error does, and repeats no way.
http.Response no(Rig rig, String code) => rig.server.json({
  'error': {
    'type': 'unprocessable',
    'code': code,
    'messages': [code],
  },
}, 422);

void main() {
  setUpAll(loadAppFonts);

  test('a word this build does not know is no place', () {
    DoorTicket read(Object? where) =>
        DoorTicket.fromJson({'id': 'd', 'where': where});
    expect(read('before').standing, Inside.before);
    expect(read('inside').standing, Inside.inside);
    expect(read('out').standing, Inside.out);
    expect(read('backstage').standing, isNull);
    expect(read(null).standing, isNull);
  });

  testWidgets('each ticket says where its holder is, with the button for it', (
    tester,
  ) async {
    final rig = await show(tester);

    expect(find.text('noch nicht drin'), findsOneWidget);
    expect(find.text('drin'), findsOneWidget);
    expect(find.text('draußen'), findsOneWidget);
    expect(button('let_in_d1'), findsOneWidget);
    expect(button('let_out_d2'), findsOneWidget);
    expect(button('let_in_d2'), findsNothing);
    expect(button('let_in_d3'), findsOneWidget);
    expect(
      find.bySemanticsLabel('Jule Brandt, Ticket 2 rauslassen'),
      findsOneWidget,
    );
    await rig.close();
  });

  testWidgets('without a way out, "drin" is all there is to say', (
    tester,
  ) async {
    final rig = await show(tester, exits: false);
    expect(find.text('drin'), findsOneWidget);
    expect(button('let_out_d2'), findsNothing);
    expect(button('let_in_d2'), findsNothing);
    await rig.close();
  });

  testWidgets('a server that does not say where: as before', (tester) async {
    final rig = await show(
      tester,
      bookings: [
        booking('Jule Brandt', [
          ticket('d1', 1),
          {'id': 'd2', 'number': 2, 'admitted': true},
        ]),
      ],
    );
    expect(button('let_in_d1'), findsOneWidget);
    expect(button('let_in_d2'), findsNothing);
    expect(find.text('schon eingelassen'), findsOneWidget);
    for (final word in ['noch nicht drin', 'drin', 'draußen']) {
      expect(find.text(word), findsNothing);
    }
    await rig.close();
  });

  testWidgets('where each button says its way, no note says the search only '
      'lets in', (tester) async {
    final rig = await show(tester);
    rig.machine.setWay(Direction.leave);
    await search(tester);
    await tester.enterText(find.byType(TextField), 'brand');
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
    expect(find.textContaining('Die Suche lässt nur ein'), findsNothing);
    await rig.close();
  });

  testWidgets('"Rauslassen" sends the way and is answered like a scan', (
    tester,
  ) async {
    final rig = await show(tester);
    rig.server.onLetIn = (_) => yes(rig, 'went_out', 'out');
    await tap(tester, 'let_out_d2');

    expect(rig.server.calls.last, 'PUT scanner/events/e1/door_codes/d2');
    final body = rig.server.bodies.last;
    expect(body['direction'], 'out');
    expect(body['scan_id'], isNotEmpty);
    expect(body['device_id'], 'dev-1');
    expect(body.containsKey('admitted'), isFalse);
    expect(rig.verdict, Verdict.wentOut);
    expect(rig.outcome!.holderName, 'Jule Brandt');
    expect(rig.outcome!.number, 2);
    expect(find.byType(NameOrCodeScreen), findsNothing);
    await rig.close();
  });

  testWidgets('"Einlassen" for somebody outside is a way back in', (
    tester,
  ) async {
    final rig = await show(tester);
    rig.server.onLetIn = (_) => yes(rig, 'returned', 'in');
    await tap(tester, 'let_in_d3');

    expect(rig.server.bodies.last['direction'], 'in');
    expect(rig.verdict, Verdict.yes);
    expect(rig.outcome!.reason, Reason.back);
    expect(rig.machine.inside, 137);
    await rig.close();
  });

  testWidgets('only just left: asked, then let in with the same scan id', (
    tester,
  ) async {
    final rig = await show(tester);
    rig.server.onLetIn = (body) => body['confirm'] == true
        ? yes(rig, 'returned', 'in')
        : no(rig, 'just_left');
    await tap(tester, 'let_in_d3');
    expect(rig.verdict, Verdict.justLeft);
    final first = rig.server.bodies.last['scan_id'];

    await rig.machine.act((rig.machine.state as Answered).serial);
    await rig.flush();
    expect(rig.server.bodies.last['confirm'], isTrue);
    expect(rig.server.bodies.last['scan_id'], first);
    expect(rig.verdict, Verdict.yes);
    await rig.close();
  });

  for (final (status, key, verdict) in const [
    ('already_out', 'let_out_d2', Verdict.alreadyOut),
    ('not_in_yet', 'let_out_d2', Verdict.notInYet),
    ('no_exit', 'let_out_d2', Verdict.noExit),
    ('no_reentry', 'let_in_d3', Verdict.noReentry),
    ('revoked', 'let_in_d3', Verdict.notValid),
  ]) {
    testWidgets('a refusal by name is shown: $status', (tester) async {
      final rig = await show(tester);
      rig.server.onLetIn = (_) => no(rig, status);
      await tap(tester, key);
      expect(rig.verdict, verdict);
      // As after a scan, a ticket that is not valid names nobody.
      expect(
        rig.outcome!.holderName,
        verdict == Verdict.notValid ? isNull : 'Jule Brandt',
      );
      await rig.close();
    });
  }

  testWidgets('already in by name offers the way out', (tester) async {
    final rig = await show(tester);
    rig.server.onLetIn = (body) => body['direction'] == 'out'
        ? yes(rig, 'went_out', 'out')
        : no(rig, 'already_used');
    await tap(tester, 'let_in_d3');
    expect(rig.verdict, Verdict.alreadyIn);
    expect(rig.outcome!.action, AnswerAction.goesOut);

    await rig.machine.act((rig.machine.state as Answered).serial);
    await rig.flush();
    expect(rig.server.bodies.last['direction'], 'out');
    expect(rig.verdict, Verdict.wentOut);
    await rig.close();
  });

  testWidgets('a guest is asked for by name before going out', (tester) async {
    final rig = await show(
      tester,
      bookings: [
        booking('Mara Stein', [ticket('g1', 1, 'inside')], guestOf: 'Zeche'),
      ],
    );
    rig.server.onLetIn = (_) => yes(rig, 'went_out', 'out');
    await tap(tester, 'let_out_g1');

    expect(find.text('Mara Stein rauslassen?'), findsOneWidget);
    expect(rig.server.count('door_codes/g1'), 0);
    await tester.tap(button('confirm_let_in'));
    await settle(tester, 20);
    expect(rig.verdict, Verdict.wentOut);
    expect(rig.outcome!.guestOf, 'Zeche');
    await rig.close();
  });

  testWidgets('an older server says no to a way by name: never a yes', (
    tester,
  ) async {
    final rig = await show(tester);
    for (final answer in [
      () => no(rig, 'arrived_invalid'),
      () => rig.server.json({
        'ticket': {'id': 'd3', 'number': 3, 'admitted': true},
      }),
    ]) {
      rig.server.onLetIn = (_) => answer();
      await tap(tester, 'let_in_d3');
      expect(find.byType(NameOrCodeScreen), findsOneWidget);
      expect(rig.verdict, isNull);
      expect(
        find.text('Das hat nicht geklappt. Versuch es noch mal.'),
        findsOneWidget,
      );
    }
    await rig.close();
  });

  testWidgets('without a network a name says so', (tester) async {
    final rig = await show(tester);
    rig.server.network = false;
    await tap(tester, 'let_out_d2');

    expect(find.byType(NameOrCodeScreen), findsOneWidget);
    expect(
      find.text('Kein Netz. Versuch es noch mal, sobald Netz da ist.'),
      findsOneWidget,
    );
    expect(await rig.store.loadQueue('e1'), isEmpty);
    await rig.close();
  });

  testWidgets('the network goes before "Doch rein": only a code works', (
    tester,
  ) async {
    final rig = await show(tester);
    rig.server.onLetIn = (_) => no(rig, 'just_left');
    await tap(tester, 'let_in_d3');
    rig.server.network = false;
    await rig.machine.act((rig.machine.state as Answered).serial);
    await rig.flush();

    expect(rig.verdict, Verdict.notChecked);
    expect(rig.outcome!.reason, Reason.nameNeedsNetwork);
    expect(await rig.store.loadQueue('e1'), isEmpty);
    await rig.close();
  });

  testWidgets('what waits is sent before the search asks', (tester) async {
    final rig = await show(tester);
    rig.server.network = false;
    await rig.see('good');
    expect(rig.list.queuedCount, 1);
    // The network is back before the app has noticed.
    rig.server.network = true;
    rig.server.calls.clear();
    await rig.machine.search('brandt');

    expect(rig.server.calls.first, 'POST scanner/events/e1/reconcile');
    expect(rig.server.calls.last, 'POST scanner/events/e1/door_codes/search');
    await rig.close();
  });

  testWidgets('at double text size no word is cut', (tester) async {
    final rig = await show(tester, textScale: 2);
    expectNoCutWords(tester);
    await rig.close();
  });
}
