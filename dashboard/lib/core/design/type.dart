import 'package:material_ui/material_ui.dart';

class Fonts {
  static const String sans = 'Readex';
  static const String mono = 'JetMono';
}

/// Text styles. Numbers use the mono face with tabular figures so they do
/// not jump while they roll.
class T {
  static TextStyle display(Color c, {double size = 64}) => TextStyle(
        fontFamily: Fonts.mono,
        fontFamilyFallback: const [Fonts.sans],
        fontSize: size,
        fontWeight: FontWeight.w700,
        height: 1,
        letterSpacing: -size * 0.04,
        color: c,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle number(Color c, {double size = 18, FontWeight w = FontWeight.w500}) =>
      TextStyle(
        fontFamily: Fonts.mono,
        fontFamilyFallback: const [Fonts.sans],
        fontSize: size,
        fontWeight: w,
        height: 1.1,
        color: c,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  static TextStyle title(Color c, {double size = 26}) => TextStyle(
      fontFamily: Fonts.sans,
      fontSize: size,
      fontWeight: FontWeight.w600,
      height: 1.15,
      letterSpacing: -0.4,
      color: c);

  static TextStyle heading(Color c, {double size = 17}) => TextStyle(
      fontFamily: Fonts.sans, fontSize: size, fontWeight: FontWeight.w600, height: 1.25, color: c);

  static TextStyle body(Color c, {double size = 15, FontWeight w = FontWeight.w400}) =>
      TextStyle(fontFamily: Fonts.sans, fontSize: size, fontWeight: w, height: 1.4, color: c);

  static TextStyle label(Color c, {double size = 12}) => TextStyle(
      fontFamily: Fonts.sans,
      fontSize: size,
      fontWeight: FontWeight.w500,
      height: 1.2,
      letterSpacing: 0.6,
      color: c);

  static TextStyle tag(Color c, {double size = 10.5}) => TextStyle(
      fontFamily: Fonts.mono,
      fontFamilyFallback: const [Fonts.sans],
      fontSize: size,
      fontWeight: FontWeight.w500,
      height: 1.2,
      letterSpacing: 1.2,
      color: c);
}
