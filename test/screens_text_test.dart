// Every screen besides the answers, in German and English, at normal and at
// twice the text size, the latter also on a 320 x 568 phone: nothing overflows
// and no word is cut.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadenz_scanner/models/reconcile_result.dart';
import 'package:kadenz_scanner/scanning/door_machine.dart';
import 'package:kadenz_scanner/screens/conflict_list_screen.dart';
import 'package:kadenz_scanner/screens/event_picker_screen.dart';
import 'package:kadenz_scanner/screens/login_screen.dart';
import 'package:kadenz_scanner/screens/name_or_code_screen.dart';
import 'package:kadenz_scanner/screens/no_door_view.dart';
import 'package:kadenz_scanner/screens/scanner_screen.dart';
import 'package:kadenz_scanner/screens/session_warning_screen.dart';
import 'package:kadenz_scanner/screens/settings_screen.dart';
import 'package:kadenz_scanner/services/offline_controller.dart';

import 'support/door.dart';

final ReconcileResult doubles = ReconcileResult(
  acceptedCount: 21,
  conflicts: [
    ReconcileConflict(
      ticketId: 't1',
      reason: 'already_used',
      ticketCode: 'TIX-AAAABBBBB7NE',
      scannedAt: DateTime(2027, 1, 16, 20, 44),
      alreadyCheckedInAt: DateTime(2027, 1, 16, 20, 41),
      alreadyCheckedInBy: 'Somebody · door B',
    ),
    ReconcileConflict(
      ticketId: 't2',
      reason: 'door_closed',
      ticketCode: 'TIX-AAAABBBBB4TM',
      scannedAt: DateTime(2027, 1, 16, 20, 52),
    ),
  ],
);

void main() {
  setUpAll(loadAppFonts);

  /// Pumps [screen], lets [then] bring it into its state, and checks it.
  void check(
    String name,
    Widget Function(Door door) screen, {
    Future<void> Function(WidgetTester tester, Door door)? then,
    bool signedIn = true,
    Future<void> Function()? close,
  }) {
    for (final language in ['de', 'en']) {
      for (final (scale, size) in const [
        (1.0, Size(390, 844)),
        (2.0, Size(390, 844)),
        (2.0, Size(320, 568)),
      ]) {
        testWidgets('$name, $language, text x$scale, ${size.width}', (
          tester,
        ) async {
          usePhone(tester);
          tester.view.physicalSize = size;
          final door = Door.make(tester, signedIn: signedIn);
          await tester.pumpWidget(
            inApp(screen(door), language: language, textScale: scale),
          );
          await settle(tester);
          await then?.call(tester, door);
          expect(tester.takeException(), isNull);
          expectNoCutWords(tester);
          // Takes the screen down so that its timers end.
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 20));
        });
      }
    }
  }

  check('sign in', (d) => LoginScreen(services: d.services), signedIn: false);
  check(
    'sign in again',
    (d) => LoginScreen(services: d.services, relogin: true, waiting: 4),
  );

  Future<void> signIn(WidgetTester tester, String email) async {
    await tester.enterText(find.byType(TextField).first, email);
    await tester.enterText(find.byType(TextField).last, 'secret');
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await settle(tester);
  }

  check(
    'code step',
    (d) => LoginScreen(services: d.services),
    signedIn: false,
    then: (t, d) => signIn(t, 'code@example.org'),
  );
  check(
    'passkey only',
    (d) => LoginScreen(services: d.services),
    signedIn: false,
    then: (t, d) => signIn(t, 'passkey@example.org'),
  );
  check(
    'no door',
    (d) => Scaffold(
      body: NoDoorView(
        email: 'senta@example.org',
        onReload: () {},
        onSignOut: () {},
      ),
    ),
  );
  check('events', (d) => EventPickerScreen(services: d.services));
  check(
    'session warning',
    (d) => SessionWarningScreen(endsAt: DateTime(2027, 1, 16, 21, 10)),
  );
  check('scanning', (d) => ScannerScreen(services: d.services, event: d.event));
  check(
    'scanning without network',
    (d) => ScannerScreen(services: d.services, event: d.event),
    then: (t, d) async {
      d.server.offline = true;
      d.camera.emit('fake:ok');
      await settle(t);
      await t.pump(const Duration(seconds: 3));
    },
  );
  check(
    'an answer on the scanner',
    (d) => ScannerScreen(services: d.services, event: d.event),
    then: (t, d) async {
      d.camera.emit('fake:revoked');
      await settle(t);
    },
  );
  check(
    'search results',
    (d) => _Searching(d),
    then: (t, d) async {
      await t.enterText(find.byType(TextField), 'bran');
      await t.pump(const Duration(milliseconds: 400));
      await settle(t);
    },
  );
  check(
    'nobody by that name',
    (d) => _Searching(d),
    then: (t, d) async {
      await t.enterText(find.byType(TextField), 'winkler');
      await t.pump(const Duration(milliseconds: 400));
      await settle(t);
    },
  );
  check('more', (d) => _More(d));
  check('doubles', (d) => ConflictListScreen(result: doubles));
}

DoorMachine _machine(Door door) => DoorMachine(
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

class _Searching extends StatelessWidget {
  const _Searching(this.door);
  final Door door;

  @override
  Widget build(BuildContext context) =>
      NameOrCodeScreen(machine: _machine(door), feedback: door.feedback);
}

class _More extends StatefulWidget {
  const _More(this.door);
  final Door door;

  @override
  State<_More> createState() => _MoreState();
}

class _MoreState extends State<_More> {
  late final DoorMachine machine = _machine(widget.door);

  @override
  void initState() {
    super.initState();
    unawaited(machine.open());
  }

  @override
  void dispose() {
    machine.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SettingsScreen(
    machine: machine,
    camera: widget.door.camera,
    services: widget.door.services,
  );
}
