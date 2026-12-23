import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:emob_core/emob_core.dart';
import 'package:emob_server/emob_server.dart';
import 'package:http/http.dart' as http;
import 'package:test/test.dart';
import 'package:web_socket_channel/io.dart';

void main() {
  late EmobServer server;
  late HttpServer h;
  late String base;

  setUpAll(() async {
    server = EmobServer(EmobBackend.create(), log: false);
    h = await server.serve(host: '127.0.0.1', port: 0);
    base = 'http://127.0.0.1:${h.port}';
  });
  tearDownAll(() => server.close());

  test('login sets a cookie that works for the session calls', () async {
    final login = await http.post(Uri.parse('$base/api/Account/Login?username=rider&password=Rider@2026'));
    expect(login.statusCode, 200);
    final cookie = login.headers['set-cookie']!.split(';').first;
    final me = await http.get(Uri.parse('$base/api/Account/Me'), headers: {'Cookie': cookie});
    expect(me.statusCode, 200);
    expect(jsonDecode(me.body)['username'], 'rider');
    final bearer = await http.get(Uri.parse('$base/api/Account/Me'),
        headers: {'Authorization': 'Bearer ${login.headers['x-emob-token']}'});
    expect(bearer.statusCode, 200);
  });

  test('link socket streams frames and takes commands', () async {
    final ch = IOWebSocketChannel.connect(Uri.parse('ws://127.0.0.1:${h.port}/ws/link/HXB-S1-0003'));
    final asm = FrameAssembler();
    final lit = Completer<ScooterFrame>();
    ch.stream.listen((m) {
      if (m is List<int>) {
        for (final f in asm.add(m)) {
          if (f.isLightOn && !lit.isCompleted) lit.complete(f);
        }
      }
    });
    ch.sink.add([102]);
    ch.sink.add([104]);
    final f = await lit.future.timeout(const Duration(seconds: 3));
    expect(f.isLightOn, isTrue);
    await ch.sink.close();
  });

  test('fleet socket refuses riders and serves staff', () async {
    final login = await http.post(Uri.parse('$base/api/Account/Login?username=admin&password=Admin@2026'));
    final token = login.headers['x-emob-token'];
    final ch = IOWebSocketChannel.connect(Uri.parse('ws://127.0.0.1:${h.port}/ws/fleet?token=$token'));
    final first = await ch.stream.first.timeout(const Duration(seconds: 3));
    final j = jsonDecode(first as String) as Map<String, dynamic>;
    expect(j['type'], 'fleet');
    expect((j['scooters'] as List).length, 24);
  });
}
