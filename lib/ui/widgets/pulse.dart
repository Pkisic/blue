import 'dart:math';

import 'package:flutter/material.dart';

import '../theme.dart';

/// The discovery pulse: three Cobalt rings rising from the bottom centre,
/// 2.4 s, ease-out, opacity 0.25 → 0. With reduced motion it is a static
/// set of rings. Only build it while scanning.
class Pulse extends StatefulWidget {
  const Pulse({super.key});

  @override
  State<Pulse> createState() => _PulseState();
}

class _PulseState extends State<Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: BlueMotion.pulse);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = BlueColors.of(context).cobalt;
    if (MediaQuery.disableAnimationsOf(context)) {
      return CustomPaint(
        key: const Key('pulse-static'),
        size: Size.infinite,
        painter: _RingsPainter(color: color, phase: null),
      );
    }
    return ExcludeSemantics(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) => CustomPaint(
          key: const Key('pulse-animated'),
          size: Size.infinite,
          painter: _RingsPainter(color: color, phase: _controller.value),
        ),
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  _RingsPainter({required this.color, required this.phase});

  final Color color;

  /// 0..1 through the cycle; null draws the static rings.
  final double? phase;

  static const _rings = 3;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height);
    final maxRadius = min(size.width * 0.9, size.height * 0.6);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = BlueSpace.stroke;
    for (var i = 0; i < _rings; i++) {
      final double t;
      final double opacity;
      if (phase == null) {
        t = (i + 1) / _rings;
        opacity = BlueMotion.pulseOpacity * (1 - i / _rings);
      } else {
        final local = (phase! + i / _rings) % 1;
        t = Curves.easeOut.transform(local);
        opacity = BlueMotion.pulseOpacity * (1 - t);
      }
      paint.color = color.withValues(alpha: opacity);
      canvas.drawCircle(centre, maxRadius * t, paint);
    }
  }

  @override
  bool shouldRepaint(_RingsPainter old) =>
      old.phase != phase || old.color != color;
}
