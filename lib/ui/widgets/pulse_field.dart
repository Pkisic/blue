import 'package:flutter/material.dart';

import '../theme.dart';

/// The discovery pulse: three Cobalt rings rising from the bottom centre
/// (your device). Animates only while [running], and is a static set of
/// rings when the system asks for reduced motion.
class PulseField extends StatefulWidget {
  const PulseField({super.key, required this.running});

  final bool running;

  @override
  State<PulseField> createState() => _PulseFieldState();
}

class _PulseFieldState extends State<PulseField>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller =
      AnimationController(vsync: this, duration: BlueMotion.pulse);

  bool get _animate =>
      widget.running && !MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(PulseField oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    if (_animate) {
      if (!_controller.isAnimating) _controller.repeat();
    } else {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = blueColors(context).cobalt;
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _animate
              ? PulsePainter(color, progress: _controller)
              : PulsePainter(color),
        ),
      ),
    );
  }
}

/// Paints the rings; static when [progress] is null.
class PulsePainter extends CustomPainter {
  PulsePainter(this.color, {this.progress}) : super(repaint: progress);

  final Color color;
  final Animation<double>? progress;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height);
    final maxRadius = size.height;
    const rings = BlueMotion.pulseRings;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = BlueSizes.iconStroke;
    for (var i = 0; i < rings; i++) {
      final double phase;
      final p = progress;
      if (p == null) {
        phase = (i + 1) / (rings + 1);
      } else {
        phase = (p.value + i / rings) % 1.0;
      }
      final eased = Curves.easeOut.transform(phase);
      paint.color =
          color.withValues(alpha: BlueMotion.pulseOpacity * (1 - eased));
      canvas.drawCircle(centre, eased * maxRadius, paint);
    }
  }

  @override
  bool shouldRepaint(PulsePainter old) =>
      old.color != color || old.progress != progress;
}
