import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../audio/scan_audio.dart';
import '../scanning/verdict.dart';

/// One sound and one vibration pattern per [Tone], so that the answer is felt
/// and heard without looking.
///
/// | tone    | sound               | vibration (Android) |
/// |---------|---------------------|---------------------|
/// | yes     | one bright tone     | 1 x 80 ms           |
/// | already | two equal tones     | 2 x 150 ms          |
/// | no      | one low, long tone  | 1 x 600 ms          |
/// | open    | three quiet tones   | 3 x 80 ms           |
///
/// Android gets these lengths from the app's own channel to the vibrator.
/// Elsewhere, and where the channel is missing, the system's haptics stand in.
class DoorFeedback {
  DoorFeedback({this._audio, this.gap = const Duration(milliseconds: 140)});

  ScanAudio? _audio;
  final Duration gap;

  static const MethodChannel vibration = MethodChannel(
    'kadenz_scanner/vibration',
  );

  /// Milliseconds: a pause, then on and off in turn.
  static const Map<Tone, List<int>> patterns = {
    Tone.yes: [0, 80],
    Tone.already: [0, 150, 100, 150],
    Tone.no: [0, 600],
    Tone.open: [0, 80, 100, 80, 100, 80],
  };

  Future<bool> _vibratePattern(Tone tone) async {
    if (defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      final done = await vibration.invokeMethod<bool>('vibrate', {
        'timings': patterns[tone],
      });
      return done ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> play(Tone tone) async {
    final audio = _audio ??= ScanAudio();
    unawaited(switch (tone) {
      Tone.yes => audio.playSuccess(),
      Tone.already => audio.playAlready(),
      Tone.no => audio.playFail(),
      Tone.open => audio.playOpen(),
    });
    if (await _vibratePattern(tone)) return;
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
