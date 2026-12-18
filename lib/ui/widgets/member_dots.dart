import 'package:flutter/material.dart';

import '../theme.dart';

/// One dot per member. With [includesMe], the first dot is yours: Cobalt,
/// a 48 dp target, and long-press calls [onLongPressMe].
class MemberDots extends StatelessWidget {
  const MemberDots({
    super.key,
    required this.count,
    this.includesMe = false,
    this.onLongPressMe,
  });

  final int count;
  final bool includesMe;
  final VoidCallback? onLongPressMe;

  @override
  Widget build(BuildContext context) {
    final c = blueColors(context);
    Widget dot(Color color) => Padding(
          padding: const EdgeInsets.all(BlueSizes.dot / 4),
          child: SizedBox.square(
            dimension: BlueSizes.dot,
            child: DecoratedBox(
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
          ),
        );
    final others = includesMe ? count - 1 : count;
    return Semantics(
      label: '$count ${count == 1 ? 'person' : 'people'}',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (includesMe)
            Semantics(
              container: true,
              label: 'Your name',
              button: true,
              onLongPress: onLongPressMe,
              excludeSemantics: true,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onLongPress: onLongPressMe,
                child: SizedBox.square(
                  dimension: BlueSizes.touchTarget,
                  child: Center(child: dot(c.cobalt)),
                ),
              ),
            ),
          for (var i = 0; i < others; i++) dot(c.ink),
        ],
      ),
    );
  }
}
