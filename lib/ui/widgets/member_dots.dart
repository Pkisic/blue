import 'package:flutter/material.dart';

import '../theme.dart';

/// One dot per member. Your own dot (if [includesMe]) is Cobalt, drawn
/// first, and has a 48 dp long-press target.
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
    final c = BlueColors.of(context);
    Widget dot(Color color) => Container(
          key: const Key('member-dot'),
          width: BlueSpace.dot,
          height: BlueSpace.dot,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        );
    final others = includesMe ? count - 1 : count;
    return Semantics(
      label: '$count in the room',
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          if (includesMe)
            Semantics(
              label: 'You',
              onLongPressHint: 'Edit your name',
              child: GestureDetector(
                key: const Key('own-dot'),
                behavior: HitTestBehavior.opaque,
                onLongPress: onLongPressMe,
                child: SizedBox.square(
                  dimension: BlueSpace.target,
                  child: Center(child: dot(c.cobalt)),
                ),
              ),
            ),
          for (var i = 0; i < others; i++)
            SizedBox(
              width: BlueSpace.x2,
              height: includesMe ? BlueSpace.target : BlueSpace.x2,
              child: Center(child: dot(c.ink)),
            ),
        ],
      ),
    );
  }
}
