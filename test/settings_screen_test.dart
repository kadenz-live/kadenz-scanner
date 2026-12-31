import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadenz_scanner/scanning/verdict.dart';
import 'package:kadenz_scanner/screens/scanner_screen.dart';

import 'support/door.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<Door> openMore(WidgetTester tester) async {
    usePhone(tester);
    final door = Door.make(tester);
    await tester.pumpWidget(
      inApp(ScannerScreen(services: door.services, event: door.event)),
    );
    await settle(tester);
    await tester.tap(find.text('Mehr'));
    await settle(tester, 20);
    return door;
  }

  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  }

  testWidgets('the four sounds can be heard beforehand', (tester) async {
    final door = await openMore(tester);
    for (final label in ['JA', 'SCHON DRIN', 'NEIN', 'NICHT GEPRÜFT']) {
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
    }
    expect(door.feedback.played, [Tone.yes, Tone.already, Tone.no, Tone.open]);
    await leave(tester);
  });

  testWidgets('says that the list is there, and from when', (tester) async {
    await openMore(tester);
    expect(
      find.text('Geht auch ohne Netz', skipOffstage: false),
      findsOneWidget,
    );
    expect(
      find.textContaining(
        '3 Tickets auf diesem Handy, Stand 20:40 Uhr',
        skipOffstage: false,
      ),
      findsOneWidget,
    );
    await leave(tester);
  });

  testWidgets('switching the camera and loading the list say their result', (
    tester,
  ) async {
    final door = await openMore(tester);
    await tester.ensureVisible(find.text('Andere Kamera'));
    await tester.tap(find.text('Andere Kamera'));
    await settle(tester);
    expect(
      tester.getSemantics(find.text('Andere Kamera')),
      containsSemantics(isLiveRegion: true),
    );

    for (final (offline, result) in [
      (false, 'Ticketliste geladen.'),
      (true, 'Das hat nicht geklappt. Versuch es noch mal.'),
    ]) {
      door.server.offline = offline;
      await tester.ensureVisible(find.text('Geht auch ohne Netz'));
      await tester.tap(find.text('Geht auch ohne Netz'));
      await settle(tester, 20);
      expect(
        tester.getSemantics(find.text(result, skipOffstage: false)),
        containsSemantics(isLiveRegion: true),
      );
    }
    await leave(tester);
  });

  testWidgets('has no setting for a server and offers the licences', (
    tester,
  ) async {
    await openMore(tester);
    expect(find.textContaining('http', skipOffstage: false), findsNothing);
    await tester.ensureVisible(find.text('Open-Source-Lizenzen'));
    await tester.tap(find.text('Open-Source-Lizenzen'));
    await settle(tester, 20);
    expect(find.byType(LicensePage), findsOneWidget);
    await leave(tester);
  });

  testWidgets('"Weiter scannen" goes back', (tester) async {
    final door = await openMore(tester);
    await tester.tap(find.text('Weiterscannen'));
    await settle(tester, 20);
    expect(find.text('Weiterscannen'), findsNothing);
    expect(door.camera.startCount, 2);
    await leave(tester);
  });
}
