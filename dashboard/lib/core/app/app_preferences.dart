import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/network/services/api/api_urls.dart';
import 'app_settings.dart';
import 'language.dart';

class AppPreferences {
  AppPreferences(this._p);
  final SharedPreferences _p;

  String get language => _p.getString('lang') ?? LanguageType.english.code;
  Future<void> setLanguage(String c) => _p.setString('lang', c);
  Locale get locale => language == 'ar' ? arabicLocale : englishLocale;

  ThemeMode get themeMode => switch (_p.getString('theme_mode')) {
        'light' => ThemeMode.light,
        'system' => ThemeMode.system,
        _ => ThemeMode.dark,
      };
  Future<void> setThemeMode(ThemeMode m) => _p.setString('theme_mode', m.name);

  ConnectionMode get mode => ConnectionMode.values
      .firstWhere((m) => m.name == _p.getString('mode'), orElse: () => ApiUrls.defaultMode);
  Future<void> setMode(ConnectionMode m) async {
    AppSettings.mode = m;
    await _p.setString('mode', m.name);
  }

  String get baseUrl => _p.getString('base_url') ?? ApiUrls.defaultServer;
  Future<void> setBaseUrl(String u) async {
    ApiUrls.server = u;
    await _p.setString('base_url', u);
  }

  Future<void> saveSession() async {
    if (AppSettings.token.isEmpty) {
      await _p.remove('session');
    } else {
      await _p.setString('session', jsonEncode(AppSettings.user));
    }
  }

  void restore() {
    AppSettings.mode = mode;
    ApiUrls.server = baseUrl;
    // demo sessions do not survive a reload (the in-page backend is new)
    if (AppSettings.mode == ConnectionMode.demo) return;
    final s = _p.getString('session');
    if (s == null) return;
    try {
      AppSettings.user = jsonDecode(s) as Map<String, dynamic>;
      AppSettings.token = AppSettings.user?['token'] as String? ?? '';
    } catch (_) {}
  }
}
