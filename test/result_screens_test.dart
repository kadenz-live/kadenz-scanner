// Every answer, in German and English, with normal and with large text.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadenz_scanner/scanning/verdict.dart';
import 'package:kadenz_scanner/screens/result_view.dart';

import 'support/door.dart';
import 'support/outcomes.dart';

void main() {
  setUpAll(loadAppFonts);

  Widget view(
    Outcome outcome, {
    required String language,
    double scale = 1,
    bool retrying = false,
  }) => inApp(
    // The panel is what the screen has above the camera strip.
    Column(
      children: [
        Expanded(
          child: Material(
            child: ResultView(
              outcome: outcome,
              eventTitle: 'Pflasterkrawall',
              now: DateTime(2027, 1, 16, 20, 44),
              retrying: retrying,
              onAction: () {},
            ),
          ),
        ),
        const SizedBox(height: 196),
      ],
    ),
    language: language,
    textScale: scale,
  );

  for (final (name, outcome, german, english) in outcomes) {
    for (final (language, expected) in [('de', german), ('en', english)]) {
      testWidgets('$name in $language', (tester) async {
        usePhone(tester);
        await tester.pumpWidget(
          view(outcome, language: language, retrying: name == 'retrying'),
        );
        await tester.pump();

        for (final text in expected) {
          expect(find.text(text), findsOneWidget, reason: text);
        }
        expectNoCutWords(tester);
      });

      testWidgets('$name in $language at twice the text size', (tester) async {
        usePhone(tester);
        await tester.pumpWidget(
          view(
            outcome,
            language: language,
            scale: 2,
            retrying: name == 'retrying',
          ),
        );
        await tester.pump();

        expect(tester.takeException(), isNull);
        for (final text in expected) {
          expect(find.text(text), findsOneWidget, reason: text);
        }
        expectNoCutWords(tester);
      });
    }
  }

  testWidgets('text is at least 4.5 to 1 on every ground', (tester) async {
    usePhone(tester);
    final handle = tester.ensureSemantics();
    for (final verdict in Verdict.values) {
      await tester.pumpWidget(
        view(
          outcomes.firstWhere((o) => o.$2.verdict == verdict).$2,
          language: 'de',
        ),
      );
      await expectLater(tester, meetsGuideline(textContrastGuideline));
    }
    handle.dispose();
  });

  testWidgets('a screen reader hears the whole answer at once', (tester) async {
    usePhone(tester);
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      view(outcomes.firstWhere((o) => o.$1 == 'already in').$2, language: 'de'),
    );

    final node = tester.getSemantics(
      find.byKey(const ValueKey('announcement_0')),
    );
    expect(node.flagsCollection.isLiveRegion, isTrue);
    expect(
      node.label,
      'SCHON DRIN. Seit 20:41 Uhr. Mirko Tarnow, Ticket 1. '
      '„Mit dem Ticket ist schon jemand drin. Hast Du noch eins?“. '
      'Stempel auf der Hand? Dann rein.',
    );
    handle.dispose();
  });
}
