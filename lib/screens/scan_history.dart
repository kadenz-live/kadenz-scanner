import 'package:flutter/foundation.dart';

import '../scanning/verdict.dart';

/// One row of "recent": a time and an answer. Never a name: the list stays on
/// screen while other guests stand in front of it.
@immutable
class ScanHistoryEntry {
  const ScanHistoryEntry({required this.verdict, required this.at});

  final Verdict verdict;
  final DateTime at;
}

/// The last answers, newest first.
class ScanHistory {
  ScanHistory({this.capacity = 5});

  final int capacity;
  final List<ScanHistoryEntry> _entries = <ScanHistoryEntry>[];

  List<ScanHistoryEntry> get entries => List.unmodifiable(_entries);
  int get length => _entries.length;
  bool get isEmpty => _entries.isEmpty;

  void push(Verdict verdict, DateTime at) {
    _entries.insert(0, ScanHistoryEntry(verdict: verdict, at: at));
    if (_entries.length > capacity) {
      _entries.removeRange(capacity, _entries.length);
    }
  }

  void clear() => _entries.clear();
}
