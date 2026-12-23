import '../../features/sign_in/models/client_model.dart';

/// How the app reaches its backend and the scooter.
enum ConnectionMode {
  /// The mock server in `server/`: REST over HTTP, the scooter's BLE link
  /// simulated over a WebSocket.
  server,

  /// Everything runs inside the app (no server, no Bluetooth).
  demo,

  /// REST server plus a real scooter over Bluetooth LE.
  ble,
}

/// Session-wide values, like the original app's AppSettings.
class AppSettings {
  static String language = 'en';
  static String token = '';
  static int userId = 0;

  /// 0: undefined, 1: admin, 2: operator, 3: owner, 4: renter
  static int userType = 0;
  static int scooterId = 0;
  static int sessionId = 0;
  static ClientModel? clientModel;
  static String? cookies;

  // connection
  static String? mac;
  static String? serialNumber;
  static String? organization;
  static ConnectionMode mode = ConnectionMode.demo;

  static bool get isSignedIn => token.isNotEmpty;

  static void clearSession() {
    token = '';
    userId = 0;
    userType = 0;
    clientModel = null;
    cookies = null;
    sessionId = 0;
  }
}
