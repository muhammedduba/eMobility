import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoPageTransitionsBuilder;
import 'package:material_ui/material_ui.dart';

import 'palette.dart';
import 'type.dart';

class AppTheme {
  static ThemeData of(Palette p) {
    final scheme = ColorScheme(
      brightness: p.isDark ? Brightness.dark : Brightness.light,
      primary: p.volt,
      onPrimary: p.onVolt,
      secondary: p.ion,
      onSecondary: p.bg,
      error: p.coral,
      onError: Colors.white,
      surface: p.surface,
      onSurface: p.text,
    );
    return ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.bg,
      fontFamily: Fonts.sans,
      extensions: [p],
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      textTheme: TextTheme(
        bodyMedium: T.body(p.text),
        bodyLarge: T.body(p.text, size: 16),
        titleLarge: T.title(p.text),
        labelLarge: T.label(p.text),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: p.voltInk,
        selectionColor: p.volt.withValues(alpha: 0.35),
        selectionHandleColor: p.voltInk,
      ),
      dividerColor: p.line,
      pageTransitionsTheme: const PageTransitionsTheme(builders: {
        TargetPlatform.android: CupertinoPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      }),
    );
  }
}
