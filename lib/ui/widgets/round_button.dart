import 'package:flutter/material.dart';

import '../theme.dart';
import 'line_icon.dart';

/// A fully round icon control with a 48 dp minimum target.
///
/// [filled] is the Cobalt primary control; otherwise the icon sits on the
/// field in Ink. Disabled (null [onPressed]) dims it.
class RoundButton extends StatefulWidget {
  const RoundButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.filled = true,
  });

  final LineIconKind icon;

  /// Spoken by TalkBack; the control shows no text.
  final String label;
  final VoidCallback? onPressed;
  final bool filled;

  @override
  State<RoundButton> createState() => _RoundButtonState();
}

class _RoundButtonState extends State<RoundButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final c = BlueColors.of(context);
    final enabled = widget.onPressed != null;
    final fill = widget.filled ? c.cobalt : c.fog;
    final ink = widget.filled ? c.onCobalt : c.ink;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: ExcludeSemantics(
        child: Opacity(
          opacity: enabled ? 1 : BlueMotion.dimmed,
          child: SizedBox.square(
            dimension: BlueSpace.target,
            child: DecoratedBox(
              decoration: ShapeDecoration(
                shape: CircleBorder(
                  side: _focused
                      ? BorderSide(
                          color: c.cobalt,
                          width: 2,
                          strokeAlign: BorderSide.strokeAlignOutside,
                        )
                      : BorderSide.none,
                ),
              ),
              child: Material(
                color: fill,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: widget.onPressed,
                  onFocusChange: (f) => setState(() => _focused = f),
                  customBorder: const CircleBorder(),
                  child: Center(child: LineIcon(widget.icon, color: ink)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
