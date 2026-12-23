/// How the dashboard reaches the backend.
enum ConnectionMode {
  /// The mock server in `server/` (REST + live WebSocket).
  server,

  /// The same backend running inside the page, nothing to start.
  demo,
}

class AppSettings {
  static String token = '';
  static Map<String, dynamic>? user;
  static ConnectionMode mode = ConnectionMode.demo;
  // kept for the shared ApiService
  static String? cookies;

  static bool get isSignedIn => token.isNotEmpty;
  static String get displayName =>
      '${user?['firstName'] ?? ''} ${user?['lastName'] ?? ''}'.trim();
  static int get role => (user?['userRole'] as num?)?.toInt() ?? 0;

  static void clear() {
    token = '';
    user = null;
    cookies = null;
  }
}
