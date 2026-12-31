// The screens of the two ways, the places, guests and passes by name.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadenz_scanner/scanning/door_machine.dart';
import 'package:kadenz_scanner/scanning/verdict.dart';
import 'package:kadenz_scanner/screens/name_or_code_screen.dart';
import 'package:kadenz_scanner/screens/scanner_screen.dart';
import 'package:kadenz_scanner/services/offline_controller.dart';

import 'support/door.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<Door> show(
    WidgetTester tester, {
    bool exits = false,
    bool passes = false,
    String language = 'de',
    double scale = 1,
    Size size = const Size(390, 844),
  }) async {
    usePhone(tester);
    tester.view.physicalSize = size;
    final door = Door.make(tester, exits: exits, passes: passes);
    await tester.pumpWidget(
      inApp(
        ScannerScreen(services: door.services, event: door.event),
        language: language,
        textScale: scale,
      ),
    );
    await settle(tester, 20);
    return door;
  }

  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  }

  Future<void> scan(WidgetTester tester, Door door, String name) async {
    door.camera.emit('fake:$name');
    await settle(tester);
  }

  /// The next showing of a code.
  Future<void> wait(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 20));
    await settle(tester);
  }

  group('two ways', () {
    testWidgets('no switch without a way out', (tester) async {
      await show(tester);
      expect(find.byKey(const ValueKey('way_out')), findsNothing);
      await leave(tester);
    });

    testWidgets('the way that is on stands large and is said', (tester) async {
      final handle = tester.ensureSemantics();
      await show(tester, exits: true);
      expect(find.text('REIN'), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Richtung: Rein')),
        isSemantics(isSelected: true, isButton: true),
      );

      await tester.tap(find.byKey(const ValueKey('way_out')));
      await settle(tester);
      expect(find.text('RAUS'), findsOneWidget);
      expect(
        tester.getSemantics(find.bySemanticsLabel('Richtung: Raus')),
        isSemantics(isSelected: true),
      );
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      handle.dispose();
      await leave(tester);
    });

    testWidgets('in, out, straight back and let in anyway', (tester) async {
      final door = await show(tester, exits: true);
      await scan(tester, door, 'ok');
      expect(find.text('JA'), findsOneWidget);
      await wait(tester);

      await scan(tester, door, 'ok');
      expect(find.text('SCHON'), findsOneWidget);
      await tester.tap(find.text('Kommt von drinnen, geht raus'));
      await settle(tester);
      expect(find.text('RAUS'), findsOneWidget);
      expect(find.text('„Bis gleich!“'), findsOneWidget);
      // Somebody is out: the header counts first entries and who is inside.
      await wait(tester);
      expect(find.text('von 240 eingelassen'), findsOneWidget);
      expect(
        find.text('137 gerade drin. Keine Zählung für den Brandschutz.'),
        findsOneWidget,
      );

      await scan(tester, door, 'ok');
      expect(find.text('ERST RAUS'), findsOneWidget);
      await tester.tap(find.text('Doch rein'));
      await settle(tester);
      expect(find.text('Wieder da'), findsOneWidget);
      await leave(tester);
    });

    for (final (language, size) in const [
      ('de', Size(320, 568)),
      ('en', Size(320, 568)),
      ('de', Size(844, 390)),
    ]) {
      testWidgets('fits $language ${size.width.round()} at twice the text', (
        tester,
      ) async {
        await show(
          tester,
          exits: true,
          language: language,
          scale: 2,
          size: size,
        );
        expect(tester.takeException(), isNull);
        expectNoCutWords(tester);
        await leave(tester);
      });
    }
  });

  group('places', () {
    Future<void> choose(WidgetTester tester, String place) async {
      await tester.ensureVisible(find.byKey(ValueKey('place_$place')));
      await tester.tap(find.byKey(ValueKey('place_$place')));
      await settle(tester);
    }

    testWidgets('asked once, stands in the header and can be changed', (
      tester,
    ) async {
      final door = await show(tester, exits: true, passes: true);
      expect(find.text('Vorn oder hinten?'), findsOneWidget);
      await scan(tester, door, 'pass_ok');
      expect(find.text('JA'), findsNothing);

      await choose(tester, 'backstage');
      expect(
        find.byKey(const ValueKey('place_now_backstage')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('way_out')), findsNothing);

      await wait(tester);
      await scan(tester, door, 'pass_ok');
      expect(find.text('JA'), findsOneWidget);
      expect(find.text('Kim Sander'), findsOneWidget);
      expect(find.text('Nächsten Pass hier ins Bild'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('place_backstage_good')),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('place_pit_not')), findsOneWidget);
      await wait(tester);

      await tester.tap(find.text('Wechseln'));
      await settle(tester);
      await choose(tester, 'door');
      expect(find.byKey(const ValueKey('way_out')), findsOneWidget);
      await leave(tester);
    });

    testWidgets('a pass is one sentence for a screen reader', (tester) async {
      final handle = tester.ensureSemantics();
      final door = await show(tester, passes: true);
      await choose(tester, 'backstage');
      await scan(tester, door, 'pass_ok');

      final node = tester.getSemantics(
        find.byKey(const ValueKey('announcement_1')),
      );
      expect(
        node.label,
        startsWith(
          'JA. Crew. Kim Sander. Pflasterkrawall. '
          'Gilt für Einlass und Backstage. Gilt nicht für Fotograben',
        ),
      );
      handle.dispose();
      await leave(tester);
    });

    testWidgets('the question fits at twice the text size', (tester) async {
      await show(
        tester,
        passes: true,
        scale: 2,
        size: const Size(320, 568),
      );
      expect(tester.takeException(), isNull);
      expectNoCutWords(tester);
      await choose(tester, 'pit');
      expect(tester.takeException(), isNull);
      expectNoCutWords(tester);
      await leave(tester);
    });
  });

  group('by name', () {
    late DoorMachine machine;

    Future<Door> search(
      WidgetTester tester,
      String term, {
      bool passes = false,
    }) async {
      usePhone(tester);
      final door = Door.make(tester, passes: passes);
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
        inApp(NameOrCodeScreen(machine: machine, feedback: door.feedback)),
      );
      await settle(tester);
      await tester.enterText(find.byType(TextField), term);
      await tester.pump(const Duration(milliseconds: 400));
      await settle(tester);
      return door;
    }

    testWidgets('whose guest, and nobody in without a look at the name', (
      tester,
    ) async {
      final door = await search(tester, 'mara');
      expect(find.text('Gast von Zeche Nord'), findsOneWidget);
      expect(find.text('Gast von Pflasterkrawall'), findsOneWidget);
      expect(find.text('Begleitung 1'), findsOneWidget);

      final guest = find.byKey(const ValueKey('let_in_guest:i1:0'));
      await tester.ensureVisible(guest);
      await tester.tap(guest);
      await settle(tester);
      expect(find.text('Mara Holt einlassen?'), findsOneWidget);
      await tester.tap(find.text('Abbrechen'));
      await settle(tester);
      expect(machine.inside, 137);

      await tester.tap(guest);
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('confirm_let_in')));
      await settle(tester, 20);
      expect(machine.inside, 138);
      expect(door.feedback.played, [Tone.yes]);
      expect(find.text('JA, drin seit 20:40 Uhr'), findsOneWidget);
    });

    testWidgets('passes by name', (tester) async {
      await search(tester, 'kim', passes: true);
      expect(find.text('Kim Sander'), findsOneWidget);
      expect(find.text('Crew, Pflasterkrawall'), findsOneWidget);
      expect(find.text('Einlassen'), findsNWidgets(2));
    });
  });
}
