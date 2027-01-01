import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../camera/scan_camera.dart';
import 'fake_chip_reader.dart';
import 'fake_server.dart';

/// The camera of the development fake: one button per answer.
class FakeCamera implements ScanCamera {
  FakeCamera(this.server, {this.chips});

  /// Its network can be cut from the preview.
  final FakeServer server;

  /// Made-up chips to hold to the phone.
  final FakeChipReader? chips;

  final ValueNotifier<ScanCameraStatus> _status = ValueNotifier(
    const ScanCameraStatus(torch: ScanTorch.off),
  );
  final StreamController<String> _payloads =
      StreamController<String>.broadcast();

  @override
  ValueListenable<ScanCameraStatus> get status => _status;

  @override
  Stream<String> get payloads => _payloads.stream;

  @override
  Future<void> start() async =>
      _status.value = _status.value.copyWith(isRunning: true);

  @override
  Future<void> stop() async =>
      _status.value = _status.value.copyWith(isRunning: false);

  @override
  Future<void> toggleTorch() async => _status.value = _status.value.copyWith(
    torch: _status.value.torch == ScanTorch.on ? ScanTorch.off : ScanTorch.on,
  );

  @override
  Future<void> switchCamera() async => _status.value = _status.value.copyWith(
    facing: _status.value.facing == ScanCameraFacing.back
        ? ScanCameraFacing.front
        : ScanCameraFacing.back,
  );

  @override
  Future<void> dispose() async {
    await _payloads.close();
    _status.dispose();
  }

  @override
  Widget buildPreview(BuildContext context) => ColoredBox(
    color: const Color(0xFF101010),
    child: LayoutBuilder(
      builder: (context, box) => Center(
        child: SingleChildScrollView(
          padding: box.maxHeight > 400
              ? const EdgeInsets.fromLTRB(16, 220, 16, 140)
              : const EdgeInsets.all(8),
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            children: [
              FilledButton(
                onPressed: () => server.offline = !server.offline,
                child: const Text('network on/off'),
              ),
              if (chips case final chips?) ...[
                OutlinedButton(
                  // Late enough to open the sheet that ties it.
                  onPressed: () => Timer(
                    const Duration(seconds: 4),
                    () => chips.hold(FakeChipReader.chip),
                  ),
                  child: const Text('chip in 4 s'),
                ),
                OutlinedButton(
                  onPressed: () => chips.hold(FakeChipReader.chip),
                  child: const Text('chip'),
                ),
                OutlinedButton(
                  onPressed: () => chips.hold(FakeChipReader.otherChip),
                  child: const Text('other chip'),
                ),
              ],
              for (final name in FakeServer.payloads)
                OutlinedButton(
                  onPressed: () => _payloads.add('fake:$name'),
                  child: Text(name),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
