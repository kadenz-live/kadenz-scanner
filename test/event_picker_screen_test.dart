import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:kadenz_scanner/screens/event_picker_screen.dart';
import 'package:kadenz_scanner/screens/login_screen.dart';
import 'package:kadenz_scanner/screens/no_door_view.dart';
import 'package:kadenz_scanner/screens/scanner_screen.dart';
import 'package:kadenz_scanner/screens/session_warning_screen.dart';

import 'support/door.dart';
import 'support/script.dart';

void main() {
  setUpAll(loadAppFonts);

  Future<Door> show(
    WidgetTester tester, {
    http.Client Function(DateTime Function())? client,
  }) async {
    usePhone(tester);
    final door = Door.make(tester, client: client);
    await tester.pumpWidget(inApp(EventPickerScreen(services: door.services)));
    await settle(tester);
    return door;
  }

  Future<void> leave(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  }

  late Script script;
  http.Client Function(DateTime Function()) scripted(
    void Function(Script) setUp,
  ) => (clock) {
    script = Script(clock);
    setUp(script);
    return script.client;
  };

  testWidgets('today is on top and large, later below; no "any event"', (
    tester,
  ) async {
    await show(tester);

    expect(find.text('Wo stehst Du\nheute?'), findsOneWidget);
    expect(find.text('Heute, Samstag, 16.\u00a0Januar'), findsOneWidget);
    expect(find.text('Zeche Nord, 20:00 Uhr'), findsOneWidget);
    expect(find.text('240 Tickets'), findsOneWidget);
    expect(find.text('Später'), findsOneWidget);
    expect(find.text('Fr., 5. Februar, Zeche Nord'), findsOneWidget);
    expect(find.textContaining('Beliebig'), findsNothing);
    final today = tester.getTopLeft(find.text('Pflasterkrawall')).dy;
    expect(
      today,
      lessThan(tester.getTopLeft(find.text('Lautes Wochenende')).dy),
    );
  });

  testWidgets('a tap opens the door of that event', (tester) async {
    await show(tester);
    await tester.tap(find.text('Kellerkonzert'));
    await settle(tester);
    expect(find.byType(ScannerScreen), findsOneWidget);
    await leave(tester);
  });

  testWidgets('with only one event today the step is skipped', (tester) async {
    await show(tester, client: scripted((_) {}));
    expect(find.byType(ScannerScreen), findsOneWidget);
    await leave(tester);
  });

  testWidgets('down for no event: whom to ask', (tester) async {
    await show(
      tester,
      client: scripted(
        (s) => s.onEvents = (_) => s.json({'events': <Object>[]}),
      ),
    );
    expect(find.byType(NoDoorView), findsOneWidget);
    expect(find.text('senta@example.org'), findsOneWidget);
  });

  testWidgets('without a network it shows the list from earlier', (
    tester,
  ) async {
    final door = await show(tester);
    await tester.pumpWidget(const SizedBox());
    door.server.offline = true;
    await tester.pumpWidget(inApp(EventPickerScreen(services: door.services)));
    await settle(tester);

    expect(
      find.text('Kein Netz. Das ist der Stand von vorhin.'),
      findsOneWidget,
    );
    expect(find.text('Kellerkonzert'), findsOneWidget);
  });

  testWidgets('a silent server is said plainly and can be asked again', (
    tester,
  ) async {
    await show(
      tester,
      client: scripted((s) => s.onEvents = (_) => s.json({}, 500)),
    );
    expect(find.text('Kadenz antwortet gerade nicht.'), findsOneWidget);
    expect(find.textContaining('500'), findsNothing);

    script.onEvents = (_) => script.json({'events': <Object>[]});
    await tester.tap(find.text('Noch mal nachsehen'));
    await settle(tester);
    expect(find.byType(NoDoorView), findsOneWidget);
  });

  testWidgets('an ended session asks to sign in again', (tester) async {
    await show(
      tester,
      client: scripted((s) => s.onEvents = (_) => s.json({}, 401)),
    );
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Anmelden und weiter scannen'), findsOneWidget);
  });

  testWidgets('warns before the door if the session would end in it', (
    tester,
  ) async {
    final door = await show(tester);
    // Sign out and in with an address that gets one hour.
    await door.services.auth.signOut();
    await door.services.auth.signIn('short@example.org', 'secret');
    await tester.tap(find.text('Kellerkonzert'));
    await settle(tester);

    expect(find.byType(SessionWarningScreen), findsOneWidget);
    expect(find.textContaining('21:40 Uhr abgemeldet'), findsOneWidget);
    await tester.tap(find.text('Später').last);
    await settle(tester);
    expect(find.byType(ScannerScreen), findsOneWidget);
    await leave(tester);
  });

  testWidgets('a whole day left on the session needs no warning', (
    tester,
  ) async {
    final door = await show(tester);
    await door.services.auth.signIn('senta@example.org', 'secret');
    await tester.tap(find.text('Kellerkonzert'));
    await settle(tester);
    expect(find.byType(SessionWarningScreen), findsNothing);
    await leave(tester);
  });

  testWidgets('"Abmelden" goes back to the sign-in', (tester) async {
    final door = await show(tester);
    await tester.tap(find.text('Abmelden'));
    await settle(tester);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(await door.services.auth.token(), isNull);
  });
}
