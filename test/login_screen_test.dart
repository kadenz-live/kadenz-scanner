import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadenz_scanner/screens/login_screen.dart';
import 'package:kadenz_scanner/screens/no_door_view.dart';

import 'support/door.dart';

void main() {
  setUpAll(loadAppFonts);

  var signedIn = 0;

  Future<Door> show(
    WidgetTester tester, {
    bool relogin = false,
    String language = 'de',
  }) async {
    signedIn = 0;
    usePhone(tester);
    final door = Door.make(tester, signedIn: relogin);
    await tester.pumpWidget(
      inApp(
        LoginScreen(
          services: door.services,
          relogin: relogin,
          waiting: relogin ? 4 : 0,
          onSignedIn: (_) => signedIn++,
        ),
        language: language,
      ),
    );
    await settle(tester);
    return door;
  }

  Future<void> signIn(
    WidgetTester tester,
    String email, [
    String password = 'secret',
  ]) async {
    await tester.enterText(find.byType(TextField).first, email);
    await tester.enterText(find.byType(TextField).last, password);
    await tester.tap(find.byType(FilledButton));
    await settle(tester);
  }

  testWidgets('one question, two fields, one button', (tester) async {
    await show(tester);
    expect(find.text('Wer macht\ndie Tür?'), findsOneWidget);
    expect(
      find.text('Melde Dich mit Deinem Account bei Kadenz an.'),
      findsOneWidget,
    );
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text('Anmelden'), findsOneWidget);
    expect(find.text('Passwort vergessen'), findsOneWidget);
  });

  testWidgets('signs in', (tester) async {
    final door = await show(tester);
    await signIn(tester, '  senta@example.org ');
    expect(signedIn, 1);
    expect(await door.services.auth.token(), 'fake-token');
  });

  testWidgets('says when the password is wrong', (tester) async {
    await show(tester, language: 'en');
    await signIn(tester, 'senta@example.org', 'wrong');
    expect(find.text('Email or password is wrong.'), findsOneWidget);
    expect(signedIn, 0);
  });

  testWidgets('says when there is no network', (tester) async {
    final door = await show(tester);
    door.server.offline = true;
    await signIn(tester, 'senta@example.org');
    expect(
      find.text('Kein Netz. Zum Anmelden brauchst Du Netz.'),
      findsOneWidget,
    );
  });

  testWidgets('the password can be shown', (tester) async {
    await show(tester);
    TextField password() =>
        tester.widget<TextField>(find.byType(TextField).last);
    expect(password().obscureText, isTrue);
    await tester.tap(find.text('Zeigen'));
    await tester.pump();
    expect(password().obscureText, isFalse);
  });

  testWidgets('a forgotten password is a matter for the web', (tester) async {
    await show(tester);
    await tester.tap(find.text('Passwort vergessen'));
    await tester.pumpAndSettle();
    expect(find.textContaining('kadenz.live'), findsOneWidget);
  });

  testWidgets('the sixth digit sends the code by itself', (tester) async {
    await show(tester);
    await signIn(tester, 'code@example.org');
    expect(find.text('Noch sechs Ziffern.'), findsOneWidget);
    expect(signedIn, 0);

    await tester.enterText(find.byType(TextField), '12345');
    await settle(tester);
    expect(signedIn, 0);
    await tester.enterText(find.byType(TextField), '123456');
    await settle(tester);
    expect(signedIn, 1);
  });

  testWidgets('a wrong code empties the boxes and says so', (tester) async {
    await show(tester);
    await signIn(tester, 'code@example.org');
    await tester.enterText(find.byType(TextField), '000000');
    await settle(tester);

    expect(
      find.text('Der Code stimmt nicht. Nimm den neuen aus der App.'),
      findsOneWidget,
    );
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
  });

  testWidgets('the password is gone once the code is asked for', (
    tester,
  ) async {
    await show(tester);
    await signIn(tester, 'code@example.org');
    await tester.tap(find.text('Zurück'));
    await settle(tester);

    final password = tester.widget<TextField>(find.byType(TextField).last);
    expect(password.controller!.text, isEmpty);
  });

  testWidgets('"Anders bestätigen" takes a recovery code', (tester) async {
    await show(tester);
    await signIn(tester, 'code@example.org');
    await tester.tap(find.text('Wiederherstellungscode nehmen'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'abcd-efgh');
    await tester.tap(find.text('Bestätigen'));
    await settle(tester);
    expect(signedIn, 1);
  });

  testWidgets('"Zurück" leaves the code step', (tester) async {
    await show(tester);
    await signIn(tester, 'code@example.org');
    await tester.tap(find.text('Zurück'));
    await tester.pumpAndSettle();
    expect(find.text('Wer macht\ndie Tür?'), findsOneWidget);
  });

  testWidgets('with only a passkey it says to take another way', (
    tester,
  ) async {
    await show(tester);
    await signIn(tester, 'passkey@example.org');
    expect(find.text('Passkeys gehen hier noch nicht.'), findsOneWidget);
    expect(find.textContaining('Authenticator-App'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('down for no door: whom to ask, and what to tell them', (
    tester,
  ) async {
    final door = await show(tester);
    await signIn(tester, 'none@example.org');

    expect(find.byType(NoDoorView), findsOneWidget);
    expect(find.text('none@example.org'), findsOneWidget);
    expect(await door.services.auth.token(), isNull);
    await tester.tap(find.text('Noch mal nachsehen'));
    await settle(tester);
    expect(find.byType(NoDoorView), findsOneWidget);

    await tester.tap(find.text('Abmelden'));
    await settle(tester);
    expect(find.byType(NoDoorView), findsNothing);
  });

  testWidgets('after an ended session the address is filled in', (
    tester,
  ) async {
    await show(tester, relogin: true);
    expect(find.text('Melde Dich\nnoch mal an.'), findsOneWidget);
    expect(
      find.text(
        'Du bist abgemeldet. Eine Anmeldung hält 24 Stunden. '
        '4 Leute sind noch nicht nachgetragen. Das macht die App nach dem '
        'Anmelden.',
      ),
      findsOneWidget,
    );
    expect(find.text('senta@example.org'), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'secret');
    await tester.tap(find.text('Anmelden und weiterscannen'));
    await settle(tester);
    expect(signedIn, 1);
  });
}
