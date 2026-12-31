import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kadenz_scanner/theme/brand.dart';

double contrast(Color a, Color b) {
  final x = a.computeLuminance(), y = b.computeLuminance();
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

/// [top] with its alpha, over [bottom].
Color over(Color top, Color bottom) => Color.alphaBlend(top, bottom);

void main() {
  group('KadenzBrand', () {
    test('uses the colours of the design', () {
      expect(KadenzBrand.ink.toARGB32(), 0xFF1C1C1C);
      expect(KadenzBrand.paper.toARGB32(), 0xFFF4F2EC);
      expect(KadenzBrand.bronze.toARGB32(), 0xFFC8A56F);
      expect(KadenzBrand.yesGround.toARGB32(), 0xFF9BD67F);
      expect(KadenzBrand.alreadyGround.toARGB32(), 0xFFF2B52B);
      expect(KadenzBrand.noGround.toARGB32(), 0xFF7D1522);
    });

    test('every text and ground pair is at least 4.5 to 1', () {
      const pairs = [
        (KadenzBrand.yesText, KadenzBrand.yesGround),
        (KadenzBrand.alreadyText, KadenzBrand.alreadyGround),
        (KadenzBrand.noText, KadenzBrand.noGround),
        (KadenzBrand.openText, KadenzBrand.openGround),
        (KadenzBrand.paper, KadenzBrand.ink),
        (KadenzBrand.soft, KadenzBrand.ink),
        (KadenzBrand.muted, KadenzBrand.ink),
        (KadenzBrand.bronze, KadenzBrand.ink),
        (KadenzBrand.muted, KadenzBrand.card),
        (KadenzBrand.alreadyGround, KadenzBrand.ink),
        (KadenzBrand.onPaper, KadenzBrand.muted),
      ];
      for (final (text, ground) in pairs) {
        expect(
          contrast(text, ground),
          greaterThanOrEqualTo(4.5),
          reason: '$text on $ground',
        );
      }
    });

    test('camera scrims keep text readable over a white image', () {
      for (final scrim in const [
        KadenzBrand.cameraScrim,
        KadenzBrand.cameraScrimLight,
        KadenzBrand.cameraBar,
      ]) {
        expect(
          contrast(KadenzBrand.paper, over(scrim, Colors.white)),
          greaterThanOrEqualTo(4.5),
          reason: '$scrim',
        );
      }
    });

    test('the theme is dark, with Inter for text', () {
      final theme = KadenzBrand.theme();
      expect(theme.brightness, Brightness.dark);
      expect(theme.scaffoldBackgroundColor, KadenzBrand.ink);
      expect(theme.textTheme.bodyMedium!.fontFamily, 'Inter');
    });
  });
}
