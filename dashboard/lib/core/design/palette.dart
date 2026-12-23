import 'package:material_ui/material_ui.dart';

/// "Night circuit" and "Paper" palettes. Volt is the charge colour, ion the
/// data colour, copper the trace colour.
@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.line,
    required this.text,
    required this.textDim,
    required this.textFaint,
    required this.volt,
    required this.voltInk,
    required this.onVolt,
    required this.ion,
    required this.copper,
    required this.coral,
    required this.mint,
    required this.glass,
    required this.isDark,
  });

  final Color bg;
  final Color surface;
  final Color surface2;
  final Color line;
  final Color text;
  final Color textDim;
  final Color textFaint;

  /// Fill colour for charge, active states, the main action.
  final Color volt;

  /// Volt dark enough to be read as text on [bg].
  final Color voltInk;
  final Color onVolt;
  final Color ion;
  final Color copper;
  final Color coral;
  final Color mint;
  final Color glass;
  final bool isDark;

  static const night = Palette(
    bg: Color(0xFF0A0D10),
    surface: Color(0xFF12171C),
    surface2: Color(0xFF1A2128),
    line: Color(0xFF26313B),
    text: Color(0xFFEEF2F4),
    textDim: Color(0xFF94A1AD),
    textFaint: Color(0xFF5C6976),
    volt: Color(0xFFD4FF3A),
    voltInk: Color(0xFFD4FF3A),
    onVolt: Color(0xFF0A0D10),
    ion: Color(0xFF5CE1E6),
    copper: Color(0xFFFF9D5C),
    coral: Color(0xFFFF5A6E),
    mint: Color(0xFF4BE3A1),
    glass: Color(0xB3141A20),
    isDark: true,
  );

  static const paper = Palette(
    bg: Color(0xFFF3F1EA),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFEAE7DD),
    line: Color(0xFFDAD5C8),
    text: Color(0xFF111417),
    textDim: Color(0xFF5B646D),
    textFaint: Color(0xFF9AA1A7),
    volt: Color(0xFFC8F135),
    voltInk: Color(0xFF557000),
    onVolt: Color(0xFF111417),
    ion: Color(0xFF0E8E9A),
    copper: Color(0xFFD9692B),
    coral: Color(0xFFDC3149),
    mint: Color(0xFF1A9E68),
    glass: Color(0xCCFFFFFF),
    isDark: false,
  );

  Color battery(int pct) {
    if (pct <= 15) return coral;
    if (pct <= 35) return copper;
    return volt;
  }

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(ThemeExtension<Palette>? other, double t) {
    if (other is! Palette) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return Palette(
      bg: l(bg, other.bg),
      surface: l(surface, other.surface),
      surface2: l(surface2, other.surface2),
      line: l(line, other.line),
      text: l(text, other.text),
      textDim: l(textDim, other.textDim),
      textFaint: l(textFaint, other.textFaint),
      volt: l(volt, other.volt),
      voltInk: l(voltInk, other.voltInk),
      onVolt: l(onVolt, other.onVolt),
      ion: l(ion, other.ion),
      copper: l(copper, other.copper),
      coral: l(coral, other.coral),
      mint: l(mint, other.mint),
      glass: l(glass, other.glass),
      isDark: t < 0.5 ? isDark : other.isDark,
    );
  }
}

extension PaletteX on BuildContext {
  Palette get pal => Theme.of(this).extension<Palette>()!;
}
