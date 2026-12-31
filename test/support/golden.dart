// Golden pictures: the phone of the design, with its safe areas and fonts.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'door.dart';

/// Text rendering differs slightly between machines of the same platform.
class TolerantComparator extends LocalFileComparator {
  TolerantComparator(super.testFile);

  static const double tolerance = 0.005;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    if (result.passed || result.diffPercent <= tolerance) return true;
    throw FlutterError(await generateFailureOutput(result, golden, basedir));
  }
}

/// Pictures are drawn and compared on macOS only; other platforms draw text
/// differently.
final bool skipGoldens = !Platform.isMacOS;

void useDesignPhone(WidgetTester tester) {
  usePhone(tester);
  tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
  tester.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
}

/// Decodes the pictures on screen, which the test's fake time would not.
Future<void> loadImages(WidgetTester tester) async {
  await tester.runAsync(() async {
    for (final element in find.byType(Image).evaluate()) {
      await precacheImage((element.widget as Image).image, element);
    }
  });
  await tester.pump();
}
