import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:kadenz_scanner/camera/scan_camera.dart';
import 'package:kadenz_scanner/scanning/verdict.dart';
import 'package:kadenz_scanner/screens/conflict_list_screen.dart';
import 'package:kadenz_scanner/screens/login_screen.dart';
import 'package:kadenz_scanner/screens/name_or_code_screen.dart';
import 'package:kadenz_scanner/screens/scanner_screen.dart';
import 'package:kadenz_scanner/screens/settings_screen.dart';
import 'package:kadenz_scanner/theme/brand.dart';
import 'package:kadenz_scanner/app_services.dart';
import 'package:kadenz_scanner/models/queued_scan.dart';

import 'support/door.dart';
import 'support/script.dart';

class _Chip implements ScanSource {
  // Why: closed by the test that uses it.
  // ignore: close_sinks
  final StreamController<String> codes = StreamController<String>.broadcast();

  @override
  Stream<String> get payloads => codes.stream;
}

void main() {
  setUpAll(loadAppFonts);

  Future<Door> show(WidgetTester tester) async {
    usePhone(tester);
    final door = Door.make(tester);
    await tester.pumpWidget(
      inApp(ScannerScreen(services: door.services, event: door.event)),
    );
    await settle(tester);
    return door;
  }

  /// Takes the screen down so that its timers end.
  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  }

  Future<void> scan(WidgetTester tester, Door door, String name) async {
    door.camera.emit('fake:$name');
    await settle(tester);
  }

  Color groundOf(WidgetTester tester, String word) => tester
      .widget<ColoredBox>(
        find
            .ancestor(of: find.text(word), matching: find.byType(ColoredBox))
            .first,
      )
      .color;

  group('camera wiring', () {
    testWidgets('starts after the first frame and is released', (tester) async {
      final door = await show(tester);
      expect(door.camera.startCount, 1);
      await leave(tester);
      expect(door.camera.disposeCount, 1);
    });

    testWidgets('stops on inactive and resumes in the foreground', (
      tester,
    ) async {
      final door = await show(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(door.camera.stopCount, 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(door.camera.startCount, 2);
      await leave(tester);
    });

    testWidgets('a denied permission is not fought over on every resume', (
      tester,
    ) async {
      final door = await show(tester);
      door.camera.raiseFault(ScanCameraFault.permissionDenied);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(door.camera.startCount, 1);
      await leave(tester);
    });

    for (final (fault, title, retry) in [
      (
        ScanCameraFault.permissionDenied,
        'Die App darf die Kamera nicht benutzen.',
        true,
      ),
      (ScanCameraFault.unsupported, 'Keine Kamera gefunden.', false),
      (ScanCameraFault.unknown, 'Die Kamera geht gerade nicht.', true),
    ]) {
      testWidgets('${fault.name}: says it and keeps "Name oder Code"', (
        tester,
      ) async {
        final door = await show(tester);
        door.camera.raiseFault(fault);
        await tester.pump();

        expect(find.text(title), findsOneWidget);
        expect(find.text('Name oder Code'), findsOneWidget);
        expect(
          find.text('Noch mal versuchen'),
          retry ? findsOneWidget : findsNothing,
        );
        if (retry) {
          await tester.tap(find.text('Noch mal versuchen'));
          await tester.pump();
          expect(door.camera.startCount, 2);
          expect(find.text(title), findsNothing);
        }
        await leave(tester);
      });
    }
  });

  group('the answer', () {
    testWidgets('header: event and how many are in', (tester) async {
      await show(tester);
      expect(find.text('Pflasterkrawall'), findsOneWidget);
      expect(find.text('137'), findsOneWidget);
      expect(find.text('von 240 drin'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('yes: green, sound, one more inside, gone after two seconds', (
      tester,
    ) async {
      final door = await show(tester);
      await scan(tester, door, 'ok');

      expect(groundOf(tester, 'JA'), KadenzBrand.yesGround);
      expect(find.text('Nächstes Ticket hier ins Bild'), findsOneWidget);
      expect(find.text('138 drin', findRichText: true), findsOneWidget);
      expect(door.feedback.played, [Tone.yes]);

      await tester.pump(const Duration(seconds: 3));
      expect(find.text('JA'), findsNothing);
      expect(find.text('138'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('the camera stays the same one under an answer', (
      tester,
    ) async {
      final door = await show(tester);
      final preview = find.byKey(const ValueKey('fake_camera_preview'));
      final before = tester.element(preview);
      await scan(tester, door, 'ok');

      expect(tester.element(preview), same(before));
      expect(tester.getSize(preview).height, 196);
      await leave(tester);
    });

    testWidgets('the next ticket replaces the answer at once', (tester) async {
      final door = await show(tester);
      await scan(tester, door, 'revoked');
      expect(find.text('UNGÜLTIG'), findsOneWidget);
      await scan(tester, door, 'ok');
      expect(find.text('UNGÜLTIG'), findsNothing);
      expect(find.text('JA'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('already in: amber, since when, the stamp line, the pill', (
      tester,
    ) async {
      final door = await show(tester);
      await scan(tester, door, 'already_used');

      expect(groundOf(tester, 'SCHON'), KadenzBrand.alreadyGround);
      expect(find.text('Seit 20:37 Uhr'), findsOneWidget);
      expect(find.text('Stempel auf der Hand? Dann rein.'), findsOneWidget);
      expect(find.text('Name oder Code'), findsOneWidget);
      expect(door.feedback.played, [Tone.already]);
      await leave(tester);
    });

    testWidgets('a forged code: red, no ticket, count unchanged', (
      tester,
    ) async {
      final door = await show(tester);
      await scan(tester, door, 'invalid_signature');

      expect(groundOf(tester, 'TICKET'), KadenzBrand.noGround);
      expect(door.feedback.played, [Tone.no]);
      await tester.pump(const Duration(seconds: 9));
      expect(find.text('137'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('a code held in front of the lens is answered once', (
      tester,
    ) async {
      final door = await show(tester);
      for (var i = 0; i < 20; i++) {
        door.camera.emit('fake:ok');
        await tester.pump(const Duration(milliseconds: 500));
      }
      expect(door.feedback.played, [Tone.yes]);
      await leave(tester);
    });

    testWidgets('a code from another source than the camera counts too', (
      tester,
    ) async {
      usePhone(tester);
      final door = Door.make(tester);
      final chip = _Chip();
      addTearDown(chip.codes.close);
      final services = AppServices(
        auth: door.services.auth,
        api: door.services.api,
        cameraFactory: door.services.cameraFactory,
        feedback: door.feedback,
        store: door.store,
        clock: door.services.clock,
        extraSources: [chip],
      );
      await tester.pumpWidget(
        inApp(ScannerScreen(services: services, event: door.event)),
      );
      await settle(tester);
      chip.codes.add('fake:ok');
      await settle(tester);

      expect(find.text('JA'), findsOneWidget);
      await leave(tester);
    });
  });

  testWidgets('leaving while the list is still loading is harmless', (
    tester,
  ) async {
    usePhone(tester);
    late Script script;
    final answer = Completer<http.Response>();
    final door = Door.make(
      tester,
      client: (clock) {
        script = Script(clock);
        script.onManifest = (_) => answer.future;
        return script.client;
      },
    );
    await tester.pumpWidget(
      inApp(ScannerScreen(services: door.services, event: door.event)),
    );
    await settle(tester);
    await tester.pumpWidget(const SizedBox());
    answer.complete(script.json({}, 500));
    await tester.pump(const Duration(seconds: 20));

    expect(tester.takeException(), isNull);
  });

  group('operator controls', () {
    testWidgets('"Licht" toggles the torch', (tester) async {
      final door = await show(tester);
      await tester.tap(find.text('Licht'));
      await tester.pump();
      expect(door.camera.torchToggleCount, 1);
      expect(door.camera.status.value.torch, ScanTorch.on);
      await leave(tester);
    });

    testWidgets('without a torch the button does nothing', (tester) async {
      final door = await show(tester);
      door.camera.setTorch(ScanTorch.unavailable);
      await tester.pump();
      await tester.tap(find.text('Licht'));
      expect(door.camera.torchToggleCount, 0);
      await leave(tester);
    });

    testWidgets('targets are at least 48 by 48 and labelled', (tester) async {
      final handle = tester.ensureSemantics();
      await show(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
      await leave(tester);
    });

    testWidgets('"Name oder Code" covers the camera; a whole code is checked', (
      tester,
    ) async {
      final door = await show(tester);
      await tester.tap(find.text('Name oder Code'));
      await settle(tester);
      expect(find.byType(NameOrCodeScreen), findsOneWidget);
      expect(door.camera.stopCount, 1);
      // Nothing is scanned behind it.
      await scan(tester, door, 'ok');
      expect(door.feedback.played, isEmpty);

      await tester.enterText(find.byType(TextField), 'tix aaaa bbbb cccc');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('Code prüfen'));
      await settle(tester, 20);

      expect(find.text('JA'), findsOneWidget);
      expect(door.camera.startCount, 2);
      await leave(tester);
    });

    testWidgets('"Mehr": camera, event, history without names', (tester) async {
      final door = await show(tester);
      await scan(tester, door, 'ok');
      await tester.pump(const Duration(seconds: 3));
      await tester.tap(find.text('Mehr'));
      await settle(tester, 20);

      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.text('Zuletzt'), findsOneWidget);
      expect(find.text('20:40'), findsOneWidget);
      expect(find.textContaining('Jule'), findsNothing);
      expect(find.text('Jetzt: hinten'), findsOneWidget);
      await tester.ensureVisible(find.text('Andere Kamera'));
      await tester.tap(find.text('Andere Kamera'));
      await tester.pump();
      expect(door.camera.switchCameraCount, 1);
      expect(find.text('Jetzt: vorne'), findsOneWidget);
      await leave(tester);
    });
  });

  group('without a network', () {
    testWidgets('it carries on with the list and says so', (tester) async {
      final door = await show(tester);
      door.server.offline = true;
      await scan(tester, door, 'ok');

      expect(find.text('JA'), findsOneWidget);
      expect(
        find.textContaining('Ohne Netz geprüft, Stand 20:40 Uhr.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 3));

      expect(find.text('Kein Netz. Scann einfach weiter.'), findsOneWidget);
      expect(find.text('Die App trägt 1 Person später nach.'), findsOneWidget);
      // The list knows the codes: one can still be typed.
      expect(find.text('Code tippen'), findsOneWidget);
      expect(find.text('Name oder Code'), findsNothing);

      door.server.offline = false;
      // The next look for the network, ten seconds after it went.
      await tester.pump(const Duration(seconds: 7));
      await settle(tester);
      expect(find.text('Netz ist wieder da.'), findsOneWidget);
      expect(
        find.text('Scann weiter. Die App trägt 1 Person nach.'),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
      await settle(tester);
      expect(find.text('Netz ist wieder da.'), findsNothing);
      expect(find.text('Name oder Code'), findsOneWidget);
      await leave(tester);
    });

    testWidgets('with a list without codes the search needs the network', (
      tester,
    ) async {
      usePhone(tester);
      late Script script;
      final door = Door.make(
        tester,
        client: (clock) => (script = Script(clock)).client,
      );
      // As an older server sends it: no digests of ticket codes.
      script.listExtra = {'event_id': door.event.id};
      await tester.pumpWidget(
        inApp(ScannerScreen(services: door.services, event: door.event)),
      );
      await settle(tester);
      script.network = false;
      door.camera.emit('nobody');
      await settle(tester);
      // The answer clears.
      await tester.pump(const Duration(seconds: 15));
      await settle(tester);

      expect(find.text('Suche nur mit Netz'), findsOneWidget);
      expect(find.text('Code tippen'), findsNothing);
      await leave(tester);
    });

    testWidgets('doubles are shown afterwards', (tester) async {
      usePhone(tester);
      late Script script;
      final door = Door.make(
        tester,
        client: (clock) {
          script = Script(clock);
          script.onReconcile = (_) => script.json({
            'accepted_count': 0,
            'conflicts': [
              {
                'ticket_id': 't-x',
                'reason': 'already_used',
                'ticket_code': 'TIX-AAAA7NE',
              },
            ],
          });
          return script.client;
        },
      );
      await door.store.enqueue(
        'fake-event',
        QueuedScan(
          ticketId: 't-x',
          scannedAt: DateTime.utc(2027, 1, 16),
          deviceId: 'dev-test',
        ),
      );
      await tester.pumpWidget(
        inApp(ScannerScreen(services: door.services, event: door.event)),
      );
      await settle(tester, 20);

      expect(find.byType(ConflictListScreen), findsOneWidget);
      await tester.tap(find.text('Weiterscannen'));
      await settle(tester, 20);
      expect(find.byType(ConflictListScreen), findsNothing);
      await leave(tester);
    });
  });

  testWidgets('an ended session: sign in again, then carry on', (tester) async {
    final door = await show(tester);
    await scan(tester, door, 'signed_out');
    await settle(tester, 20);
    expect(find.byType(LoginScreen), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'secret');
    await tester.tap(find.text('Anmelden und weiterscannen'));
    await settle(tester, 30);

    expect(find.byType(LoginScreen), findsNothing);
    await tester.pump(const Duration(seconds: 4));
    await scan(tester, door, 'ok');
    expect(find.text('JA'), findsOneWidget);
    await leave(tester);
  });
}
