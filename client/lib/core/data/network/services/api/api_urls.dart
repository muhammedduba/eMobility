import 'package:flutter/foundation.dart';

import '../../../../app/app_settings.dart';

class ApiUrls {
  /// Pass `--dart-define=EMOB_API=http://192.168.1.20:8080` to point a
  /// phone at the mock server on your computer.
  static const String _define = String.fromEnvironment('EMOB_API');
  static const String _defineMode = String.fromEnvironment('EMOB_MODE');

  static String get defaultServer {
    if (_define.isNotEmpty) return _define;
    if (kIsWeb) return 'http://localhost:8080';
    // the Android emulator reaches the host computer on 10.0.2.2
    return defaultTargetPlatform == TargetPlatform.android
        ? 'http://10.0.2.2:8080'
        : 'http://localhost:8080';
  }

  static ConnectionMode get defaultMode => ConnectionMode.values.firstWhere(
      (m) => m.name == _defineMode,
      orElse: () => _define.isNotEmpty ? ConnectionMode.server : ConnectionMode.demo);

  static String server = defaultServer;
  static String get baseUrl => '${server.replaceAll(RegExp(r'/+$'), '')}/api/';

  static String linkSocket(String id) =>
      '${server.replaceAll(RegExp(r'/+$'), '').replaceFirst('http', 'ws')}/ws/link/${Uri.encodeComponent(id)}';

  // Account
  static const String login = 'Account/Login';
  static const String register = 'Account/Register';
  static const String logout = 'Account/Logout';
  static const String me = 'Account/Me';

  // Scooter
  static const String scanQr = 'Scooter/ScanQR';
  static const String startScooterSession = 'Scooter/StartScooterSession';
  static const String postReading = 'Scooter/PostReading';
  static const String endUserSession = 'Scooter/EndUserSession';
  static const String activeSession = 'Scooter/GetActiveSession';
  static const String nearby = 'Scooter/Nearby';
  static const String zones = 'Scooter/GetZones';
  static const String pricing = 'Scooter/GetPricing';
  static const String scooter = 'Scooter/GetScooter';

  // Rides
  static const String myRides = 'Rides/GetMyRides';
  static const String myStats = 'Rides/GetMyStats';
  static const String ride = 'Rides/GetRide';
}
