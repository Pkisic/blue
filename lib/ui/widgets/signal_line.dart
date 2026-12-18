import 'package:flutter/material.dart';

import '../theme.dart';

/// The 1 dp signal line: steady Cobalt when connected, dashed Fault when not.
class SignalLine extends StatelessWidget {
  const SignalLine({super.key, required this.connected});

  final bool connected;

  @override
  Widget build(BuildContext context) {
    final c = blueColors(context);
    return SizedBox(
      height: BlueSizes.signalLine,
      width: double.infinity,
      child: CustomPaint(
        painter: SignalLinePainter(
          color: connected ? c.cobalt : c.fault,
          dashed: !connected,
        ),
      ),
    );
  }
}

class SignalLinePainter extends CustomPainter {
  SignalLinePainter({required this.color, required this.dashed});

  final Color color;
  final bool dashed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    if (!dashed) {
      canvas.drawRect(Offset.zero & size, paint);
      return;
    }
    const dash = BlueSpace.grid;
    for (var x = 0.0; x < size.width; x += dash * 2) {
      canvas.drawRect(Rect.fromLTWH(x, 0, dash, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(SignalLinePainter old) =>
      old.color != color || old.dashed != dashed;
}
