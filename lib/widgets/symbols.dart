import 'package:flutter/material.dart';

/// The line icons of the design, drawn on a 24 x 24 grid.
enum Symbol {
  back(2.4),
  torch(2),
  search(2),
  menu(2),
  check(4),
  smallCheck(3),
  clock(3),
  cross(4),
  wifiOff(2),
  question(3.6),
  speaker(2),
  backspace(2),
  enter(2.4),
  leave(2.4),
  door(2),
  curtain(2),
  camera(2);

  const Symbol(this.stroke);
  final double stroke;

  Path path() {
    final p = Path();
    switch (this) {
      case Symbol.back:
        p
          ..moveTo(15, 5)
          ..lineTo(8, 12)
          ..lineTo(15, 19);
      case Symbol.torch:
        p
          ..moveTo(7, 3)
          ..lineTo(17, 3)
          ..lineTo(17, 7)
          ..lineTo(14.5, 10)
          ..lineTo(14.5, 21)
          ..lineTo(9.5, 21)
          ..lineTo(9.5, 10)
          ..lineTo(7, 7)
          ..close()
          ..moveTo(12, 13)
          ..lineTo(12, 15);
      case Symbol.search:
        p
          ..addOval(
            Rect.fromCircle(center: const Offset(10.5, 10.5), radius: 6.5),
          )
          ..moveTo(15.5, 15.5)
          ..lineTo(21, 21);
      case Symbol.menu:
        for (final y in const [7.0, 12.0, 17.0]) {
          p
            ..moveTo(4, y)
            ..lineTo(20, y);
        }
      case Symbol.check:
        p
          ..moveTo(3, 13)
          ..lineTo(9, 19)
          ..lineTo(21, 5);
      case Symbol.smallCheck:
        p
          ..moveTo(4, 13)
          ..lineTo(9, 18)
          ..lineTo(20, 6);
      case Symbol.clock:
        p
          ..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 9.5))
          ..moveTo(12, 6)
          ..lineTo(12, 12.5)
          ..lineTo(16, 15);
      case Symbol.cross:
        p
          ..moveTo(4.5, 4.5)
          ..lineTo(19.5, 19.5)
          ..moveTo(19.5, 4.5)
          ..lineTo(4.5, 19.5);
      case Symbol.wifiOff:
        p
          ..moveTo(3, 3)
          ..lineTo(21, 21)
          ..moveTo(5, 12)
          ..quadraticBezierTo(6.9, 10.4, 9, 9.6)
          ..moveTo(2, 8.5)
          ..quadraticBezierTo(3.8, 7, 6, 6)
          ..moveTo(12, 5)
          ..cubicTo(16, 5, 19.5, 6.3, 22, 8.5)
          ..moveTo(15, 10.2)
          ..quadraticBezierTo(17.3, 10.8, 19, 12)
          ..moveTo(12, 18.5)
          ..lineTo(12, 18.8);
      case Symbol.question:
        p
          ..moveTo(7, 8.2)
          ..cubicTo(7, 5, 9, 3.3, 12, 3.3)
          ..cubicTo(15, 3.3, 17, 5, 17, 7.8)
          ..cubicTo(17, 11.2, 12, 11.5, 12, 15.2)
          ..moveTo(12, 20.4)
          ..lineTo(12, 20.7);
      case Symbol.speaker:
        p
          ..moveTo(4, 9)
          ..lineTo(4, 15)
          ..lineTo(8, 15)
          ..lineTo(13, 19)
          ..lineTo(13, 5)
          ..lineTo(8, 9)
          ..close()
          ..moveTo(17, 9)
          ..cubicTo(18.5, 11, 18.5, 13, 17, 15);
      case Symbol.backspace:
        p
          ..moveTo(8, 5)
          ..lineTo(21, 5)
          ..lineTo(21, 19)
          ..lineTo(8, 19)
          ..lineTo(2, 12)
          ..close();
      // An arrow into the frame, and one out of it.
      case Symbol.enter:
        p
          ..moveTo(13, 4)
          ..lineTo(20, 4)
          ..lineTo(20, 20)
          ..lineTo(13, 20)
          ..moveTo(3, 12)
          ..lineTo(14, 12)
          ..moveTo(10, 8)
          ..lineTo(14, 12)
          ..lineTo(10, 16);
      case Symbol.leave:
        p
          ..moveTo(11, 4)
          ..lineTo(4, 4)
          ..lineTo(4, 20)
          ..lineTo(11, 20)
          ..moveTo(9, 12)
          ..lineTo(21, 12)
          ..moveTo(17, 8)
          ..lineTo(21, 12)
          ..lineTo(17, 16);
      case Symbol.door:
        p
          ..moveTo(3, 21)
          ..lineTo(21, 21)
          ..moveTo(6, 21)
          ..lineTo(6, 3)
          ..lineTo(18, 3)
          ..lineTo(18, 21)
          ..moveTo(14.5, 12)
          ..lineTo(14.5, 12.4);
      case Symbol.curtain:
        p
          ..moveTo(3, 4)
          ..lineTo(21, 4)
          ..moveTo(5, 4)
          ..cubicTo(5, 10, 8, 12, 11, 4)
          ..moveTo(19, 4)
          ..cubicTo(19, 10, 16, 12, 13, 4)
          ..moveTo(5, 8)
          ..lineTo(5, 21)
          ..moveTo(19, 8)
          ..lineTo(19, 21);
      case Symbol.camera:
        p
          ..moveTo(3, 7)
          ..lineTo(8, 7)
          ..lineTo(10, 4.5)
          ..lineTo(14, 4.5)
          ..lineTo(16, 7)
          ..lineTo(21, 7)
          ..lineTo(21, 19)
          ..lineTo(3, 19)
          ..close()
          ..addOval(Rect.fromCircle(center: const Offset(12, 13), radius: 3.5));
    }
    return p;
  }
}

/// Decorative by itself: the words beside a symbol carry its meaning.
class SymbolIcon extends StatelessWidget {
  const SymbolIcon(this.symbol, {super.key, this.size = 24, this.color});

  final Symbol symbol;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _SymbolPainter(symbol, color ?? IconTheme.of(context).color!),
    ),
  );
}

class _SymbolPainter extends CustomPainter {
  _SymbolPainter(this.symbol, this.color);

  final Symbol symbol;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24, size.height / 24);
    canvas.drawPath(
      symbol.path(),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = symbol.stroke
        ..strokeCap = StrokeCap.square
        ..strokeJoin = StrokeJoin.miter
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_SymbolPainter old) =>
      old.symbol != symbol || old.color != color;
}

/// The four corners that mark where the camera looks.
class CornersPainter extends CustomPainter {
  const CornersPainter({
    this.color = const Color(0xFFF4F2EC),
    this.arm = 44,
    this.width = 5,
  });

  final Color color;
  final double arm;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();
    final half = width / 2;
    for (final (x, dx) in [(half, 1.0), (size.width - half, -1.0)]) {
      for (final (y, dy) in [(half, 1.0), (size.height - half, -1.0)]) {
        path
          ..moveTo(x, y + dy * arm)
          ..lineTo(x, y)
          ..lineTo(x + dx * arm, y);
      }
    }
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..color = color;
    canvas
      ..drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width + 2
          ..color = const Color(0x80000000),
      )
      ..drawPath(path, paint);
  }

  /// Drawn over the camera; taps go through.
  @override
  bool hitTest(Offset position) => false;

  @override
  bool shouldRepaint(CornersPainter old) =>
      old.color != color || old.arm != arm || old.width != width;
}
