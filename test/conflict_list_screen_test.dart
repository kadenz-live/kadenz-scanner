import 'package:flutter_test/flutter_test.dart';
import 'package:kadenz_scanner/models/reconcile_result.dart';
import 'package:kadenz_scanner/screens/conflict_list_screen.dart';

import 'support/door.dart';

void main() {
  ReconcileConflict conflict(String reason, String code) => ReconcileConflict(
    ticketId: 'id-$code',
    reason: reason,
    ticketCode: code,
    scannedAt: DateTime(2027, 1, 16, 20, 44),
    alreadyCheckedInAt: reason == 'already_used'
        ? DateTime(2027, 1, 16, 20, 41)
        : null,
    alreadyCheckedInBy: 'Somebody Named · door-b',
  );

  testWidgets('a double shows when, where and the end of the code, no name', (
    tester,
  ) async {
    usePhone(tester);
    await tester.pumpWidget(
      inApp(
        ConflictListScreen(
          result: ReconcileResult(
            acceptedCount: 21,
            conflicts: [
              conflict('already_used', 'TIX-AAAABBBBB7NE'),
              conflict('already_used', 'TIX-AAAABBBBB4TM'),
            ],
          ),
        ),
      ),
    );

    expect(
      find.text('21 sind nachgetragen.\n2 waren doppelt.'),
      findsOneWidget,
    );
    expect(find.text('Ticket …\u20607NE'), findsOneWidget);
    expect(find.text('20:41 Uhr an einem anderen Handy'), findsNWidgets(2));
    expect(find.text('20:44 Uhr hier'), findsNWidgets(2));
    expect(find.textContaining('Somebody'), findsNothing);
    expect(find.text('Weiterscannen'), findsOneWidget);
  });

  testWidgets('other refusals are counted apart and say why', (tester) async {
    usePhone(tester);
    await tester.pumpWidget(
      inApp(
        ConflictListScreen(
          result: ReconcileResult(
            acceptedCount: 1,
            conflicts: [
              conflict('not_eligible', 'TIX-1'),
              conflict('door_closed', 'TIX-2'),
              conflict('unknown', 'TIX-3'),
              conflict('something_later', 'TIX-4'),
            ],
          ),
        ),
        language: 'en',
      ),
    );

    expect(find.text('1 logged.\n4 were refused.'), findsOneWidget);
    for (final reason in [
      'Not valid',
      'Wrong day',
      'Unknown ticket',
      'Not accepted',
    ]) {
      expect(find.text(reason, skipOffstage: false), findsOneWidget);
    }
  });
}
