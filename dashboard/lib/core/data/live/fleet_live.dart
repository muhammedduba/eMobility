import 'dart:async';
import 'dart:convert';

import 'package:emob_core/emob_core.dart';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../app/app_settings.dart';
import '../demo/embedded_backend.dart';
import '../network/services/api/api_urls.dart';

/// One scooter as the live feed reports it.
class LiveScooter {
  LiveScooter(this.j);
  final Map<String, dynamic> j;

  int get id => (j['id'] as num).toInt();
  String get serial => j['serialNumber'] as String? ?? '';
  String get nickname => j['nickname'] as String? ?? '';
  String get status => j['status'] as String? ?? '';
  LatLngD get pos => LatLngD((j['lat'] as num).toDouble(), (j['lng'] as num).toDouble());
  double get heading => (j['heading'] as num?)?.toDouble() ?? 0;
  double get speed => (j['speed'] as num?)?.toDouble() ?? 0;
  int get battery => (j['battery'] as num?)?.toInt() ?? 0;
  bool get locked => j['locked'] as bool? ?? true;
  bool get light => j['light'] as bool? ?? false;
  bool get online => j['online'] as bool? ?? false;
  bool get charging => j['charging'] as bool? ?? false;
  bool get ringing => j['ringing'] as bool? ?? false;
  int get mode => (j['mode'] as num?)?.toInt() ?? 0;
  double get speedLimit => (j['speedLimit'] as num?)?.toDouble() ?? 20;
  int get errorCode => (j['errorCode'] as num?)?.toInt() ?? 0;
  String? get rider => j['rider'] as String?;
  int? get rideId => (j['rideId'] as num?)?.toInt();
  double get mosTemp => (j['mosTemp'] as num?)?.toDouble() ?? 0;
  double? get updating => (j['updating'] as num?)?.toDouble();
  double? get zoneCap => (j['zoneCap'] as num?)?.toDouble();
  String get firmware => j['firmware'] as String? ?? '';
}

/// The live fleet: positions and state of every scooter once a second, plus
/// the event feed (alerts, rides, commands). Comes from the server's
/// WebSocket, or straight from the in-page simulator in demo mode.
class FleetLive with ChangeNotifier {
  final Map<int, LiveScooter> scooters = {};
  final List<Map<String, dynamic>> events = [];
  final Map<int, List<LatLngD>> trails = {};
  final _eventStream = StreamController<Map<String, dynamic>>.broadcast();
  WebSocketChannel? _ch;
  Timer? _timer;
  StreamSubscription? _simSub;
  int unreadAlerts = 0;
  bool connected = false;
  DateTime? lastUpdate;
  int? _frameScooter;
  Map<String, dynamic>? lastFrame;
  String? lastFrameHex;
  Timer? _retry;

  Stream<Map<String, dynamic>> get eventStream => _eventStream.stream;

  void start() {
    stop();
    if (AppSettings.mode == ConnectionMode.demo) {
      final b = EmbeddedBackend.backend;
      _simSub = b.sim.events.listen((e) => _onEvent(e.toJson()));
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        _onFleet(b.sim.snapshot());
        final id = _frameScooter;
        if (id != null) {
          final d = b.sim.devices[id];
          if (d != null) {
            lastFrame = d.frame.toJson();
            lastFrameHex = FrameCodec.toHex(d.frameBytes());
          }
        }
      });
      _onFleet(b.sim.snapshot());
      unreadAlerts = b.store.alerts.values.where((a) => !a.read).length;
      connected = true;
      notifyListeners();
    } else {
      _connect();
    }
  }

  void _connect() {
    try {
      final ch = WebSocketChannel.connect(Uri.parse('${ApiUrls.fleetSocket}?token=${AppSettings.token}'));
      _ch = ch;
      ch.stream.listen((m) {
        if (m is! String) return;
        final j = jsonDecode(m) as Map<String, dynamic>;
        switch (j['type']) {
          case 'fleet':
            connected = true;
            _onFleet((j['scooters'] as List).cast<Map<String, dynamic>>());
          case 'frame':
            if ((j['scooterId'] as num?)?.toInt() == _frameScooter) {
              lastFrame = j['frame'] as Map<String, dynamic>;
              lastFrameHex = j['hex'] as String;
            }
          default:
            _onEvent(j);
        }
      }, onDone: _lost, onError: (_) => _lost());
      if (_frameScooter != null) watchFrames(_frameScooter);
    } catch (e) {
      debugPrint('fleet socket failed: $e');
      _lost();
    }
  }

  void _lost() {
    connected = false;
    notifyListeners();
    _retry?.cancel();
    _retry = Timer(const Duration(seconds: 3), () {
      if (AppSettings.isSignedIn && AppSettings.mode == ConnectionMode.server) _connect();
    });
  }

  void _onFleet(List<Map<String, dynamic>> list) {
    final seen = <int>{};
    for (final j in list) {
      final s = LiveScooter(j);
      seen.add(s.id);
      scooters[s.id] = s;
      final t = trails.putIfAbsent(s.id, () => []);
      if (s.speed > 0.5) {
        if (t.isEmpty || Geo.distanceM(t.last, s.pos) > 4) t.add(s.pos);
        if (t.length > 90) t.removeAt(0);
      } else if (s.rideId == null) {
        t.clear();
      }
    }
    scooters.removeWhere((k, _) => !seen.contains(k));
    lastUpdate = DateTime.now();
    notifyListeners();
  }

  void _onEvent(Map<String, dynamic> e) {
    if (e['type'] == 'fleet' || e['type'] == 'frame') return;
    if (e['type'] == 'command' && e['source'] == 'ghost') return;
    events.insert(0, {...e, 'at': DateTime.now().toIso8601String()});
    if (events.length > 80) events.removeLast();
    if (e['type'] == 'alert') unreadAlerts++;
    _eventStream.add(e);
    notifyListeners();
  }

  void setUnread(int n) {
    unreadAlerts = n;
    notifyListeners();
  }

  /// Ask for the raw frames of one scooter (frame inspector).
  void watchFrames(int? scooterId) {
    _frameScooter = scooterId;
    lastFrame = null;
    lastFrameHex = null;
    _ch?.sink.add(jsonEncode(scooterId == null ? {'unsubscribe': 'frames'} : {'subscribe': 'frames', 'scooterId': scooterId}));
  }

  int count(bool Function(LiveScooter) f) => scooters.values.where(f).length;

  void stop() {
    _timer?.cancel();
    _retry?.cancel();
    _simSub?.cancel();
    _ch?.sink.close();
    _ch = null;
    connected = false;
  }

  @override
  void dispose() {
    stop();
    _eventStream.close();
    super.dispose();
  }
}
