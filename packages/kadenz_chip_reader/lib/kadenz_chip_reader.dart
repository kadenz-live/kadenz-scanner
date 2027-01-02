/// Reads the 7-byte number of NTAG21x and MIFARE Ultralight chips, and nothing
/// else: no content of a chip, no bank card, no identity card, no phone.
library;

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// What the radio of this phone can do right now.
enum ChipRadio {
  /// No NFC, or a build that may not use it.
  none,

  /// NFC is there and switched off in the phone's settings.
  off,

  ready,
}

/// Something was held to the phone.
sealed class ChipTap {
  const ChipTap();
}

/// A chip that fits. [uid] is its number: 14 upper-case hex characters.
final class ChipRead extends ChipTap {
  const ChipRead(this.uid);

  final String uid;
}

/// A chip or card that does not fit. What it was is not passed on.
final class ChipRefused extends ChipTap {
  const ChipRefused();
}

/// 7 bytes, the first one 04 (NXP).
final RegExp _fits = RegExp(r'^04[0-9A-F]{12}$');

bool isChipNumber(String uid) => _fits.hasMatch(uid);

/// The number as the server knows it, or null if [bytes] are not one.
String? chipNumber(List<int> bytes) {
  final uid = bytes
      .map((byte) => byte.toRadixString(16).padLeft(2, '0'))
      .join()
      .toUpperCase();
  return isChipNumber(uid) ? uid : null;
}

abstract interface class ChipReader {
  Future<ChipRadio> radio();

  /// True where every reading is started by a button, because the system shows
  /// its own sheet for it (iPhone). There [start] and [stop] do nothing.
  bool get byButton;

  Stream<ChipTap> get taps;

  /// Reads whatever is held to the phone until [stop].
  Future<void> start();

  Future<void> stop();

  /// Opens the system's sheet for one chip, with [hint] on it. [done] and
  /// [unfit] are what the sheet says when it closes.
  Future<void> ask({
    required String hint,
    required String done,
    required String unfit,
  });
}

class NativeChipReader implements ChipReader {
  NativeChipReader();

  static const _channel = MethodChannel('kadenz_scanner/chips');

  final _taps = StreamController<ChipTap>.broadcast();
  bool _listening = false;

  @override
  bool get byButton => defaultTargetPlatform == TargetPlatform.iOS;

  @override
  Stream<ChipTap> get taps {
    _listen();
    return _taps.stream;
  }

  // Not in the constructor: the channel needs the binding, and the object is
  // made before it.
  void _listen() {
    if (_listening) return;
    _listening = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method != 'tap') throw MissingPluginException();
      final bytes = call.arguments;
      final uid = bytes is Uint8List ? chipNumber(bytes) : null;
      _taps.add(uid == null ? const ChipRefused() : ChipRead(uid));
    });
  }

  @override
  Future<ChipRadio> radio() async => switch (await _call<String>('radio')) {
    'ready' => ChipRadio.ready,
    'off' => ChipRadio.off,
    _ => ChipRadio.none,
  };

  @override
  Future<void> start() => byButton ? Future.value() : _call<void>('start');

  @override
  Future<void> stop() => byButton ? Future.value() : _call<void>('stop');

  @override
  Future<void> ask({
    required String hint,
    required String done,
    required String unfit,
  }) {
    _listen();
    return _call<void>('ask', {'hint': hint, 'done': done, 'unfit': unfit});
  }

  /// A radio that does not answer is a radio that is not there: the door goes
  /// on with the camera.
  Future<T?> _call<T>(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}
