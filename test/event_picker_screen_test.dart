import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:kadenz_scanner/models/queued_scan.dart';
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
      find.text('Kein Netz. Das sind die Events vom letzten Mal.'),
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
    expect(find.text('Anmelden und weiterscannen'), findsOneWidget);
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
    expect(
      find.textContaining('Um 21:40 Uhr bist Du sonst abgemeldet'),
      findsOneWidget,
    );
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

  testWidgets('a door that was closed to this account is left', (tester) async {
    final door = await show(
      tester,
      client: scripted((s) {
        s.onCheck = (_) => s.json(<String, Object>{}, 403);
        s.onManifest = (_) => s.json(<String, Object>{}, 403);
      }),
    );
    await settle(tester, 20);

    expect(find.byType(ScannerScreen), findsNothing);
    expect(
      find.text(
        'Für das Event von eben bist Du nicht mehr eingetragen. Frag bei den Veranstaltern.',
      ),
      findsOneWidget,
    );
    expect(await door.store.loadRawManifest('e1'), isNull);
    await leave(tester);
  });

  testWidgets('signing out deletes list, events and times, not what waits', (
    tester,
  ) async {
    final door = await show(tester);
    await door.store.saveRawManifest('e1', '{}');
    await door.store.markAdmitted('e1', 't1', DateTime(2027, 1, 16));
    await door.store.enqueue(
      'e2',
      QueuedScan(
        ticketId: 't2',
        scannedAt: DateTime(2027, 1, 16),
        deviceId: 'd',
        accountId: 'somebody-else',
      ),
    );
    await tester.tap(find.text('Abmelden'));
    await settle(tester);

    expect(await door.store.loadRawManifest('e1'), isNull);
    expect(await door.store.loadEvents(), isEmpty);
    expect(await door.store.admittedAt('e1'), isEmpty);
    expect(await door.store.admittedTicketIds('e1'), {'t1'});
    expect(await door.store.loadQueue('e2'), hasLength(1));
  });

  testWidgets('what belongs to an event that is over goes', (tester) async {
    usePhone(tester);
    final door = Door.make(tester);
    await door.store.noteEventStarts({'old': DateTime(2027, 1, 15, 20)});
    await door.store.saveRawManifest('old', '{}');
    await door.store.markAdmitted('old', 't1', DateTime(2027, 1, 15));
    await tester.pumpWidget(inApp(EventPickerScreen(services: door.services)));
    await settle(tester);

    expect(await door.store.loadRawManifest('old'), isNull);
    expect(await door.store.admittedTicketIds('old'), isEmpty);
  });

  testWidgets('no right to any door: every list goes, what waits stays', (
    tester,
  ) async {
    usePhone(tester);
    final door = Door.make(
      tester,
      client: scripted((s) {
        s.onEvents = (_) => s.json(<String, Object>{}, 403);
        s.onReconcile = (_) => s.json(<String, Object>{}, 403);
      }),
    );
    await door.store.saveRawManifest('e1', '{}');
    await door.store.saveRawManifest('e2', '{}');
    await door.store.enqueue(
      'e2',
      QueuedScan(
        ticketId: 't2',
        scannedAt: DateTime(2027, 1, 16),
        deviceId: 'd',
        accountId: 'u1',
      ),
    );
    await tester.pumpWidget(inApp(EventPickerScreen(services: door.services)));
    await settle(tester);

    expect(find.byType(NoDoorView), findsOneWidget);
    expect(await door.store.loadRawManifest('e1'), isNull);
    expect(await door.store.loadRawManifest('e2'), isNull);
    expect(await door.store.loadQueue('e2'), hasLength(1));
  });

  testWidgets('"Abmelden" goes back to the sign-in', (tester) async {
    final door = await show(tester);
    await tester.tap(find.text('Abmelden'));
    await settle(tester);
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(await door.services.auth.token(), isNull);
  });
}
