import 'package:flutter/material.dart';

import '../theme.dart';
import 'line_glyph.dart';

/// A fully round 48 dp control. [primary] ones are Cobalt; quiet ones are
/// an Ink glyph on the field. Disabled (null [onPressed]) dims it.
class RoundControl extends StatefulWidget {
  const RoundControl({
    super.key,
    required this.glyph,
    required this.semanticLabel,
    this.onPressed,
    this.primary = true,
  });

  final LineGlyph glyph;
  final String semanticLabel;
  final VoidCallback? onPressed;
  final bool primary;

  @override
  State<RoundControl> createState() => _RoundControlState();
}

class _RoundControlState extends State<RoundControl> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final c = blueColors(context);
    final enabled = widget.onPressed != null;
    final Color background;
    final Color foreground;
    if (!widget.primary) {
      background = c.fog.withValues(alpha: 0);
      foreground = enabled ? c.ink : c.inkDisabled;
    } else {
      background = enabled ? c.cobalt : c.inkDisabled;
      foreground = enabled ? c.onCobalt : c.fog;
    }
    return CustomPaint(
      foregroundPainter: _focused ? _FocusRing(c.cobalt) : null,
      child: Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onFocusChange: (f) => setState(() => _focused = f),
        child: SizedBox.square(
          dimension: BlueSizes.touchTarget,
          child: IconButton(
            onPressed: widget.onPressed,
            padding: EdgeInsets.zero,
            style: IconButton.styleFrom(
              backgroundColor: background,
              disabledBackgroundColor: background,
              shape: const CircleBorder(),
              minimumSize:
                  const Size(BlueSizes.touchTarget, BlueSizes.touchTarget),
              fixedSize:
                  const Size(BlueSizes.touchTarget, BlueSizes.touchTarget),
            ),
            icon: Semantics(
              label: widget.semanticLabel,
              child: LineGlyphIcon(widget.glyph, color: foreground),
            ),
          ),
        ),
      ),
    );
  }
}

class _FocusRing extends CustomPainter {
  _FocusRing(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(
      size.center(Offset.zero),
      size.shortestSide / 2 + BlueSpace.grid / 2,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_FocusRing old) => old.color != color;
}
