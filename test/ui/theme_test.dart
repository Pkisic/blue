import 'dart:ui';

import 'package:blue_chat/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('light colours are the six design tokens', () {
    const c = BlueColors.light;
    expect(c.fog, const Color(0xFFE6EBEF));
    expect(c.paper, const Color(0xFFF6F8FA));
    expect(c.ink, const Color(0xFF15212C));
    expect(c.cobalt, const Color(0xFF2340FF));
    expect(c.haze, const Color(0xFFD5D9F7));
    expect(c.fault, const Color(0xFFD63B3B));
  });

  test('dark variants follow the design', () {
    const c = BlueColors.dark;
    expect(c.fog, const Color(0xFF0F1720));
    expect(c.paper, const Color(0xFF17212C));
    expect(c.ink, const Color(0xFFE6EBEF));
    expect(c.haze, const Color(0xFF26305A));
    expect(c.cobalt, const Color(0xFF5A70FF));
    expect(c.fault, const Color(0xFFD63B3B));
  });

  test('light and dark themes carry their colours and the system ink', () {
    final light = blueLight();
    final dark = blueDark();
    expect(light.brightness, Brightness.light);
    expect(dark.brightness, Brightness.dark);
    expect(light.extension<BlueColors>(), BlueColors.light);
    expect(dark.extension<BlueColors>(), BlueColors.dark);
    expect(light.scaffoldBackgroundColor, BlueColors.light.fog);
    expect(dark.scaffoldBackgroundColor, BlueColors.dark.fog);
    expect(light.colorScheme.primary, BlueColors.light.cobalt);
    expect(light.focusColor, isNot(Colors.transparent));
    expect(BlueColors.light.inkMuted.a, closeTo(0.6, 0.01));
  });

  test('type scale is 13 / 17 / 22 / 30 with message height 1.4', () {
    expect(BlueType.small, 13);
    expect(BlueType.body, 17);
    expect(BlueType.title, 22);
    expect(BlueType.display, 30);
    expect(BlueType.messageHeight, 1.4);
    expect(BlueType.family, 'MartianGrotesk');

    final t = blueLight().extension<BlueText>()!;
    expect(t.small.fontSize, 13);
    expect(t.body.fontSize, 17);
    expect(t.message.fontSize, 17);
    expect(t.message.height, 1.4);
    expect(t.wideTitle.fontSize, 22);
    expect(t.wideDisplay.fontSize, 30);
    expect(t.body.fontFamily, 'MartianGrotesk');
  });

  test('names are wide (wdth 125, wght 500); body is normal width, 400', () {
    final t = blueLight().extension<BlueText>()!;
    for (final wide in [t.wideTitle, t.wideDisplay, t.wideBody]) {
      expect(wide.fontVariations, contains(const FontVariation('wdth', 125)));
      expect(wide.fontVariations, contains(const FontVariation('wght', 500)));
    }
    expect(t.body.fontVariations, contains(const FontVariation('wdth', 100)));
    expect(t.body.fontVariations, contains(const FontVariation('wght', 400)));
    expect(
        t.primary.fontVariations, contains(const FontVariation('wght', 500)));
  });

  test('radii 12 / 18 / 4, an 8 dp grid, a 24 dp margin and 48 dp targets', () {
    expect(BlueRadii.input, 12);
    expect(BlueRadii.bubble, 18);
    expect(BlueRadii.bubbleTail, 4);
    expect(BlueSpace.grid, 8);
    expect(BlueSpace.margin, 24);
    expect(BlueSpace.margin % BlueSpace.grid, 0);
    expect(BlueSpace.target, 48);
  });
}
