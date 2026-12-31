import 'dart:async';

import 'package:flutter/services.dart';

import '../audio/scan_audio.dart';
import '../scanning/verdict.dart';

/// One sound and one vibration pattern per [Tone], so that the answer is felt
/// and heard without looking.
///
/// | tone    | sound               | vibration    |
/// |---------|---------------------|--------------|
/// | yes     | one bright tone     | once, short  |
/// | already | two equal tones     | twice, short |
/// | no      | one low, long tone  | once, long   |
/// | open    | three quiet tones   | three, short |
class DoorFeedback {
  DoorFeedback({this._audio, this.gap = const Duration(milliseconds: 140)});

  ScanAudio? _audio;
  final Duration gap;

  Future<void> play(Tone tone) async {
    final audio = _audio ??= ScanAudio();
    unawaited(switch (tone) {
      Tone.yes => audio.playSuccess(),
      Tone.already => audio.playAlready(),
      Tone.no => audio.playFail(),
      Tone.open => audio.playOpen(),
    });
    switch (tone) {
      case Tone.yes:
        await HapticFeedback.mediumImpact();
      case Tone.already:
        await _pulses(2, HapticFeedback.mediumImpact);
      case Tone.no:
        await HapticFeedback.vibrate();
      case Tone.open:
        await _pulses(3, HapticFeedback.lightImpact);
    }
  }

  Future<void> _pulses(int count, Future<void> Function() pulse) async {
    for (var i = 0; i < count; i++) {
      if (i > 0) await Future<void>.delayed(gap);
      await pulse();
    }
  }
}
