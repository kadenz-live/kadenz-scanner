// The whole app, from its entry widget.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadenz_scanner/main.dart';
import 'package:kadenz_scanner/screens/login_screen.dart';
import 'package:kadenz_scanner/screens/scanner_screen.dart';
import 'package:kadenz_scanner/theme/brand.dart';

import 'support/door.dart';

void main() {
  setUpAll(loadAppFonts);

  testWidgets('signed out, it opens the sign-in, with no server settings', (
    tester,
  ) async {
    usePhone(tester);
    final door = Door.make(tester, signedIn: false);
    await tester.pumpWidget(KadenzScannerApp(services: door.services));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.byIcon(Icons.settings_outlined), findsNothing);
    expect(find.textContaining('http'), findsNothing);
  });

  testWidgets('from sign-in to the first scanned ticket', (tester) async {
    usePhone(tester);
    tester.platformDispatcher.localesTestValue = const [Locale('de', 'DE')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    final door = Door.make(tester, signedIn: false);
    await tester.pumpWidget(KadenzScannerApp(services: door.services));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    await tester.enterText(find.byType(TextField).first, 'senta@example.org');
    await tester.enterText(find.byType(TextField).last, 'secret');
    await tester.tap(find.text('Anmelden'));
    await settle(tester);
    await tester.tap(find.text('Pflasterkrawall'));
    await settle(tester);
    expect(find.byType(ScannerScreen), findsOneWidget);
    door.camera.emit('fake:ok');
    await settle(tester);

    expect(find.text('JA'), findsOneWidget);
    expect(find.text('138 drin', findRichText: true), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
  });

  testWidgets('text is never scaled past twice its size', (tester) async {
    usePhone(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final door = Door.make(tester, signedIn: false);
    await tester.pumpWidget(KadenzScannerApp(services: door.services));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));

    final context = tester.element(find.byType(LoginScreen));
    expect(MediaQuery.textScalerOf(context).scale(10), 20);
  });

  testWidgets('a cover lies over the app while it is not in front', (
    tester,
  ) async {
    usePhone(tester);
    final door = Door.make(tester, signedIn: false);
    await tester.pumpWidget(KadenzScannerApp(services: door.services));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    final cover = find.byWidgetPredicate(
      (w) => w is ColoredBox && w.color == KadenzBrand.logoGround,
    );
    expect(cover, findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(cover, findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(cover, findsNothing);
  });

  testWidgets('a refused build says so and offers nothing', (tester) async {
    usePhone(tester);
    tester.platformDispatcher.localesTestValue = const [Locale('de', 'DE')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(const RefusedBuildApp());
    await tester.pump();

    expect(
      find.text(
        'Diese Version der App ist nicht sicher und startet nicht. '
        'Lade die neue Version.',
      ),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsNothing);
  });

  test('the licences of the two typefaces are registered', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final entries = await fontLicences().toList();
    expect(entries.map((e) => e.packages.single), ['Antonio', 'Inter']);
    for (final LicenseEntry entry in entries) {
      expect(
        entry.paragraphs.map((p) => p.text).join(' '),
        contains('SIL OPEN FONT LICENSE'),
      );
    }
  });
}
