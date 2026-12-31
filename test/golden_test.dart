// The screens as pictures: 390 x 844, and again with text at 200 percent.
// Refresh with: flutter test --update-goldens test/golden_test.dart

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadenz_scanner/models/reconcile_result.dart';
import 'package:kadenz_scanner/scanning/door_machine.dart';
import 'package:kadenz_scanner/screens/conflict_list_screen.dart';
import 'package:kadenz_scanner/screens/event_picker_screen.dart';
import 'package:kadenz_scanner/screens/login_screen.dart';
import 'package:kadenz_scanner/screens/name_or_code_screen.dart';
import 'package:kadenz_scanner/screens/no_door_view.dart';
import 'package:kadenz_scanner/screens/result_view.dart';
import 'package:kadenz_scanner/screens/scanner_screen.dart';
import 'package:kadenz_scanner/screens/session_warning_screen.dart';
import 'package:kadenz_scanner/services/offline_controller.dart';

import 'support/door.dart';
import 'support/golden.dart';
import 'support/outcomes.dart';

void main() {
  setUpAll(() async {
    await loadAppFonts();
    goldenFileComparator = TolerantComparator(
      Uri.parse('test/golden_test.dart'),
    );
  });

  Future<void> picture(
    WidgetTester tester,
    String name,
    Widget Function(Door door) screen, {
    Future<void> Function(Door door)? then,
    bool signedIn = true,
    double scale = 1,
    bool sideways = false,
    bool exits = false,
    bool passes = false,
  }) async {
    useDesignPhone(tester);
    if (sideways) {
      const notch = FakeViewPadding(left: 47, right: 47, bottom: 21);
      tester.view.physicalSize = const Size(844, 390);
      tester.view.padding = notch;
      tester.view.viewPadding = notch;
    }
    final door = Door.make(
      tester,
      signedIn: signedIn,
      exits: exits,
      passes: passes,
    );
    await tester.pumpWidget(inApp(screen(door), textScale: scale));
    await settle(tester);
    await then?.call(door);
    await loadImages(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  }

  Future<void> signInAs(WidgetTester tester, String email) async {
    await tester.enterText(find.byType(TextField).first, email);
    await tester.enterText(find.byType(TextField).last, 'secret');
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await settle(tester);
  }

  for (final (suffix, scale) in [('', 1.0), ('_large', 2.0)]) {
    testWidgets('sign-in$suffix', skip: skipGoldens, (tester) async {
      await picture(
        tester,
        'login$suffix',
        (d) => LoginScreen(services: d.services),
        signedIn: false,
        scale: scale,
      );
    });

    testWidgets('code step$suffix', skip: skipGoldens, (tester) async {
      await picture(
        tester,
        'code$suffix',
        (d) => LoginScreen(services: d.services),
        signedIn: false,
        scale: scale,
        then: (d) async {
          await signInAs(tester, 'code@example.org');
          await tester.enterText(find.byType(TextField), '4071');
          await tester.pump();
        },
      );
    });

    testWidgets('events$suffix', skip: skipGoldens, (tester) async {
      await picture(
        tester,
        'events$suffix',
        (d) => EventPickerScreen(services: d.services),
        scale: scale,
      );
    });

    testWidgets('scanning$suffix', skip: skipGoldens, (tester) async {
      await picture(
        tester,
        'scanning$suffix',
        (d) => ScannerScreen(services: d.services, event: d.event),
        scale: scale,
      );
    });

    testWidgets('yes on the scanner$suffix', skip: skipGoldens, (tester) async {
      await picture(
        tester,
        'scan_yes$suffix',
        (d) => ScannerScreen(services: d.services, event: d.event),
        scale: scale,
        then: (d) async {
          d.camera.emit('fake:ok');
          await settle(tester, 2);
          // Long enough for the scroll bar to fade in.
          await tester.pump(const Duration(milliseconds: 400));
        },
      );
    });

    testWidgets('a no on the scanner$suffix', skip: skipGoldens, (
      tester,
    ) async {
      await picture(
        tester,
        'scan_other_day$suffix',
        (d) => ScannerScreen(services: d.services, event: d.event),
        scale: scale,
        then: (d) async {
          d.camera.emit('fake:door_closed');
          await settle(tester);
        },
      );
    });
  }

  testWidgets('yes, held sideways', skip: skipGoldens, (tester) async {
    await picture(
      tester,
      'scan_yes_landscape',
      (d) => ScannerScreen(services: d.services, event: d.event),
      sideways: true,
      then: (d) async {
        d.camera.emit('fake:ok');
        await settle(tester, 2);
        await tester.pump(const Duration(milliseconds: 400));
      },
    );
  });

  testWidgets('no door', skip: skipGoldens, (tester) async {
    await picture(
      tester,
      'no_door',
      (d) => Scaffold(
        body: NoDoorView(
          email: 'senta@example.org',
          onReload: () {},
          onSignOut: () {},
        ),
      ),
    );
  });

  testWidgets('without a network', skip: skipGoldens, (tester) async {
    await picture(
      tester,
      'scanning_offline',
      (d) => ScannerScreen(services: d.services, event: d.event),
      then: (d) async {
        d.server.offline = true;
        d.camera.emit('fake:ok');
        await settle(tester);
        await tester.pump(const Duration(seconds: 3));
      },
    );
  });

  testWidgets('sign in again', skip: skipGoldens, (tester) async {
    await picture(
      tester,
      'relogin',
      (d) => LoginScreen(services: d.services, relogin: true, waiting: 4),
    );
  });

  testWidgets('session warning', skip: skipGoldens, (tester) async {
    await picture(
      tester,
      'session_warning',
      (d) => SessionWarningScreen(endsAt: DateTime(2027, 1, 16, 21, 10)),
    );
  });

  testWidgets('search', skip: skipGoldens, (tester) async {
    await picture(
      tester,
      'search',
      (d) => _search(d),
      then: (d) async {
        await tester.enterText(find.byType(TextField), 'bran');
        await tester.pump(const Duration(milliseconds: 400));
        await settle(tester);
      },
    );
  });

  testWidgets('nobody by that name', skip: skipGoldens, (tester) async {
    await picture(
      tester,
      'search_nobody',
      (d) => _search(d),
      then: (d) async {
        await tester.enterText(find.byType(TextField), 'winkler');
        await tester.pump(const Duration(milliseconds: 400));
        await settle(tester);
      },
    );
  });

  testWidgets('more', skip: skipGoldens, (tester) async {
    await picture(
      tester,
      'more',
      (d) => ScannerScreen(services: d.services, event: d.event),
      then: (d) async {
        for (final name in ['ok', 'already_used', 'ok']) {
          d.camera.emit('fake:$name');
          await settle(tester);
          await tester.pump(const Duration(seconds: 9));
        }
        await tester.tap(find.text('Mehr'));
        await settle(tester, 20);
      },
    );
  });

  testWidgets('doubles', skip: skipGoldens, (tester) async {
    ReconcileConflict conflict(String code, int hour, int minute, int here) =>
        ReconcileConflict(
          ticketId: code,
          reason: 'already_used',
          ticketCode: code,
          alreadyCheckedInAt: DateTime(2027, 1, 16, hour, minute),
          scannedAt: DateTime(2027, 1, 16, hour, here),
        );
    await picture(
      tester,
      'doubles',
      (d) => ConflictListScreen(
        result: ReconcileResult(
          acceptedCount: 21,
          conflicts: [
            conflict('TIX-AAAABBBBB7NE', 20, 41, 44),
            conflict('TIX-AAAABBBBB4TM', 20, 44, 52),
          ],
        ),
      ),
    );
  });

  // The two ways, the question for the place, and a pass at its place.
  Widget scanner(Door d) =>
      ScannerScreen(services: d.services, event: d.event);
  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(ValueKey(key)));
    await settle(tester);
  }

  for (final (suffix, scale) in [('', 1.0), ('_large', 2.0)]) {
    testWidgets('way out$suffix', skip: skipGoldens, (tester) async {
      await picture(
        tester,
        'scanning_out$suffix',
        scanner,
        exits: true,
        then: (_) => tapKey(tester, 'way_out'),
        scale: scale,
      );
    });

    testWidgets('front or back$suffix', skip: skipGoldens, (tester) async {
      await picture(
        tester,
        'places$suffix',
        scanner,
        passes: true,
        scale: scale,
      );
    });
  }

  testWidgets('way out, sideways', skip: skipGoldens, (tester) async {
    await picture(
      tester,
      'scanning_out_landscape',
      scanner,
      exits: true,
      then: (_) => tapKey(tester, 'way_out'),
      sideways: true,
    );
  });

  testWidgets('a pass backstage', skip: skipGoldens, (tester) async {
    await picture(
      tester,
      'scan_pass',
      scanner,
      passes: true,
      then: (door) async {
        await tapKey(tester, 'place_backstage');
        door.camera.emit('fake:pass_ok');
        await settle(tester);
      },
    );
  });

  // Every answer, above where the camera strip sits.
  for (final (name, outcome, _, _) in outcomes) {
    final file = name.replaceAll(' ', '_');
    for (final (suffix, scale) in [('', 1.0), ('_large', 2.0)]) {
      testWidgets('answer: $name$suffix', skip: skipGoldens, (tester) async {
        await picture(
          tester,
          'answer_$file$suffix',
          (d) => Column(
            children: [
              Expanded(
                child: Material(
                  child: ResultView(
                    outcome: outcome,
                    eventTitle: 'Pflasterkrawall',
                    now: DateTime(2027, 1, 16, 20, 44),
                    retrying: name == 'retrying',
                    onAction: () {},
                  ),
                ),
              ),
              const SizedBox(height: 196),
            ],
          ),
          scale: scale,
        );
      });
    }
  }
}

Widget _search(Door door) => NameOrCodeScreen(
  machine: DoorMachine(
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
  ),
  feedback: door.feedback,
);
