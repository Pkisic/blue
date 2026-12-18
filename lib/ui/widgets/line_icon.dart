import 'package:flutter/widgets.dart';

import '../theme.dart';

/// The few line icons Blue uses, drawn with a 1.5 dp stroke.
enum LineIconKind { plus, send, check, leave }

class LineIcon extends StatelessWidget {
  const LineIcon(this.kind, {super.key, required this.color, this.size = 24});

  final LineIconKind kind;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(size),
        painter: _LineIconPainter(kind, color),
      );
}

class _LineIconPainter extends CustomPainter {
  _LineIconPainter(this.kind, this.color);

  final LineIconKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = BlueSpace.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Offset p(double x, double y) => Offset(x * s, y * s);
    final path = Path();
    void line(List<Offset> points) {
      path.moveTo(points.first.dx, points.first.dy);
      for (final o in points.skip(1)) {
        path.lineTo(o.dx, o.dy);
      }
    }

    switch (kind) {
      case LineIconKind.plus:
        line([p(12, 5), p(12, 19)]);
        line([p(5, 12), p(19, 12)]);
      case LineIconKind.send:
        line([p(5, 12), p(19, 12)]);
        line([p(13, 6), p(19, 12), p(13, 18)]);
      case LineIconKind.check:
        line([p(5, 12.5), p(10, 17.5), p(19, 7)]);
      case LineIconKind.leave:
        line([p(10, 5), p(5, 5), p(5, 19), p(10, 19)]);
        line([p(10, 12), p(20, 12)]);
        line([p(16, 8), p(20, 12), p(16, 16)]);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_LineIconPainter old) =>
      old.kind != kind || old.color != color;
}
