import 'package:flutter/widgets.dart';

import '../theme.dart';

/// Line icons drawn with a 1.5 dp stroke.
enum LineGlyph { plus, send, confirm, leave }

/// Paints a [LineGlyph] in [color] at [BlueSizes.icon].
class LineGlyphIcon extends StatelessWidget {
  const LineGlyphIcon(this.glyph, {super.key, required this.color});

  final LineGlyph glyph;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: BlueSizes.icon,
        child: CustomPaint(painter: _GlyphPainter(glyph, color)),
      );
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.glyph, this.color);

  final LineGlyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = BlueSizes.iconStroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    Offset p(double x, double y) => Offset(x * s, y * s);
    final path = Path();
    void line(Offset a, Offset b) => path
      ..moveTo(a.dx, a.dy)
      ..lineTo(b.dx, b.dy);
    switch (glyph) {
      case LineGlyph.plus:
        line(p(0.5, 0.2), p(0.5, 0.8));
        line(p(0.2, 0.5), p(0.8, 0.5));
      case LineGlyph.send:
        line(p(0.5, 0.8), p(0.5, 0.2));
        line(p(0.25, 0.45), p(0.5, 0.2));
        line(p(0.75, 0.45), p(0.5, 0.2));
      case LineGlyph.confirm:
        line(p(0.2, 0.5), p(0.8, 0.5));
        line(p(0.55, 0.25), p(0.8, 0.5));
        line(p(0.55, 0.75), p(0.8, 0.5));
      case LineGlyph.leave:
        path
          ..moveTo(p(0.5, 0.2).dx, p(0.5, 0.2).dy)
          ..lineTo(p(0.2, 0.2).dx, p(0.2, 0.2).dy)
          ..lineTo(p(0.2, 0.8).dx, p(0.2, 0.8).dy)
          ..lineTo(p(0.5, 0.8).dx, p(0.5, 0.8).dy);
        line(p(0.4, 0.5), p(0.85, 0.5));
        line(p(0.68, 0.33), p(0.85, 0.5));
        line(p(0.68, 0.67), p(0.85, 0.5));
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.glyph != glyph || old.color != color;
}
