import 'package:flutter/material.dart';

/// Design tokens from docs/DESIGN.md. This is the only file in lib/ that
/// names colours or font sizes; everything else reads them from the theme.

/// The six colours of the signal field.
@immutable
class BlueColors extends ThemeExtension<BlueColors> {
  const BlueColors({
    required this.fog,
    required this.paper,
    required this.ink,
    required this.cobalt,
    required this.haze,
    required this.fault,
  });

  static const light = BlueColors(
    fog: Color(0xFFE6EBEF),
    paper: Color(0xFFF6F8FA),
    ink: Color(0xFF15212C),
    cobalt: Color(0xFF2340FF),
    haze: Color(0xFFD5D9F7),
    fault: Color(0xFFD63B3B),
  );

  static const dark = BlueColors(
    fog: Color(0xFF0F1720),
    paper: Color(0xFF17212C),
    ink: Color(0xFFE6EBEF),
    cobalt: Color(0xFF5A70FF),
    haze: Color(0xFF26305A),
    fault: Color(0xFFD63B3B),
  );

  /// The field: home and chat background.
  final Color fog;

  /// Input surfaces and the join sheet.
  final Color paper;

  /// All text and icons.
  final Color ink;

  /// The signal: you, your messages, the pulse, the one primary action.
  final Color cobalt;

  /// Other people's messages.
  final Color haze;

  /// Wrong password and lost connection, nothing else.
  final Color fault;

  /// Text and icons on Cobalt.
  Color get onCobalt => const Color(0xFFFFFFFF);

  /// System lines: Ink at 60%.
  Color get inkMuted => ink.withValues(alpha: 0.6);

  static BlueColors of(BuildContext context) =>
      Theme.of(context).extension<BlueColors>()!;

  @override
  BlueColors copyWith({
    Color? fog,
    Color? paper,
    Color? ink,
    Color? cobalt,
    Color? haze,
    Color? fault,
  }) =>
      BlueColors(
        fog: fog ?? this.fog,
        paper: paper ?? this.paper,
        ink: ink ?? this.ink,
        cobalt: cobalt ?? this.cobalt,
        haze: haze ?? this.haze,
        fault: fault ?? this.fault,
      );

  @override
  BlueColors lerp(BlueColors? other, double t) {
    if (other == null) return this;
    return BlueColors(
      fog: Color.lerp(fog, other.fog, t)!,
      paper: Color.lerp(paper, other.paper, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      cobalt: Color.lerp(cobalt, other.cobalt, t)!,
      haze: Color.lerp(haze, other.haze, t)!,
      fault: Color.lerp(fault, other.fault, t)!,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is BlueColors &&
      other.fog == fog &&
      other.paper == paper &&
      other.ink == ink &&
      other.cobalt == cobalt &&
      other.haze == haze &&
      other.fault == fault;

  @override
  int get hashCode => Object.hash(fog, paper, ink, cobalt, haze, fault);
}

/// Type scale (4:3) and Martian Grotesk axes.
abstract final class BlueType {
  static const family = 'MartianGrotesk';

  static const small = 13.0;
  static const body = 17.0;
  static const title = 22.0;
  static const display = 30.0;

  static const messageHeight = 1.4;

  static const normalWidth = 100.0;
  static const wideWidth = 125.0;
  static const regular = 400.0;
  static const medium = 500.0;

  static TextStyle style(
    double size,
    Color color, {
    double weight = regular,
    double width = normalWidth,
    double? height,
  }) =>
      TextStyle(
        fontFamily: family,
        fontSize: size,
        height: height,
        color: color,
        fontWeight: weight >= medium ? FontWeight.w500 : FontWeight.w400,
        fontVariations: [
          FontVariation('wght', weight),
          FontVariation('wdth', width),
        ],
      );
}

/// The text styles every screen uses.
@immutable
class BlueText extends ThemeExtension<BlueText> {
  const BlueText({
    required this.small,
    required this.muted,
    required this.body,
    required this.message,
    required this.primary,
    required this.wideBody,
    required this.wideTitle,
    required this.wideDisplay,
  });

  factory BlueText.from(BlueColors c) => BlueText(
        small: BlueType.style(BlueType.small, c.ink),
        muted: BlueType.style(BlueType.small, c.inkMuted),
        body: BlueType.style(BlueType.body, c.ink),
        message: BlueType.style(BlueType.body, c.ink,
            height: BlueType.messageHeight),
        primary: BlueType.style(BlueType.body, c.ink, weight: BlueType.medium),
        wideBody: _wide(BlueType.body, c.ink),
        wideTitle: _wide(BlueType.title, c.ink),
        wideDisplay: _wide(BlueType.display, c.ink),
      );

  static TextStyle _wide(double size, Color color) => BlueType.style(
        size,
        color,
        weight: BlueType.medium,
        width: BlueType.wideWidth,
      );

  /// 13, normal width.
  final TextStyle small;

  /// 13 in Ink at 60%: system lines.
  final TextStyle muted;

  /// 17, normal width, weight 400.
  final TextStyle body;

  /// 17 with line height 1.4.
  final TextStyle message;

  /// 17 at weight 500: the single primary action.
  final TextStyle primary;

  /// Names (rooms and people): extra-wide, weight 500.
  final TextStyle wideBody;
  final TextStyle wideTitle;
  final TextStyle wideDisplay;

  static BlueText of(BuildContext context) =>
      Theme.of(context).extension<BlueText>()!;

  @override
  BlueText copyWith() => this;

  @override
  BlueText lerp(BlueText? other, double t) {
    if (other == null) return this;
    TextStyle l(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return BlueText(
      small: l(small, other.small),
      muted: l(muted, other.muted),
      body: l(body, other.body),
      message: l(message, other.message),
      primary: l(primary, other.primary),
      wideBody: l(wideBody, other.wideBody),
      wideTitle: l(wideTitle, other.wideTitle),
      wideDisplay: l(wideDisplay, other.wideDisplay),
    );
  }
}

/// The 8 dp grid.
abstract final class BlueSpace {
  static const grid = 8.0;
  static const half = grid / 2;
  static const x1 = grid;
  static const x2 = grid * 2;
  static const x3 = grid * 3;
  static const x4 = grid * 4;
  static const x6 = grid * 6;

  /// Screen margin (3 × grid).
  static const margin = x3;

  /// Minimum touch target.
  static const target = x6;

  /// Stroke of line icons.
  static const stroke = 1.5;

  /// The signal line.
  static const hairline = 1.0;

  /// A member dot.
  static const dot = grid;
}

/// Corners grow with importance.
abstract final class BlueRadii {
  static const input = 12.0;
  static const bubble = 18.0;
  static const bubbleTail = 4.0;
}

/// Durations from the motion section of the design.
abstract final class BlueMotion {
  static const pulse = Duration(milliseconds: 2400);
  static const pulseOpacity = 0.25;
  static const slide = Duration(milliseconds: 200);
  static const rise = Duration(milliseconds: 160);
  static const shake = Duration(milliseconds: 300);

  /// Opacity of a disabled control.
  static const dimmed = 0.38;
}

ThemeData blueLight() => _theme(BlueColors.light, Brightness.light);

ThemeData blueDark() => _theme(BlueColors.dark, Brightness.dark);

ThemeData _theme(BlueColors c, Brightness brightness) {
  final text = BlueText.from(c);
  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.cobalt,
    onPrimary: c.onCobalt,
    secondary: c.cobalt,
    onSecondary: c.onCobalt,
    error: c.fault,
    onError: c.onCobalt,
    surface: c.fog,
    onSurface: c.ink,
  );
  final focus = c.cobalt.withValues(alpha: 0.24);
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: BlueType.family,
    scaffoldBackgroundColor: c.fog,
    canvasColor: c.fog,
    focusColor: focus,
    hoverColor: Colors.transparent,
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    splashColor: Colors.transparent,
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.cobalt,
      selectionColor: c.haze,
      selectionHandleColor: c.cobalt,
    ),
    textTheme: TextTheme(
      bodySmall: text.small,
      bodyMedium: text.body,
      bodyLarge: text.body,
      labelLarge: text.primary,
      titleMedium: text.body,
      titleLarge: text.wideTitle,
      headlineMedium: text.wideDisplay,
    ),
    iconTheme: IconThemeData(color: c.ink),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.cobalt,
        foregroundColor: c.onCobalt,
        textStyle: text.primary,
        minimumSize: const Size(BlueSpace.target * 2, BlueSpace.target),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: BlueSpace.x3),
      ).copyWith(
        side: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.focused)
              ? BorderSide(color: c.ink, width: 2)
              : null,
        ),
      ),
    ),
    extensions: [c, text],
  );
}
