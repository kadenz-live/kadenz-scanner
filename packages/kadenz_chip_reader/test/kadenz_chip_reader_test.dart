import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadenz_chip_reader/kadenz_chip_reader.dart';

const _channel = MethodChannel('kadenz_scanner/chips');
final _invented = Uint8List.fromList([4, 0xA1, 0xA2, 0xA3, 0xA4, 0xA5, 0xA6]);

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;

  Future<void> native(Object? arguments) => messenger.handlePlatformMessage(
    _channel.name,
    const StandardMethodCodec().encodeMethodCall(MethodCall('tap', arguments)),
    (_) {},
  );

  tearDown(() => messenger.setMockMethodCallHandler(_channel, null));

  test('the number is 14 upper-case hex characters', () {
    expect(chipNumber(_invented), '04A1A2A3A4A5A6');
  });

  test('only seven bytes from NXP are a number', () {
    expect(chipNumber([5, 1, 2, 3, 4, 5, 6]), isNull);
    expect(chipNumber([4, 1, 2, 3]), isNull);
    expect(chipNumber([4, 1, 2, 3, 4, 5, 6, 7, 8, 9]), isNull);
    expect(isChipNumber('04a1a2a3a4a5a6'), isFalse);
  });

  test('a build without the native part has no radio', () async {
    final reader = NativeChipReader();
    expect(await reader.radio(), ChipRadio.none);
    await reader.start();
    await reader.stop();
  });

  test('the radio answers ready, off and none', () async {
    var answer = 'ready';
    messenger.setMockMethodCallHandler(_channel, (_) async => answer);
    final reader = NativeChipReader();
    expect(await reader.radio(), ChipRadio.ready);
    answer = 'off';
    expect(await reader.radio(), ChipRadio.off);
    answer = 'none';
    expect(await reader.radio(), ChipRadio.none);
  });

  test('a chip comes in as a number, anything else as refused', () async {
    final taps = <ChipTap>[];
    final reader = NativeChipReader();
    final listening = reader.taps.listen(taps.add);
    await native(_invented);
    await native(null);
    await native(Uint8List.fromList([5, 1, 2, 3, 4, 5, 6]));
    await pumpEventQueue();
    expect(taps, [isA<ChipRead>(), isA<ChipRefused>(), isA<ChipRefused>()]);
    expect((taps.first as ChipRead).uid, '04A1A2A3A4A5A6');
    await listening.cancel();
  });

  test('an iPhone reads by button only', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      return null;
    });
    final reader = NativeChipReader();
    expect(reader.byButton, isTrue);
    await reader.start();
    await reader.ask(hint: 'a', done: 'b', unfit: 'c');
    expect(calls.map((call) => call.method), ['ask']);
    expect(calls.single.arguments, {'hint': 'a', 'done': 'b', 'unfit': 'c'});
  });
}
