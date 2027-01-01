import 'dart:async';

import 'package:kadenz_chip_reader/kadenz_chip_reader.dart';

/// A radio without a phone, for the development fake and for tests.
class FakeChipReader implements ChipReader {
  FakeChipReader({this.state = ChipRadio.ready, this.byButton = false});

  /// Invented numbers.
  static const String chip = '04A1A2A3A4A5A6';
  static const String otherChip = '04B1B2B3B4B5B6';

  ChipRadio state;

  @override
  final bool byButton;

  final StreamController<ChipTap> _taps = StreamController<ChipTap>.broadcast();

  /// Whether reading is on, and how often the sheet of an iPhone was asked for.
  bool reading = false;
  int asked = 0;

  /// What the last sheet said.
  String? hint;

  /// Holds [uid] to the phone; null is something that does not fit.
  void hold(String? uid) =>
      _taps.add(uid == null ? const ChipRefused() : ChipRead(uid));

  @override
  Stream<ChipTap> get taps => _taps.stream;

  @override
  Future<ChipRadio> radio() async => state;

  @override
  Future<void> start() async => reading = true;

  @override
  Future<void> stop() async => reading = false;

  @override
  Future<void> ask({
    required String hint,
    required String done,
    required String unfit,
  }) async {
    asked++;
    this.hint = hint;
  }
}
