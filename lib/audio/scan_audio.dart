import 'package:audioplayers/audioplayers.dart';

/// Plays short audio cues for the scanner result panel.
///
/// Four cues are bundled, one per kind of answer: `success.m4a` (a short high
/// beep, 1100 Hz), `fail.m4a` (a longer low one, 220 Hz), and `already.wav`
/// and `open.wav`, which `tool/make_sounds.py` writes. Door staff can tell
/// them apart without looking.
///
/// Each play allocates its own `AudioPlayer` instance — the cues are short
/// enough that overlapping presses simply layer (a rapid double-scan plays
/// twice without the second tap silencing the first). The instance is
/// disposed automatically once playback completes via `release: low_latency`
/// semantics: we set `setReleaseMode(ReleaseMode.release)` so the player
/// tears itself down after the source finishes.
///
/// Failure is silent: if the platform refuses audio (no entitlement, missing
/// asset, AVAudioSession contention), the haptic + visual panel still carry
/// the result and the scan flow is uninterrupted.
class ScanAudio {
  ScanAudio({AudioPlayer Function()? playerFactory})
    : _playerFactory = playerFactory ?? AudioPlayer.new;

  final AudioPlayer Function() _playerFactory;

  Future<void> playSuccess() => _play('sounds/success.m4a');
  Future<void> playFail() => _play('sounds/fail.m4a');

  /// Two equal tones: already in.
  Future<void> playAlready() => _play('sounds/already.wav');

  /// Three quiet tones: not checked.
  Future<void> playOpen() => _play('sounds/open.wav');

  Future<void> _play(String assetPath) async {
    try {
      final player = _playerFactory();
      await player.setReleaseMode(ReleaseMode.release);
      await player.play(AssetSource(assetPath));
    } catch (_) {
      // Intentional: audio is an enhancement, not a guard. The haptic +
      // result panel are the load-bearing feedback channels.
    }
  }
}
