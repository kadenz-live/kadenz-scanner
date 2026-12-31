import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/brand.dart';

/// The largest font size up to [maxSize] at which [line] fits [maxWidth].
double fitSize(String line, TextStyle style, double maxWidth, double maxSize) {
  if (line.isEmpty || maxWidth <= 0) return maxSize;
  const probe = 100.0;
  final painter = TextPainter(
    text: TextSpan(
      text: line,
      style: style.copyWith(fontSize: probe),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  // Glyph widths do not scale quite linearly; two pixels of air.
  return math.min(maxSize, probe * (maxWidth - 2) / width);
}

/// Antonio headline that follows the text size of the phone as far as its
/// longest word still fits on one line. No word is ever cut or split.
class Headline extends StatelessWidget {
  const Headline(
    this.text, {
    super.key,
    this.size = 46,
    this.color,
    this.live = false,
  });

  final String text;
  final double size;
  final Color? color;

  /// Announced by a screen reader when it appears.
  final bool live;

  @override
  Widget build(BuildContext context) {
    final style = KadenzBrand.display(size, color: color);
    final wanted = MediaQuery.textScalerOf(context).scale(size);
    return Semantics(
      header: true,
      liveRegion: live,
      child: LayoutBuilder(
        builder: (context, box) {
          var fitted = wanted;
          for (final word in text.split(RegExp(r'\s+'))) {
            fitted = fitSize(word, style, box.maxWidth, fitted);
          }
          return Text(
            text,
            textScaler: TextScaler.noScaling,
            style: style.copyWith(fontSize: fitted),
          );
        },
      ),
    );
  }
}

/// A short screen: [top] at the top, [bottom] in reach of the thumb. Scrolls
/// as one once large text no longer fits.
class DoorPage extends StatelessWidget {
  const DoorPage({
    super.key,
    required this.top,
    this.bottom = const [],
    this.padding = const EdgeInsets.fromLTRB(24, 16, 24, 20),
  });

  final List<Widget> top;
  final List<Widget> bottom;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => SafeArea(
    child: LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        padding: padding,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: math.max(0, box.maxHeight - padding.vertical),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: top,
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: bottom,
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
