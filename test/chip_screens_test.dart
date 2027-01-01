// Chips on the screens, with a made-up radio.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadenz_chip_reader/kadenz_chip_reader.dart';
import 'package:kadenz_scanner/dev/fake_chip_reader.dart';
import 'package:kadenz_scanner/dev/fake_server.dart';
import 'package:kadenz_scanner/models/reconcile_result.dart';
import 'package:kadenz_scanner/scanning/verdict.dart';
import 'package:kadenz_scanner/screens/conflict_list_screen.dart';
import 'package:kadenz_scanner/screens/result_view.dart';
import 'package:kadenz_scanner/screens/scanner_screen.dart';

import 'support/door.dart';

const String chip = FakeChipReader.chip;
const String otherChip = FakeChipReader.otherChip;

Color _ground(WidgetTester tester) => tester
    .widget<ColoredBox>(
      find
          .descendant(
            of: find.byType(ResultView),
            matching: find.byType(ColoredBox),
          )
          .first,
    )
    .color;

void main() {
  setUpAll(loadAppFonts);

  Future<Door> show(
    WidgetTester tester, {
    FakeChipReader? chips,
    bool exits = false,
    String language = 'de',
    double textScale = 1,
    Size? size,
    Future<void> Function(Door door)? before,
  }) async {
    usePhone(tester);
    if (size != null) tester.view.physicalSize = size;
    final door = Door.make(
      tester,
      exits: exits,
      chips: chips ?? FakeChipReader(),
    );
    await before?.call(door);
    await tester.pumpWidget(
      inApp(
        ScannerScreen(services: door.services, event: door.event),
        language: language,
        textScale: textScale,
      ),
    );
    await settle(tester);
    return door;
  }

  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  }

  Future<void> scan(WidgetTester tester, Door door) async {
    door.camera.emit('fake:ok');
    await settle(tester);
  }

  Future<void> hold(WidgetTester tester, Door door, String? uid) async {
    door.chips.hold(uid);
    await settle(tester, 12);
  }

  Future<void> tapOn(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await settle(tester, 14);
  }

  /// What another phone does.
  Future<void> elsewhere(
    Door door,
    String path,
    Map<String, Object?> body, {
    String method = 'POST',
  }) async {
    final uri = Uri.parse(
      'https://door.example/api/v1/scanner/events/${FakeServer.eventId}/$path',
    );
    final text = jsonEncode(body);
    await (method == 'PUT'
        ? door.server.client.put(uri, body: text)
        : door.server.client.post(uri, body: text));
  }

  /// Somebody else is in, with a chip.
  Future<void> takeChip(Door door) async {
    await elsewhere(door, 'door_codes/t-else', {}, method: 'PUT');
    await elsewhere(door, 'chips', {'door_code_id': 't-else', 'uid': chip});
  }

  group('after a yes', () {
    testWidgets('a chip is tied, and that can be undone', (tester) async {
      final door = await show(tester);
      await scan(tester, door);
      await tapOn(tester, 'Chip zuordnen');
      expect(find.text('Halt den Chip ans Handy.'), findsOneWidget);

      await hold(tester, door, chip);
      expect(find.text('Chip zugeordnet.'), findsOneWidget);
      expect(door.feedback.played.last, Tone.yes);

      await tapOn(tester, 'Rückgängig');
      expect(
        find.text('Rückgängig gemacht. Das Ticket hat jetzt keinen Chip.'),
        findsOneWidget,
      );
      await tapOn(tester, 'Fertig');

      await tester.pump(const Duration(seconds: 4));
      await hold(tester, door, chip);
      expect(find.text('Der Chip gehört zu keinem Ticket.'), findsOneWidget);
      expect(
        find.text('Scann das Ticket. Oder such den Namen.'),
        findsOneWidget,
      );
      await leave(tester);
    });

    testWidgets('a tied chip goes out and comes back in', (tester) async {
      final door = await show(tester, exits: true);
      await scan(tester, door);
      await tapOn(tester, 'Chip zuordnen');
      await hold(tester, door, chip);
      await tapOn(tester, 'Fertig');
      await tester.pump(const Duration(seconds: 4));

      await hold(tester, door, chip);
      expect(find.text('SCHON'), findsOneWidget);
      // The code of the ticket is not told, and nothing stands in its place.
      expect(find.textContaining('TIX'), findsNothing);
      await tapOn(tester, 'Von drinnen, geht raus');
      expect(find.text('SCHON'), findsNothing);
      expect(door.feedback.played.last, Tone.yes);
      await leave(tester);
    });

    testWidgets('what does not fit is said, and the next one is tied', (
      tester,
    ) async {
      final door = await show(tester);
      await scan(tester, door);
      await tapOn(tester, 'Chip zuordnen');
      await hold(tester, door, null);
      final said = find.text('Dieser Chip passt nicht. Nimm einen anderen.');
      expect(said, findsOneWidget);
      expect(tester.getSemantics(said), containsSemantics(isLiveRegion: true));
      await hold(tester, door, chip);
      expect(find.text('Chip zugeordnet.'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('a taken chip is moved only after a yes', (tester) async {
      final door = await show(tester, before: takeChip);
      await scan(tester, door);
      await tapOn(tester, 'Chip zuordnen');
      await hold(tester, door, chip);
      const question =
          'Der Chip gehört zu einem anderen Ticket. '
          'Dort entfernen und hier zuordnen?';
      expect(find.text(question), findsOneWidget);

      // Another chip instead: the first one stays where it is.
      await tapOn(tester, 'Anderen Chip nehmen');
      expect(find.text(question), findsNothing);
      await hold(tester, door, chip);
      expect(find.text(question), findsOneWidget);

      await tapOn(tester, 'Hier zuordnen');
      expect(find.text('Chip zugeordnet.'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('without a network the sheet says what it needs', (
      tester,
    ) async {
      // The list says which tickets are free where the event has a way out.
      final door = await show(tester, exits: true);
      door.server.offline = true;
      await scan(tester, door);
      await tapOn(tester, 'Chip zuordnen');
      expect(
        find.text(
          'Ohne Netz kannst Du keinen Chip zuordnen. Scann einfach weiter.',
        ),
        findsOneWidget,
      );
      expect(find.text('Halt den Chip ans Handy.'), findsNothing);
      await leave(tester);
    });

    testWidgets('a wallet near the phone says nothing while scanning', (
      tester,
    ) async {
      final door = await show(tester);
      await hold(tester, door, null);
      expect(door.feedback.played, isEmpty);
      await leave(tester);
    });
  });

  group('code, then chip of one ticket', () {
    /// The ticket has [chip]; its first scan is still a yes.
    Future<void> withChip(Door door) async {
      await elsewhere(door, 'door_codes/t-ok', {}, method: 'PUT');
      await elsewhere(door, 'chips', {'door_code_id': 't-ok', 'uid': chip});
    }

    for (final (name, size, scale, language, line) in const [
      ('on a phone', Size(390, 844), 1.0, 'de', 'Dasselbe Ticket noch einmal'),
      (
        'on a small phone with text at 200 %',
        Size(320, 568),
        2.0,
        'de',
        'Dasselbe Ticket noch einmal',
      ),
      ('in English', Size(390, 844), 1.0, 'en', 'The same ticket again'),
      (
        'held sideways',
        Size(844, 390),
        1.0,
        'de',
        'Dasselbe Ticket noch einmal',
      ),
    ]) {
      testWidgets('is one quiet line $name', (tester) async {
        final door = await show(
          tester,
          size: size,
          textScale: scale,
          language: language,
          exits: true,
          before: withChip,
        );
        await scan(tester, door);
        final said = find.text(line);
        final word = find.text(language == 'de' ? 'JA' : 'YES');
        final remove = find.text(
          language == 'de' ? 'Chip entfernen' : 'Remove chip',
        );
        final tie = find.text(language == 'de' ? 'Chip zuordnen' : 'Link chip');
        expect(word, findsOneWidget);
        expect(said, findsNothing);
        final places = [tester.getRect(remove), tester.getRect(tie)];
        final wordSize = tester.getSize(word);
        final ground = _ground(tester);

        await hold(tester, door, chip);
        expect(said, findsOneWidget);
        expect(word, findsOneWidget);
        expect(tester.getSize(word), wordSize);
        expect(_ground(tester), ground);
        expect([tester.getRect(remove), tester.getRect(tie)], places);
        expect(door.feedback.played, [Tone.yes]);
        // There without scrolling, on one line.
        final box = tester.getRect(said);
        expect(box.top, greaterThanOrEqualTo(0));
        expect(box.bottom, lessThan(places.first.top));
        expectNoCutWords(tester);
        expect(find.bySemanticsLabel(RegExp('^$line[.] ')), findsOneWidget);
        expect(tester.takeException(), isNull);
        await leave(tester);
      });
    }

    testWidgets('on "already in" too, and not after a while', (tester) async {
      final door = await show(tester, exits: true, before: withChip);
      final said = find.text('Dasselbe Ticket noch einmal');
      await scan(tester, door);
      await tester.pump(const Duration(seconds: 9));
      await scan(tester, door);
      expect(find.text('SCHON'), findsOneWidget);
      await hold(tester, door, chip);
      expect(find.text('SCHON'), findsOneWidget);
      expect(said, findsOneWidget);
      expect(door.feedback.played, [Tone.yes, Tone.already]);

      await tester.pump(const Duration(seconds: 4));
      await hold(tester, door, chip);
      expect(find.text('SCHON'), findsOneWidget);
      expect(said, findsNothing);
      expect(door.feedback.played, [Tone.yes, Tone.already, Tone.already]);
      await leave(tester);
    });
  });

  group('removing', () {
    testWidgets('is on the answer, also on a phone without NFC', (
      tester,
    ) async {
      final door = await show(
        tester,
        chips: FakeChipReader(state: ChipRadio.none),
        before: (door) async {
          await elsewhere(door, 'door_codes/t-ok', {}, method: 'PUT');
          await elsewhere(door, 'chips', {'door_code_id': 't-ok', 'uid': chip});
        },
      );
      await scan(tester, door);
      expect(find.text('Chip zuordnen'), findsNothing);
      await tapOn(tester, 'Chip entfernen');
      expect(find.text('Chip von Jule Brandt entfernen?'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('chip_end_sure')));
      await settle(tester, 14);
      expect(find.text('Chip entfernt.'), findsOneWidget);
      expect(
        find.text(
          'Handys ohne Netz nehmen ihn noch an, bis sie wieder Netz haben.',
        ),
        findsOneWidget,
      );
      await tapOn(tester, 'Fertig');

      await tester.pump(const Duration(seconds: 4));
      await scan(tester, door);
      expect(find.text('Chip entfernen'), findsNothing);
      await leave(tester);
    });

    testWidgets('a failure says so and can be tried again', (tester) async {
      final door = await show(tester);
      await scan(tester, door);
      await tapOn(tester, 'Chip zuordnen');
      await hold(tester, door, chip);
      await tapOn(tester, 'Fertig');
      await tester.pump(const Duration(seconds: 4));
      await hold(tester, door, chip);
      await tapOn(tester, 'Chip entfernen');
      door.server.offline = true;
      final sure = find.byKey(const ValueKey('chip_end_sure'));
      await tester.tap(sure);
      await settle(tester, 14);
      expect(find.text('Chip entfernt.'), findsNothing);
      door.server.offline = false;
      await tester.tap(sure);
      await settle(tester, 14);
      expect(find.text('Chip entfernt.'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('is beside the ticket in the search', (tester) async {
      final door = await show(tester);
      await tester.tap(find.text('Name oder Code'));
      await settle(tester, 14);
      await tester.enterText(find.byType(TextField), 'bran');
      await tester.pump(const Duration(milliseconds: 400));
      await settle(tester);
      await tester.tap(find.text('Einlassen').first);
      await settle(tester, 20);

      await tapOn(tester, 'Chip zuordnen');
      await hold(tester, door, chip);
      expect(find.text('Chip zugeordnet.'), findsOneWidget);
      await tapOn(tester, 'Fertig');

      await tester.enterText(find.byType(TextField), 'brand');
      await tester.pump(const Duration(milliseconds: 400));
      await settle(tester);
      final end = find.text('Chip entfernen');
      await tester.ensureVisible(end);
      await tester.tap(end);
      await settle(tester, 14);
      await tester.tap(find.byKey(const ValueKey('chip_end_sure')));
      await settle(tester, 14);
      await tapOn(tester, 'Fertig');
      expect(end, findsNothing);
      await leave(tester);
    });
  });

  group('the phone', () {
    for (final (state, line) in const [
      (ChipRadio.none, 'Dieses Handy kann keine Chips lesen.'),
      (
        ChipRadio.off,
        'NFC ist aus. Schalt es in den Einstellungen des Handys ein, um '
            'Chips zu lesen.',
      ),
      (ChipRadio.ready, 'Dieses Handy liest Chips.'),
    ]) {
      testWidgets('with NFC $state says it in "Mehr" only', (tester) async {
        final door = await show(tester, chips: FakeChipReader(state: state));
        final ready = state == ChipRadio.ready;
        expect(door.chips.reading, ready);
        expect(find.textContaining('Chip'), findsNothing);
        await scan(tester, door);
        expect(
          find.text('Chip zuordnen'),
          ready ? findsOneWidget : findsNothing,
        );
        await tester.pump(const Duration(seconds: 9));
        await tester.tap(find.text('Mehr'));
        await settle(tester, 14);
        await tester.scrollUntilVisible(
          find.text(line),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text(line), findsOneWidget);
        await leave(tester);
        expect(door.chips.reading, isFalse);
      });
    }

    testWidgets('NFC switched on meanwhile works on coming back', (
      tester,
    ) async {
      final door = await show(
        tester,
        chips: FakeChipReader(state: ChipRadio.off),
      );
      door.chips.state = ChipRadio.ready;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      expect(door.chips.reading, isTrue);
      await leave(tester);
    });

    testWidgets('an iPhone is asked by a button, for scanning and tying', (
      tester,
    ) async {
      final door = await show(tester, chips: FakeChipReader(byButton: true));
      // Nobody uses chips yet.
      expect(find.byKey(const ValueKey('chip_scan')), findsNothing);
      await scan(tester, door);
      await tapOn(tester, 'Chip zuordnen');
      expect(door.chips.asked, 1);
      expect(door.chips.hint, 'Halt den Chip ans Handy.');
      // Closed without a chip: once more.
      await tapOn(tester, 'Chip lesen');
      expect(door.chips.asked, 2);
      await hold(tester, door, chip);
      await tapOn(tester, 'Fertig');
      await tester.pump(const Duration(seconds: 4));

      final button = find.byKey(const ValueKey('chip_scan'));
      expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
      await tester.tap(button);
      await settle(tester);
      expect(door.chips.asked, 3);
      await hold(tester, door, chip);
      expect(find.text('SCHON'), findsOneWidget);
      await leave(tester);
    });
  });

  group('for everybody', () {
    testWidgets('the English buttons', (tester) async {
      final door = await show(tester, language: 'en');
      await scan(tester, door);
      await tapOn(tester, 'Link chip');
      await hold(tester, door, chip);
      await tester.pump(const Duration(seconds: 4));
      await tapOn(tester, 'Done');
      await hold(tester, door, chip);
      expect(find.text('Remove chip'), findsOneWidget);
      await leave(tester);
    });

    for (final (name, size, scale) in const [
      ('on a phone', Size(390, 844), 1.0),
      ('with text at 200 %', Size(390, 844), 2.0),
      ('held sideways', Size(844, 390), 1.0),
      ('on a small phone', Size(320, 568), 1.0),
    ]) {
      testWidgets('buttons are large enough $name', (tester) async {
        final door = await show(
          tester,
          size: size,
          textScale: scale,
          exits: true,
        );
        void expectButton(String label) {
          final button = find.ancestor(
            of: find.text(label),
            matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
          );
          expect(button, findsOneWidget, reason: label);
          expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
          expect(
            tester.getSemantics(button),
            containsSemantics(isButton: true, hasTapAction: true),
          );
        }

        await scan(tester, door);
        expectButton('Chip zuordnen');
        expectNoCutWords(tester);
        await tapOn(tester, 'Chip zuordnen');
        expectNoCutWords(tester);
        await hold(tester, door, chip);
        expectNoCutWords(tester);
        await tester.ensureVisible(find.text('Fertig'));
        await tapOn(tester, 'Fertig');

        await tester.pump(const Duration(seconds: 4));
        await hold(tester, door, chip);
        expectButton('Von drinnen, geht raus');
        expectButton('Chip entfernen');
        expectNoCutWords(tester);
        expect(tester.takeException(), isNull);
        await leave(tester);
      });
    }

    testWidgets('a late scan with an ended chip is no forgery', (tester) async {
      usePhone(tester);
      for (final (language, label) in const [
        ('de', 'Chip galt nicht mehr'),
        ('en', 'Chip was no longer valid'),
      ]) {
        await tester.pumpWidget(
          inApp(
            ConflictListScreen(
              key: ValueKey(language),
              result: const ReconcileResult(
                acceptedCount: 1,
                conflicts: [
                  ReconcileConflict(
                    ticketId: '11112222-3333-4444-5555-666677778888',
                    reason: 'chip_ended',
                  ),
                ],
              ),
            ),
            language: language,
          ),
        );
        await settle(tester);
        expect(find.textContaining(label), findsOneWidget);
        // No code came back: nothing of the ticket's id is shown for it.
        expect(find.textContaining('888'), findsNothing);
      }
    });
  });
}
