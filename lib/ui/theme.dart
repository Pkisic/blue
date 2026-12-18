import 'package:flutter/material.dart';

/// Blue's design tokens (docs/DESIGN.md). This is the only file that may
/// hold colour or font-size literals.

/// The six colours of the signal field, plus two derived ones.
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

  /// Input surfaces, the join sheet.
  final Color paper;

  /// All text and icons.
  final Color ink;

  /// The signal: you, your messages, the pulse, the one primary action.
  final Color cobalt;

  /// Other people's messages.
  final Color haze;

  /// Wrong password, lost connection, and nothing else.
  final Color fault;

  /// Text and icons on Cobalt.
  Color get onCobalt => const Color(0xFFFFFFFF);

  /// System lines: Ink at 60%.
  Color get inkMuted => ink.withValues(alpha: 0.6);

  /// Disabled controls: Ink at 24%.
  Color get inkDisabled => ink.withValues(alpha: 0.24);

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

/// The colours of the current theme.
BlueColors blueColors(BuildContext context) => BlueColors.of(context);

/// One family, Martian Grotesk, on a 4:3 scale.
abstract final class BlueType {
  static const family = 'MartianGrotesk';

  static const double small = 13;
  static const double body = 17;
  static const double title = 22;
  static const double display = 30;

  static const double messageHeight = 1.4;

  static const double baseWeight = 400;
  static const double primaryWeight = 500;
  static const double nameWeight = 500;

  /// Names are set extra-wide. The font's wdth axis runs 75–200.
  static const double nameWidth = 125;

  /// Normal-width text at weight 400.
  static TextStyle text(double size, Color color) => TextStyle(
        fontFamily: family,
        fontSize: size,
        color: color,
        fontWeight: FontWeight.w400,
        fontVariations: const [FontVariation('wght', baseWeight)],
      );

  /// The single primary action, weight 500.
  static TextStyle primary(double size, Color color) => TextStyle(
        fontFamily: family,
        fontSize: size,
        color: color,
        fontWeight: FontWeight.w500,
        fontVariations: const [FontVariation('wght', primaryWeight)],
      );

  /// Room and people names: wide, weight 500.
  static TextStyle name(double size, Color color) => TextStyle(
        fontFamily: family,
        fontSize: size,
        color: color,
        fontWeight: FontWeight.w500,
        fontVariations: const [
          FontVariation('wdth', nameWidth),
          FontVariation('wght', nameWeight),
        ],
      );

  /// Message text: 17 with line height 1.4.
  static TextStyle message(Color color) =>
      text(body, color).copyWith(height: messageHeight);

  static TextTheme textTheme(Color ink) => TextTheme(
        displaySmall: name(display, ink),
        headlineSmall: name(title, ink),
        titleMedium: text(body, ink),
        bodyLarge: text(body, ink),
        bodyMedium: text(body, ink),
        bodySmall: text(small, ink),
        labelLarge: primary(body, ink),
        labelMedium: text(small, ink),
        labelSmall: text(small, ink),
      );
}

/// The 8 dp grid and the 24 dp margin.
abstract final class BlueSpace {
  static const double grid = 8;
  static const double margin = 24;

  static double units(int n) => grid * n;
}

/// Corners grow with importance.
abstract final class BlueRadii {
  static const double input = 12;
  static const double bubble = 18;
  static const double bubbleTail = 4;
}

abstract final class BlueSizes {
  static const double touchTarget = 48;
  static const double icon = 24;
  static const double dot = 8;
  static const double signalLine = 1;
  static const double iconStroke = 1.5;
}

abstract final class BlueMotion {
  static const pulse = Duration(milliseconds: 2400);
  static const slide = Duration(milliseconds: 200);
  static const rise = Duration(milliseconds: 160);
  static const shake = Duration(milliseconds: 300);
  static const pulseRings = 3;
  static const double pulseOpacity = 0.25;
}

/// The theme for [brightness]; the app follows the system setting.
ThemeData buildBlueTheme(Brightness brightness) {
  final c = brightness == Brightness.dark ? BlueColors.dark : BlueColors.light;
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
    surfaceContainerHighest: c.paper,
  );
  OutlineInputBorder border(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(BlueRadii.input),
        borderSide: BorderSide(color: color, width: width),
      );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: BlueType.family,
    scaffoldBackgroundColor: c.fog,
    canvasColor: c.fog,
    focusColor: c.cobalt,
    splashFactory: NoSplash.splashFactory,
    materialTapTargetSize: MaterialTapTargetSize.padded,
    textTheme: BlueType.textTheme(c.ink),
    iconTheme: IconThemeData(color: c.ink, size: BlueSizes.icon),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: c.cobalt,
      selectionColor: c.haze,
      selectionHandleColor: c.cobalt,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.paper,
      hintStyle: BlueType.text(BlueType.body, c.inkMuted),
      errorStyle: BlueType.text(BlueType.small, c.fault),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: BlueSpace.grid * 2,
        vertical: BlueSpace.grid * 2,
      ),
      border: border(c.ink),
      enabledBorder: border(c.ink),
      focusedBorder: border(c.cobalt, 2),
      errorBorder: border(c.fault),
      focusedErrorBorder: border(c.fault, 2),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.cobalt,
        textStyle: BlueType.primary(BlueType.body, c.cobalt),
        minimumSize: const Size(BlueSizes.touchTarget, BlueSizes.touchTarget),
      ),
    ),
    extensions: [c],
  );
}
