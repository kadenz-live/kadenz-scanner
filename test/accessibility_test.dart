// What a screen reader, a keyboard, large text and a phone held sideways get.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadenz_scanner/feedback/door_feedback.dart';
import 'package:kadenz_scanner/screens/login_screen.dart';
import 'package:kadenz_scanner/screens/no_door_view.dart';
import 'package:kadenz_scanner/screens/result_view.dart';
import 'package:kadenz_scanner/screens/scanner_screen.dart';
import 'package:kadenz_scanner/widgets/controls.dart';
import 'package:kadenz_scanner/widgets/focus_ring.dart';

import 'support/door.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<Door> scanner(
    WidgetTester tester, {
    bool screenReader = false,
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    usePhone(tester);
    tester.view.physicalSize = size;
    if (screenReader) {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(accessibleNavigation: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
    }
    final door = Door.make(tester);
    await tester.pumpWidget(
      inApp(
        ScannerScreen(services: door.services, event: door.event),
        textScale: textScale,
      ),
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

  testWidgets('a tap holds the answer, a second one closes it', (tester) async {
    final door = await scanner(tester);
    await scan(tester, door, 'ok');
    await tester.tap(find.byType(ResultView));
    await tester.pump(const Duration(seconds: 30));
    expect(find.text('JA'), findsOneWidget);
    expect(find.text('Antwort bleibt. Tipp zum Schließen.'), findsOneWidget);

    await tester.tap(find.byType(ResultView));
    await settle(tester);
    expect(find.byType(ResultView), findsNothing);
    await leave(tester);
  });

  testWidgets('the next ticket replaces a held answer', (tester) async {
    final door = await scanner(tester);
    await scan(tester, door, 'ok');
    await tester.tap(find.byType(ResultView));
    await scan(tester, door, 'revoked');
    expect(find.text('UNGÜLTIG'), findsOneWidget);
    await leave(tester);
  });

  testWidgets('with a screen reader the answer stays, and no new code is taken '
      'for three seconds', (tester) async {
    final door = await scanner(tester, screenReader: true);
    await scan(tester, door, 'ok');
    await scan(tester, door, 'revoked');
    expect(find.text('JA'), findsOneWidget);

    await tester.pump(const Duration(seconds: 30));
    expect(find.text('JA'), findsOneWidget);
    await scan(tester, door, 'revoked');
    expect(find.text('UNGÜLTIG'), findsOneWidget);
    await leave(tester);
  });

  testWidgets('the network is announced when it changes, not after every '
      'answer; the camera hint never', (tester) async {
    final door = await scanner(tester);
    final title = find.text('Kein Netz. Scann einfach weiter.');
    expect(
      tester.getSemantics(find.bySemanticsLabel(RegExp('^Halt das Ticket'))),
      containsSemantics(isLiveRegion: false),
    );
    door.server.offline = true;
    await scan(tester, door, 'ok');
    await tester.pump(const Duration(seconds: 3));
    expect(tester.getSemantics(title), containsSemantics(isLiveRegion: true));

    await scan(tester, door, 'revoked');
    await tester.pump(const Duration(seconds: 9));
    await settle(tester);
    expect(tester.getSemantics(title), containsSemantics(isLiveRegion: false));
    await leave(tester);
  });

  test('yes and no are as loud as already in', () {
    int peak(String name) {
      final bytes = File('assets/sounds/$name.wav').readAsBytesSync();
      final samples = ByteData.sublistView(bytes, 44);
      var peak = 0;
      for (var i = 0; i + 1 < samples.lengthInBytes; i += 2) {
        peak = math.max(peak, samples.getInt16(i, Endian.little).abs());
      }
      return peak;
    }

    for (final name in ['success', 'fail', 'already']) {
      expect(peak(name), closeTo(0.8 * 32767, 400), reason: name);
    }
  });

  test('the Android side answers on that channel and may vibrate', () {
    expect(
      File('_native_overrides/android/MainActivity.kt').readAsStringSync(),
      contains(DoorFeedback.vibration.name),
    );
    expect(
      File('_native_overrides/android/AndroidManifest.xml').readAsStringSync(),
      contains('android.permission.VIBRATE'),
    );
  });

  for (final size in const [Size(320, 568), Size(375, 667)]) {
    testWidgets('$size, text x2, offline: title only, buttons in reach', (
      tester,
    ) async {
      final door = await scanner(tester, size: size, textScale: 2);
      door.server.offline = true;
      await scan(tester, door, 'ok');
      await tester.pump(const Duration(seconds: 3));
      await settle(tester);

      expect(tester.takeException(), isNull);
      expect(find.text('Kein Netz. Scann einfach weiter.'), findsOneWidget);
      expect(find.textContaining('trägt'), findsNothing);
      expect(find.text('Licht').hitTestable(), findsOneWidget);
      expect(find.text('Mehr').hitTestable(), findsOneWidget);
      await leave(tester);
    });
  }

  testWidgets('held sideways the answer shows the word and the name', (
    tester,
  ) async {
    final door = await scanner(tester, size: const Size(844, 390));
    await scan(tester, door, 'ok');
    final panel = tester.getRect(find.byType(ResultView));
    for (final text in ['JA', 'Jule Brandt', 'Ticket 2']) {
      final rect = tester.getRect(find.text(text));
      expect(rect.bottom, lessThanOrEqualTo(panel.bottom), reason: text);
      expect(rect.top, greaterThanOrEqualTo(panel.top), reason: text);
    }
    expect(tester.takeException(), isNull);
    await leave(tester);
  });

  testWidgets('the ticket type is spoken', (tester) async {
    final door = await scanner(tester);
    await scan(tester, door, 'ok');
    expect(find.bySemanticsLabel(RegExp('Frei')), findsOneWidget);
    await leave(tester);
  });

  testWidgets('a keyboard shows where it is', (tester) async {
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    await scanner(tester);
    final rings = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.foregroundPainter is FocusRingPainter,
    );
    expect(rings, findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    expect(rings, findsOneWidget);
    await leave(tester);
  });

  group('signing in', () {
    Future<Door> show(WidgetTester tester) async {
      usePhone(tester);
      final door = Door.make(tester, signedIn: false);
      await tester.pumpWidget(inApp(LoginScreen(services: door.services)));
      await settle(tester);
      return door;
    }

    Future<void> signIn(WidgetTester tester, String email) async {
      await tester.enterText(find.byType(TextField).first, email);
      await tester.enterText(find.byType(TextField).last, 'secret');
      await tester.tap(find.byType(FilledButton));
      await settle(tester);
    }

    testWidgets('empty fields are asked for before anything is sent', (
      tester,
    ) async {
      final door = await show(tester);
      // Would say "no network" if anything were sent.
      door.server.offline = true;
      await tester.tap(find.byType(FilledButton));
      await settle(tester);
      expect(find.text('Hier fehlt noch was.'), findsNWidgets(2));
      expect(find.textContaining('Netz'), findsNothing);
    });

    testWidgets(
      'the password is offered to the keychain before it is cleared',
      (tester) async {
        await show(tester);
        await signIn(tester, 'code@example.org');
        expect(
          tester.testTextInput.log.map((call) => call.method),
          contains('TextInput.finishAutofillContext'),
        );
      },
    );

    testWidgets('after a wrong code the field has the focus again', (
      tester,
    ) async {
      await show(tester);
      await signIn(tester, 'code@example.org');
      await tester.enterText(find.byType(TextField), '000000');
      await settle(tester);
      expect(
        tester
            .widget<EditableText>(find.byType(EditableText))
            .focusNode
            .hasFocus,
        isTrue,
      );
    });

    testWidgets('the passkey step is announced', (tester) async {
      await show(tester);
      await signIn(tester, 'passkey@example.org');
      expect(
        tester.getSemantics(find.text('Passkeys gehen hier noch nicht.')),
        containsSemantics(isLiveRegion: true),
      );
    });
  });

  testWidgets('the "no door" step is announced', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      inApp(
        Scaffold(
          body: NoDoorView(
            email: 'senta@example.org',
            onReload: () {},
            onSignOut: () {},
          ),
        ),
      ),
    );
    expect(
      tester.getSemantics(find.text('Noch keine\nTür für Dich.')),
      containsSemantics(isLiveRegion: true),
    );
  });

  testWidgets('a busy button keeps its name', (tester) async {
    await tester.pumpWidget(
      inApp(
        Scaffold(body: PrimaryButton('Anmelden', onPressed: () {}, busy: true)),
      ),
    );
    await tester.pump();
    expect(find.bySemanticsLabel(RegExp(r'Anmelden\. Lädt')), findsOneWidget);
  });
}
