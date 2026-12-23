import 'package:emob_front/core/services/storage_service.dart';
import 'package:flutter/material.dart';

enum LanguageType { ENGLISH, ARABIC }

const String ARABIC = 'ar';
const String ENGLISH = 'en';
const String ASSET_PATH_LOCALIZATION = 'assets/translations';
const Locale ARABIC_LOCAL = Locale("ar", "SA");
const Locale ENGLISH_LOCAL = Locale("en", "US");

extension LanguageTypeExtention on LanguageType {
  String getValue() {
    switch (this) {
      case LanguageType.ENGLISH:
        return ENGLISH;
      case LanguageType.ARABIC:
        return ARABIC;
    }
  }
}

Future<String> getAppLanguage() async {
  String language = await StorageService().read('PREFS_KEY_LANG') ??'';
  if ( language.isNotEmpty) {
    return language;
  } else {
    //return default lang
    return LanguageType.ENGLISH.getValue();
  }
}

Future<void> changeAppLanguage() async {
  String currentLanguage = await getAppLanguage();
  if (currentLanguage == LanguageType.ARABIC.getValue()) {
    //set english
    StorageService().write(
        'PREFS_KEY_LANG', LanguageType.ENGLISH.getValue());
  } else {
    //set arabic
    StorageService().write(
        'PREFS_KEY_LANG', LanguageType.ARABIC.getValue());
  }
}

Future<Locale> getLocale() async {
  String currentLanguage = await getAppLanguage();
  if (currentLanguage == LanguageType.ARABIC.getValue()) {
    return ARABIC_LOCAL;
  } else {
    return ENGLISH_LOCAL;
  }
}
