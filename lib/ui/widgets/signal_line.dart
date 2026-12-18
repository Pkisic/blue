import 'package:flutter/material.dart';

import '../theme.dart';

/// The 1 dp signal line: steady Cobalt while connected; dashed Fault with
/// "Reconnecting" beneath it while not.
class SignalLine extends StatelessWidget {
  const SignalLine({super.key, required this.connected});

  final bool connected;

  @override
  Widget build(BuildContext context) {
    final c = BlueColors.of(context);
    if (connected) {
      return Container(
        key: const Key('signal-solid'),
        width: double.infinity,
        height: BlueSpace.hairline,
        color: c.cobalt,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(
          key: const Key('signal-dashed'),
          size: const Size.fromHeight(BlueSpace.hairline),
          painter: DashedLinePainter(color: c.fault),
        ),
        Padding(
          padding: const EdgeInsets.only(top: BlueSpace.x1),
          child: Semantics(
            liveRegion: true,
            child: Text('Reconnecting', style: BlueText.of(context).muted),
          ),
        ),
      ],
    );
  }
}

/// A horizontal dashed line along the top of its box.
class DashedLinePainter extends CustomPainter {
  DashedLinePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = BlueSpace.hairline;
    const dash = BlueSpace.x1;
    const gap = BlueSpace.half;
    final y = size.height / 2;
    for (var x = 0.0; x < size.width; x += dash + gap) {
      final end = x + dash > size.width ? size.width : x + dash;
      canvas.drawLine(Offset(x, y), Offset(end, y), paint);
    }
  }

  @override
  bool shouldRepaint(DashedLinePainter old) => old.color != color;
}
