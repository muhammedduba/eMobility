import 'package:material_ui/material_ui.dart';

enum LanguageType {
  english('en'),
  arabic('ar');

  const LanguageType(this.code);
  final String code;
}

const String assetPathLocalization = 'assets/translations';
const Locale arabicLocale = Locale('ar', 'SA');
const Locale englishLocale = Locale('en', 'US');
