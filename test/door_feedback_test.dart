import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadenz_scanner/audio/scan_audio.dart';
import 'package:kadenz_scanner/feedback/door_feedback.dart';
import 'package:kadenz_scanner/scanning/verdict.dart';

class _Audio extends ScanAudio {
  _Audio() : super(playerFactory: AudioPlayer.new);
  final List<String> played = [];

  @override
  Future<void> playSuccess() async => played.add('success');
  @override
  Future<void> playFail() async => played.add('fail');
  @override
  Future<void> playAlready() async => played.add('already');
  @override
  Future<void> playOpen() async => played.add('open');
}

void main() {
  testWidgets('each kind of answer has its own sound and vibration', (
    tester,
  ) async {
    final buzzes = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') buzzes.add(call.arguments);
        return null;
      },
    );
    final audio = _Audio();
    final feedback = DoorFeedback(audio: audio, gap: Duration.zero);

    for (final (tone, sound, pulses) in [
      (Tone.yes, 'success', ['HapticFeedbackType.mediumImpact']),
      (
        Tone.already,
        'already',
        ['HapticFeedbackType.mediumImpact', 'HapticFeedbackType.mediumImpact'],
      ),
      (Tone.no, 'fail', [null]),
      (Tone.open, 'open', List.filled(3, 'HapticFeedbackType.lightImpact')),
    ]) {
      buzzes.clear();
      final played = feedback.play(tone);
      await tester.pump(const Duration(milliseconds: 10));
      await played;
      expect(audio.played.last, sound);
      expect(buzzes, pulses, reason: tone.name);
    }
  });

  test('the two new sounds are bundled beside the existing ones', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final name in ['success.m4a', 'fail.m4a', 'already.wav', 'open.wav']) {
      final data = await rootBundle.load('assets/sounds/$name');
      expect(data.lengthInBytes, greaterThan(1000), reason: name);
    }
  });
}
