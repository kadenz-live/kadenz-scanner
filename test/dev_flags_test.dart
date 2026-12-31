import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kadenz_scanner/dev/dev_flags.dart';

void main() {
  test('the development fake is off unless asked for', () {
    expect(kUseFakeServer, isFalse);
  });

  test('the flag cannot be true in a release build', () {
    // The constant must stay tied to the build mode; a release build compiles
    // `!kReleaseMode` to false and drops the fake.
    final source = File('lib/dev/dev_flags.dart').readAsStringSync();
    expect(
      source.replaceAll(RegExp(r'\s+'), ' '),
      contains(
        "const bool kUseFakeServer = !kReleaseMode && bool.fromEnvironment('KADENZ_FAKE_SERVER');",
      ),
    );
  });

  test('only the entry point reaches the fake', () {
    final importers = Directory('lib')
        .listSync(recursive: true)
        .whereType<File>()
        .where(
          (f) => f.path.endsWith('.dart') && !f.path.startsWith('lib/dev/'),
        )
        .where((f) => f.readAsStringSync().contains("dev/fake_"))
        .map((f) => f.path);
    expect(importers, ['lib/main.dart']);
  });
}
