import 'package:flutter/material.dart';

import '../theme.dart';

/// A message bubble: Cobalt with white text for mine, Haze for others.
/// 18 dp corners with a 4 dp corner on the sender's side; it rises into
/// place (160 ms) when first shown.
class Bubble extends StatelessWidget {
  const Bubble({super.key, required this.text, required this.mine});

  final String text;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final c = BlueColors.of(context);
    final t = BlueText.of(context);
    const big = Radius.circular(BlueRadii.bubble);
    const small = Radius.circular(BlueRadii.bubbleTail);
    final box = Container(
      key: const Key('bubble-box'),
      padding: const EdgeInsets.symmetric(
        horizontal: BlueSpace.x2,
        vertical: BlueSpace.x1 + BlueSpace.half,
      ),
      decoration: BoxDecoration(
        color: mine ? c.cobalt : c.haze,
        borderRadius: BorderRadius.only(
          topLeft: big,
          topRight: big,
          bottomLeft: mine ? big : small,
          bottomRight: mine ? small : big,
        ),
      ),
      child: Text(
        text,
        style: mine ? t.message.copyWith(color: c.onCobalt) : t.message,
      ),
    );
    if (MediaQuery.disableAnimationsOf(context)) return box;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 1, end: 0),
      duration: BlueMotion.rise,
      curve: Curves.easeOut,
      builder: (context, v, child) => Opacity(
        opacity: 1 - v,
        child: Transform.translate(
          offset: Offset(0, v * BlueSpace.x1),
          child: child,
        ),
      ),
      child: box,
    );
  }
}
