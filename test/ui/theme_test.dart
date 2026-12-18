import 'package:blue_chat/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('light colours match the design', () {
    const c = BlueColors.light;
    expect(c.fog, const Color(0xFFE6EBEF));
    expect(c.paper, const Color(0xFFF6F8FA));
    expect(c.ink, const Color(0xFF15212C));
    expect(c.cobalt, const Color(0xFF2340FF));
    expect(c.haze, const Color(0xFFD5D9F7));
    expect(c.fault, const Color(0xFFD63B3B));
  });

  test('dark colours match the design', () {
    const c = BlueColors.dark;
    expect(c.fog, const Color(0xFF0F1720));
    expect(c.paper, const Color(0xFF17212C));
    expect(c.ink, const Color(0xFFE6EBEF));
    expect(c.cobalt, const Color(0xFF5A70FF));
    expect(c.haze, const Color(0xFF26305A));
    expect(c.fault, const Color(0xFFD63B3B));
  });

  test('themes carry the colours for both brightnesses', () {
    final light = buildBlueTheme(Brightness.light);
    final dark = buildBlueTheme(Brightness.dark);
    expect(light.extension<BlueColors>(), BlueColors.light);
    expect(dark.extension<BlueColors>(), BlueColors.dark);
    expect(light.scaffoldBackgroundColor, BlueColors.light.fog);
    expect(dark.scaffoldBackgroundColor, BlueColors.dark.fog);
    expect(light.colorScheme.primary, BlueColors.light.cobalt);
    expect(light.focusColor, BlueColors.light.cobalt);
    expect(light.materialTapTargetSize, MaterialTapTargetSize.padded);
  });

  test('type scale is 13/17/22/30 with message height 1.4', () {
    expect(BlueType.small, 13);
    expect(BlueType.body, 17);
    expect(BlueType.title, 22);
    expect(BlueType.display, 30);
    expect(BlueType.messageHeight, 1.4);
    expect(BlueType.family, 'MartianGrotesk');
    final message = BlueType.message(BlueColors.light.ink);
    expect(message.fontSize, 17);
    expect(message.height, 1.4);
    expect(message.fontFamily, 'MartianGrotesk');
  });

  test('names are wide (wdth 125, wght 500); text 400; primary 500', () {
    final name = BlueType.name(BlueType.title, BlueColors.light.ink);
    expect(name.fontVariations, contains(const FontVariation('wdth', 125)));
    expect(name.fontVariations, contains(const FontVariation('wght', 500)));
    final text = BlueType.text(BlueType.body, BlueColors.light.ink);
    expect(text.fontVariations, contains(const FontVariation('wght', 400)));
    expect(
        text.fontVariations, isNot(contains(const FontVariation('wdth', 125))));
    final primary = BlueType.primary(BlueType.body, BlueColors.light.ink);
    expect(primary.fontVariations, contains(const FontVariation('wght', 500)));
  });

  test('radii, grid, margin and touch target', () {
    expect(BlueRadii.input, 12);
    expect(BlueRadii.bubble, 18);
    expect(BlueRadii.bubbleTail, 4);
    expect(BlueSpace.grid, 8);
    expect(BlueSpace.margin, 24);
    expect(BlueSpace.margin % BlueSpace.grid, 0);
    expect(BlueSpace.units(2), 16);
    expect(BlueSizes.touchTarget, 48);
  });

  test('motion durations', () {
    expect(BlueMotion.pulse, const Duration(milliseconds: 2400));
    expect(BlueMotion.slide, const Duration(milliseconds: 200));
    expect(BlueMotion.rise, const Duration(milliseconds: 160));
    expect(BlueMotion.shake, const Duration(milliseconds: 300));
  });
}
