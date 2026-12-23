import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/sign_in/models/client_model.dart';
import '../data/network/services/api/api_urls.dart';
import 'app_settings.dart';
import 'language.dart';

class AppPreferences {
  AppPreferences(this._p);
  final SharedPreferences _p;

  static const _lang = 'lang';
  static const _theme = 'theme_mode';
  static const _mode = 'connection_mode';
  static const _baseUrl = 'base_url';
  static const _client = 'client_model';
  static const _parked = 'last_parked';
  static const _scooter = 'last_scooter';

  // language
  String get language => _p.getString(_lang) ?? LanguageType.english.code;
  Future<void> setLanguage(String code) => _p.setString(_lang, code);
  Locale get locale => language == LanguageType.arabic.code ? arabicLocale : englishLocale;

  // theme
  ThemeMode get themeMode => switch (_p.getString(_theme)) {
        'light' => ThemeMode.light,
        'system' => ThemeMode.system,
        _ => ThemeMode.dark,
      };
  Future<void> setThemeMode(ThemeMode m) => _p.setString(_theme, m.name);

  // connection
  ConnectionMode get mode => ConnectionMode.values.firstWhere(
      (m) => m.name == _p.getString(_mode),
      orElse: () => ApiUrls.defaultMode);
  Future<void> setMode(ConnectionMode m) async {
    AppSettings.mode = m;
    await _p.setString(_mode, m.name);
  }

  String get baseUrl => _p.getString(_baseUrl) ?? ApiUrls.defaultServer;
  Future<void> setBaseUrl(String url) async {
    ApiUrls.server = url;
    await _p.setString(_baseUrl, url);
  }

  // session
  ClientModel? get client {
    final s = _p.getString(_client);
    if (s == null) return null;
    try {
      return ClientModel.fromJson(jsonDecode(s) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveClient(ClientModel? c) async {
    if (c == null) {
      await _p.remove(_client);
    } else {
      await _p.setString(_client, jsonEncode(c.toJson()));
    }
  }

  /// [lat, lng, isoTime, serial]
  List<String>? get lastParked => _p.getStringList(_parked);
  Future<void> setLastParked(double lat, double lng, String serial) => _p.setStringList(
      _parked, ['$lat', '$lng', DateTime.now().toIso8601String(), serial]);

  /// The scooter the rider last paired: [scooterId, serial, mac, organization]
  List<String>? get lastScooter => _p.getStringList(_scooter);
  Future<void> setLastScooter() => _p.setStringList(_scooter, [
        '${AppSettings.scooterId}',
        AppSettings.serialNumber ?? '',
        AppSettings.mac ?? '',
        AppSettings.organization ?? '',
      ]);
  Future<void> clearLastScooter() => _p.remove(_scooter);

  /// Restores AppSettings from what was saved.
  void restore() {
    AppSettings.mode = mode;
    ApiUrls.server = baseUrl;
    AppSettings.language = language;
    final c = client;
    if (c != null && (c.token ?? '').isNotEmpty) {
      AppSettings.clientModel = c;
      AppSettings.token = c.token!;
      AppSettings.userId = c.userId ?? 0;
      AppSettings.userType = c.userRole ?? 0;
    }
    final s = lastScooter;
    if (s != null && s.length == 4) {
      AppSettings.scooterId = int.tryParse(s[0]) ?? 0;
      AppSettings.serialNumber = s[1];
      AppSettings.mac = s[2];
      AppSettings.organization = s[3];
    }
  }
}
