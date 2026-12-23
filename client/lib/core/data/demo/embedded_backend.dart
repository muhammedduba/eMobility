import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:emob_core/emob_core.dart';

/// The mock server running inside the app, for demo mode: same API code and
/// same simulated hardware as `server/`, no network needed.
class EmbeddedBackend {
  static EmobBackend? _backend;

  static EmobBackend get backend =>
      _backend ??= EmobBackend.create(publicBaseUrl: 'app://demo')
        ..api.latency = const Duration(milliseconds: 260);

  static final HttpClientAdapter adapter = _EmbeddedAdapter();

  /// For tests.
  static Future<void> reset() async {
    await _backend?.dispose();
    _backend = null;
  }
}

class _EmbeddedAdapter implements HttpClientAdapter {
  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    final uri = options.uri;
    final idx = uri.path.indexOf('/api/');
    final path = idx < 0 ? uri.path : uri.path.substring(idx + 5);
    String? token;
    final auth = options.headers['Authorization'] as String?;
    if (auth != null && auth.startsWith('Bearer ')) token = auth.substring(7);
    final cookie = options.headers['Cookie'] as String?;
    if (token == null && cookie != null && cookie.startsWith('emob_session=')) {
      token = cookie.substring(13);
    }
    dynamic body = options.data;
    if (body is String && body.isNotEmpty) body = jsonDecode(body);
    final res = await EmbeddedBackend.backend.handle(ApiRequest(
      method: options.method,
      path: path,
      query: uri.queryParameters,
      body: body,
      token: token,
    ));
    return ResponseBody.fromString(
      jsonEncode(res.body),
      res.status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        if (res.setToken != null) 'set-cookie': ['emob_session=${res.setToken}; Path=/'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}
