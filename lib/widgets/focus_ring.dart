import 'package:flutter/material.dart';

import '../theme/brand.dart';

/// A bronze outline, with a gap, around the control that has the focus of a
/// keyboard or switch. It is painted outside the child and takes no room.
class FocusRing extends StatefulWidget {
  const FocusRing({super.key, required this.child, this.radius = 999});

  final Widget child;

  /// Corner radius of the control; the default follows a pill.
  final double radius;

  static const double width = 3;
  static const double gap = 3;

  @override
  State<FocusRing> createState() => _FocusRingState();
}

class _FocusRingState extends State<FocusRing> {
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addHighlightModeListener(_modeChanged);
  }

  void _modeChanged(FocusHighlightMode mode) {
    if (mounted && _focused) setState(() {});
  }

  @override
  void dispose() {
    FocusManager.instance.removeHighlightModeListener(_modeChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    includeSemantics: false,
    onFocusChange: (focused) => setState(() => _focused = focused),
    child: CustomPaint(
      foregroundPainter:
          _focused &&
              FocusManager.instance.highlightMode ==
                  FocusHighlightMode.traditional
          ? FocusRingPainter(widget.radius)
          : null,
      child: widget.child,
    ),
  );
}

class FocusRingPainter extends CustomPainter {
  const FocusRingPainter(this.radius);

  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    const out = FocusRing.gap + FocusRing.width / 2;
    final rect = (Offset.zero & size).inflate(out);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, Radius.circular(radius + out)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = FocusRing.width
        ..color = KadenzBrand.bronze,
    );
  }

  @override
  bool shouldRepaint(FocusRingPainter old) => old.radius != radius;
}
