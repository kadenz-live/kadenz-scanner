import 'package:flutter_test/flutter_test.dart';
import 'package:kadenz_scanner/scanning/verdict.dart';
import 'package:kadenz_scanner/screens/scan_history.dart';

void main() {
  final at = DateTime(2027, 1, 16, 20, 44);

  group('ScanHistory', () {
    test('starts empty', () {
      final history = ScanHistory();
      expect(history.isEmpty, isTrue);
      expect(history.entries, isEmpty);
    });

    test('keeps the newest first, with time and answer', () {
      final history = ScanHistory()
        ..push(Verdict.yes, at)
        ..push(Verdict.alreadyIn, at.add(const Duration(minutes: 1)));
      expect(history.entries.map((e) => e.verdict), [
        Verdict.alreadyIn,
        Verdict.yes,
      ]);
      expect(history.entries.last.at, at);
    });

    test('keeps only as many as it can show', () {
      final history = ScanHistory(capacity: 2)
        ..push(Verdict.yes, at)
        ..push(Verdict.noTicket, at)
        ..push(Verdict.notValid, at);
      expect(history.entries.map((e) => e.verdict), [
        Verdict.notValid,
        Verdict.noTicket,
      ]);
    });

    test('clear empties it', () {
      final history = ScanHistory()..push(Verdict.yes, at);
      history.clear();
      expect(history.length, 0);
    });
  });
}
