import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:emob_core/emob_core.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as io;
import 'package:shelf_web_socket/shelf_web_socket.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

const _cookieName = 'emob_session';

/// HTTP + WebSocket front of [EmobBackend].
class EmobServer {
  EmobServer(this.backend, {this.dataFile, this.log = true});

  final EmobBackend backend;
  final File? dataFile;
  final bool log;
  HttpServer? _http;
  Timer? _saveTimer;
  bool _dirty = false;

  Future<HttpServer> serve({String host = '0.0.0.0', int port = 8080}) async {
    backend.store.onChanged = () => _dirty = true;
    if (dataFile != null) {
      _saveTimer = Timer.periodic(const Duration(seconds: 10), (_) => save());
    }
    final pipeline = const Pipeline()
        .addMiddleware(_cors())
        .addMiddleware(log ? logRequests(logger: _logLine) : (h) => h)
        .addHandler(handler);
    _http = await io.serve(pipeline, host, port);
    return _http!;
  }

  void _logLine(String msg, bool isError) {
    if (msg.contains('/ws/')) return;
    stdout.writeln(msg);
  }

  Future<void> save() async {
    final f = dataFile;
    if (f == null || !_dirty) return;
    _dirty = false;
    await f.parent.create(recursive: true);
    final tmp = File('${f.path}.tmp');
    await tmp.writeAsString(jsonEncode(backend.store.toJson()));
    await tmp.rename(f.path);
  }

  Future<void> close() async {
    _saveTimer?.cancel();
    _dirty = true;
    await save();
    await _http?.close(force: true);
    await backend.dispose();
  }

  Middleware _cors() => (inner) => (req) async {
        final origin = req.headers['origin'] ?? '*';
        final headers = {
          'Access-Control-Allow-Origin': origin,
          'Access-Control-Allow-Credentials': 'true',
          'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
          'Access-Control-Allow-Headers':
              'Origin, Content-Type, Accept, Authorization, Cookie',
          'Access-Control-Expose-Headers': 'Set-Cookie, X-Emob-Token',
        };
        if (req.method == 'OPTIONS') return Response.ok('', headers: headers);
        final res = await inner(req);
        return res.change(headers: headers);
      };

  FutureOr<Response> handler(Request req) {
    final path = req.url.path;
    if (path.startsWith('api/')) return _api(req, path.substring(4));
    if (path.startsWith('ws/link/')) return _linkSocket(req, path.substring(8));
    if (path == 'ws/fleet') return _fleetSocket(req);
    if (path.isEmpty || path == 'index.html') return _index();
    if (path == 'health') {
      return Response.ok(jsonEncode({'ok': true, 'now': backend.sim.now.toIso8601String()}),
          headers: {'content-type': 'application/json'});
    }
    return Response.notFound(jsonEncode({'message': 'Not found'}),
        headers: {'content-type': 'application/json'});
  }

  String? _token(Request req) {
    final auth = req.headers['authorization'];
    if (auth != null && auth.toLowerCase().startsWith('bearer ')) {
      return auth.substring(7).trim();
    }
    final cookie = req.headers['cookie'];
    if (cookie != null) {
      for (final part in cookie.split(';')) {
        final kv = part.trim().split('=');
        if (kv.length == 2 && kv[0] == _cookieName) return kv[1];
      }
    }
    return req.url.queryParameters['token'];
  }

  Future<Response> _api(Request req, String path) async {
    dynamic body;
    final text = await req.readAsString();
    if (text.isNotEmpty) {
      try {
        body = jsonDecode(text);
      } catch (_) {
        return Response(400,
            body: jsonEncode({'message': 'Body is not valid JSON'}),
            headers: {'content-type': 'application/json'});
      }
    }
    final res = await backend.handle(ApiRequest(
      method: req.method,
      path: path,
      query: req.url.queryParameters,
      body: body,
      token: _token(req),
    ));
    final headers = <String, String>{'content-type': 'application/json'};
    if (res.setToken != null) {
      headers['set-cookie'] = '$_cookieName=${res.setToken}; Path=/; HttpOnly; SameSite=Lax';
      headers['x-emob-token'] = res.setToken!;
    }
    return Response(res.status, body: jsonEncode(res.body), headers: headers);
  }

  /// The simulated BLE link: binary notification packets out, command
  /// bytes in. Text frames carry the phone's simulated GPS and events.
  FutureOr<Response> _linkSocket(Request req, String id) {
    final link = backend.openLink(Uri.decodeComponent(id));
    if (link == null) {
      return Response.notFound(jsonEncode({'message': 'No scooter $id'}));
    }
    return webSocketHandler((WebSocketChannel ch, _) {
      final subs = <StreamSubscription>[
        link.notifications.listen((p) => ch.sink.add(p)),
        link.meta.listen((m) => ch.sink.add(jsonEncode(m))),
      ];
      ch.stream.listen((msg) {
        if (msg is List<int>) {
          link.write(msg);
        } else if (msg is String) {
          final n = int.tryParse(msg.trim());
          if (n != null) link.write([n]);
        }
      }, onDone: () async {
        for (final s in subs) {
          await s.cancel();
        }
        await link.close();
      });
    })(req);
  }

  /// Live fleet feed for the dashboard.
  FutureOr<Response> _fleetSocket(Request req) {
    final token = _token(req);
    final uid = token == null ? null : backend.store.tokens[token];
    final user = uid == null ? null : backend.store.users[uid];
    if (user == null || !UserRole.canManage(user.role)) {
      return Response.forbidden(jsonEncode({'message': 'Sign in as fleet staff'}));
    }
    return webSocketHandler((WebSocketChannel ch, _) {
      int? frameScooter;
      void sendFleet() => ch.sink.add(jsonEncode({
            'type': 'fleet',
            't': backend.sim.now.toIso8601String(),
            'scooters': backend.sim.snapshot(),
          }));
      sendFleet();
      final timer = Timer.periodic(
          Duration(milliseconds: backend.store.settings.telemetryIntervalMs.clamp(250, 5000)),
          (_) => sendFleet());
      final frameTimer = Timer.periodic(const Duration(milliseconds: 500), (_) {
        final id = frameScooter;
        if (id == null) return;
        final d = backend.sim.devices[id];
        if (d == null) return;
        final Uint8List bytes = d.frameBytes();
        ch.sink.add(jsonEncode({
          'type': 'frame',
          'scooterId': id,
          'hex': FrameCodec.toHex(bytes),
          'frame': d.frame.toJson(),
        }));
      });
      final ev = backend.sim.events.listen((e) => ch.sink.add(jsonEncode(e.toJson())));
      ch.stream.listen((msg) {
        if (msg is! String) return;
        try {
          final m = jsonDecode(msg) as Map<String, dynamic>;
          if (m['subscribe'] == 'frames') {
            frameScooter = (m['scooterId'] as num?)?.toInt();
          } else if (m['unsubscribe'] == 'frames') {
            frameScooter = null;
          }
        } catch (_) {}
      }, onDone: () {
        timer.cancel();
        frameTimer.cancel();
        ev.cancel();
      });
    })(req);
  }

  Response _index() {
    final eps = backend.api.endpoints.map((e) => '<li><code>$e</code></li>').join();
    final scooters = backend.store.scooters.values
        .map((s) => '<li><code>${s.serialNumber}</code> ${s.nickname} - ${s.status}</li>')
        .join();
    return Response.ok('''
<!doctype html><meta charset="utf-8"><title>Hexabitz eMobility mock server</title>
<style>body{font:15px/1.5 system-ui;background:#0c0f12;color:#e9ecef;max-width:860px;margin:40px auto;padding:0 20px}
code{color:#d4ff3a}h1{font-weight:600}a{color:#5ce1e6}</style>
<h1>Hexabitz eMobility mock server</h1>
<p>Simulated fleet time: ${backend.sim.now.toIso8601String()}</p>
<h2>WebSockets</h2><ul>
<li><code>/ws/link/&lt;serial or mac&gt;</code> simulated BLE link (binary 20-byte packets of the 220-byte frame; send one byte per command)</li>
<li><code>/ws/fleet?token=...</code> live fleet for staff accounts</li></ul>
<h2>REST</h2><ul>$eps</ul><h2>Scooters</h2><ul>$scooters</ul>''',
        headers: {'content-type': 'text/html; charset=utf-8'});
  }
}
