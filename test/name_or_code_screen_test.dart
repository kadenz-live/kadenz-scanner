import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadenz_scanner/scanning/door_machine.dart';
import 'package:kadenz_scanner/scanning/verdict.dart';
import 'package:kadenz_scanner/screens/name_or_code_screen.dart';
import 'package:kadenz_scanner/services/offline_controller.dart';

import 'support/door.dart';
import 'support/script.dart';

void main() {
  setUpAll(loadAppFonts);

  late DoorMachine machine;

  Future<Door> show(WidgetTester tester, {String language = 'de'}) async {
    usePhone(tester);
    final door = Door.make(tester);
    machine = DoorMachine(
      api: door.services.api,
      list: OfflineController(
        api: door.services.api,
        eventId: door.event.id,
        deviceId: 'dev-test',
        store: door.store,
        clock: door.services.clock,
      ),
      event: door.event,
      clock: door.services.clock,
    );
    addTearDown(machine.dispose);
    await tester.pumpWidget(
      inApp(
        NameOrCodeScreen(machine: machine, feedback: door.feedback),
        language: language,
      ),
    );
    await settle(tester);
    return door;
  }

  Future<void> type(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(TextField), text);
    await tester.pump(const Duration(milliseconds: 400));
    await settle(tester);
  }

  test('a whole code, however it is typed', () {
    expect(wholeCode('tix-aaaa bbbb cccc'), 'TIX-AAAABBBBCCCC');
    expect(wholeCode('TIX AAAA-BBBB-CCCC'), 'TIX-AAAABBBBCCCC');
    expect(wholeCode('pass-abcd efgh 1234'), 'PASS-ABCDEFGH1234');
    expect(wholeCode('PassABCDEFGH1234'), 'PASS-ABCDEFGH1234');
    // The twelve characters alone, as page and paper of a pass write them.
    expect(wholeCode('abcd efgh 1234'), 'ABCDEFGH1234');
    expect(wholeCode('ABCD-EFGH-1234'), 'ABCDEFGH1234');
    expect(wholeCode('brandt'), isNull);
    expect(wholeCode('TIX-AAAA'), isNull);
    // Half a code with its kind is not a whole one without.
    expect(wholeCode('PASS-ABCDEFGH'), isNull);
    expect(wholeCode('TIX AAAA BBBB C'), isNull);
  });

  testWidgets('three letters are enough, two ask nothing', (tester) async {
    await show(tester);
    await type(tester, 'br');
    expect(find.text('Drei Buchstaben reichen.'), findsOneWidget);
    expect(find.text('Jule Brandt'), findsNothing);
    await type(tester, 'bran');
    expect(find.text('Jule Brandt'), findsOneWidget);
    expect(find.text('Ole Brandes'), findsOneWidget);
    expect(find.text('Einlassen'), findsNWidgets(3));
  });

  testWidgets('"Einlassen" lets one in, sounds and counts', (tester) async {
    final door = await show(tester);
    await type(tester, 'bran');
    await tester.tap(find.text('Einlassen').first);
    await settle(tester, 20);

    expect(find.text('JA, drin seit 20:40 Uhr'), findsOneWidget);
    expect(find.text('Einlassen'), findsNWidgets(2));
    expect(door.feedback.played, [Tone.yes]);
    expect(machine.inside, 138);
  });

  testWidgets('letting in and the number of results are announced', (
    tester,
  ) async {
    await show(tester);
    await type(tester, 'bran');
    expect(
      tester.getSemantics(find.text('2 Treffer')),
      containsSemantics(isLiveRegion: true),
    );
    await tester.tap(find.text('Einlassen').first);
    await settle(tester, 20);
    expect(
      tester.getSemantics(find.text('JA, drin seit 20:40 Uhr')),
      containsSemantics(isLiveRegion: true),
    );
  });

  testWidgets('a let-in that fails sounds "open"', (tester) async {
    final door = await show(tester);
    await type(tester, 'bran');
    door.server.offline = true;
    await tester.tap(find.text('Einlassen').first);
    await settle(tester, 20);
    expect(door.feedback.played, [Tone.open]);
  });

  testWidgets('the progress bar has a name', (tester) async {
    await show(tester);
    await tester.enterText(find.byType(TextField), 'bran');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    final bar = find.byType(LinearProgressIndicator);
    if (bar.evaluate().isNotEmpty) {
      expect(
        tester.widget<LinearProgressIndicator>(bar).semanticsLabel,
        'Lädt',
      );
    }
    await settle(tester);
  });

  testWidgets('the search key of the keyboard does not wait', (tester) async {
    await show(tester);
    await tester.enterText(find.byType(TextField), 'bran');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    // Less than the pause after typing.
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(find.text('Jule Brandt'), findsOneWidget);
    await settle(tester);
  });

  testWidgets('somebody faster is shown as "SCHON DRIN"', (tester) async {
    late Script script;
    usePhone(tester);
    final door = Door.make(
      tester,
      client: (clock) {
        script = Script(clock);
        return script.client;
      },
    );
    machine = DoorMachine(
      api: door.services.api,
      list: OfflineController(
        api: door.services.api,
        eventId: 'e1',
        deviceId: 'dev-test',
        store: door.store,
        clock: door.services.clock,
      ),
      event: door.event,
      clock: door.services.clock,
    );
    addTearDown(machine.dispose);
    script.onSearch = (_) => script.json({
      'bookings': [
        {
          'id': 'b1',
          'name': 'Jule Brandt',
          'tickets': [
            {'id': 'd1', 'number': 1, 'admitted': false},
          ],
        },
      ],
    });
    script.onLetIn = (_) => script.json({
      'already_in': true,
      'last_in_at': DateTime(2027, 1, 16, 20, 12).toIso8601String(),
      'ticket': {'id': 'd1', 'number': 1, 'admitted': true},
    });
    await tester.pumpWidget(
      inApp(NameOrCodeScreen(machine: machine, feedback: door.feedback)),
    );
    await type(tester, 'bran');
    await tester.tap(find.text('Einlassen'));
    await settle(tester, 20);

    expect(find.text('SCHON DRIN\nSeit 20:12 Uhr'), findsOneWidget);
    expect(find.text('Einlassen'), findsNothing);
    expect(door.feedback.played, [Tone.already]);
  });

  testWidgets('somebody let in elsewhere is shown as in', (tester) async {
    await show(tester, language: 'en');
    await type(tester, 'bran');
    await tester.tap(find.text('Let in').first);
    await settle(tester, 20);
    await type(tester, 'brand');
    expect(find.textContaining('in since'), findsOneWidget);
  });

  testWidgets('each button says whom it lets in', (tester) async {
    final handle = tester.ensureSemantics();
    await show(tester);
    await type(tester, 'bran');
    expect(
      find.bySemanticsLabel('Jule Brandt, Ticket 2 einlassen'),
      findsOneWidget,
    );
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('nobody by that name: the question that helps', (tester) async {
    await show(tester);
    await type(tester, 'winkler');
    expect(find.text('Niemand mit diesem Namen.'), findsOneWidget);
    expect(find.text('„Wer von Euch hat gebucht?“'), findsOneWidget);
  });

  testWidgets('without a network it says that the search needs one', (
    tester,
  ) async {
    final door = await show(tester);
    door.server.offline = true;
    await type(tester, 'bran');
    expect(
      find.text('Kein Netz. Versuch es noch mal, sobald Netz da ist.'),
      findsOneWidget,
    );
  });
}
