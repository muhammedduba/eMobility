import 'dart:async';

import 'package:emob_core/emob_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../app/app_settings.dart';
import '../hardware/scooter_transport.dart';

/// Where the link to the scooter stands, step by step.
enum LinkPhase { idle, scanning, found, connecting, services, notify, activating, ready, reconnecting, lost, failed }

/// Owns the link to the scooter: connects through the transport of the
/// current [ConnectionMode], rebuilds the 220-byte frames, keeps the latest
/// one, and writes the one-byte commands. Same role and command names as the
/// original app's BleProvider.
class BleProvider with ChangeNotifier {
  // commands (original firmware set)
  static const int writePowerOff = ScooterCommand.powerOff;
  static const int writeRestart = ScooterCommand.restart;
  static const int writeLock = ScooterCommand.lock;
  static const int writeActivate = ScooterCommand.activate;
  static const int writeUnLock = ScooterCommand.unlock;
  static const int normalMode = ScooterCommand.modeNormal;
  static const int ecoMode = ScooterCommand.modeEco;
  static const int sportMode = ScooterCommand.modeSport;
  static const int writeLight = ScooterCommand.light;
  // extensions
  static const int writeRing = ScooterCommand.ring;
  static const int writeRequestFrame = ScooterCommand.requestFrame;

  ScooterTransport? _transport;
  final FrameAssembler _asm = FrameAssembler();
  final _frames = StreamController<ScooterFrame>.broadcast();
  final _events = StreamController<Map<String, dynamic>>.broadcast();
  final List<StreamSubscription> _subs = [];

  LinkPhase phase = LinkPhase.idle;
  String? error;
  String? deviceId;
  ScooterFrame? frame;
  LatLngD? gps;
  double heading = 0;
  DateTime? lastFrameAt;
  int framesReceived = 0;
  int bytesReceived = 0;
  int reconnects = 0;
  bool _userClosed = false;

  /// Commands written, newest first, for the diagnostics log.
  final List<(DateTime, int)> commandLog = [];

  Stream<ScooterFrame> get frames => _frames.stream;
  Stream<Map<String, dynamic>> get events => _events.stream;
  bool get isReady => phase == LinkPhase.ready;
  bool get isBusy => const {
        LinkPhase.scanning,
        LinkPhase.found,
        LinkPhase.connecting,
        LinkPhase.services,
        LinkPhase.notify,
        LinkPhase.activating,
        LinkPhase.reconnecting
      }.contains(phase);
  bool get isSimulated => _transport?.isSimulated ?? AppSettings.mode != ConnectionMode.ble;

  ScooterTransport _newTransport() => switch (AppSettings.mode) {
        ConnectionMode.demo => EmbeddedTransport(),
        ConnectionMode.server => SimTransport(),
        ConnectionMode.ble => BleTransport(),
      };

  Future<List<ScanHit>> scan() async {
    final t = _transport ?? _newTransport();
    try {
      return await t.scan();
    } catch (e) {
      debugPrint('scan failed: $e');
      return const [];
    }
  }

  void _setPhase(LinkPhase p) {
    phase = p;
    notifyListeners();
  }

  /// Connects to the scooter with this MAC (or serial in the simulators).
  Future<bool> connectToDevice(String id) async {
    if (isReady && deviceId == id) return true;
    await _teardown();
    _userClosed = false;
    deviceId = id;
    error = null;
    frame = null;
    _asm.reset();
    final t = _newTransport();
    _transport = t;
    try {
      await t.connect(id, onStep: (s) {
        _setPhase(switch (s) {
          'scanning' => LinkPhase.scanning,
          'found' => LinkPhase.found,
          'connecting' => LinkPhase.connecting,
          'services' => LinkPhase.services,
          _ => LinkPhase.notify,
        });
      });
    } catch (e) {
      error = '$e';
      _setPhase(LinkPhase.failed);
      return false;
    }
    _subs
      ..add(t.notifications.listen(_onPacket))
      ..add(t.meta.listen(_onMeta));
    unawaited(t.lost.then((_) => _onLost()));
    _setPhase(LinkPhase.activating);
    await Future.delayed(const Duration(milliseconds: 100));
    await t.write([writeActivate]);
    // wait for the first full frame, the real sign of life
    try {
      await frames.first.timeout(const Duration(seconds: 8));
    } catch (_) {
      error = 'The scooter did not send any data';
      await _teardown();
      _setPhase(LinkPhase.failed);
      return false;
    }
    reconnects = 0;
    HapticFeedback.mediumImpact();
    _setPhase(LinkPhase.ready);
    return true;
  }

  void _onPacket(List<int> p) {
    bytesReceived += p.length;
    for (final f in _asm.add(p)) {
      frame = f;
      framesReceived++;
      lastFrameAt = DateTime.now();
      _frames.add(f);
      notifyListeners();
    }
  }

  void _onMeta(Map<String, dynamic> m) {
    if (m['type'] == 'gps') {
      gps = LatLngD((m['lat'] as num).toDouble(), (m['lng'] as num).toDouble());
      heading = (m['heading'] as num?)?.toDouble() ?? heading;
    } else if (m['type'] == 'event') {
      _events.add(m);
    }
  }

  Future<void> _onLost() async {
    if (_userClosed) return;
    final id = deviceId;
    if (id == null) return;
    _setPhase(LinkPhase.reconnecting);
    for (var i = 0; i < 3 && !_userClosed; i++) {
      reconnects++;
      await Future.delayed(Duration(milliseconds: 800 * (i + 1)));
      if (await connectToDevice(id)) return;
    }
    if (!_userClosed) _setPhase(LinkPhase.lost);
  }

  Future<void> writeData(List<int> data) async {
    if (!isReady) return;
    for (final b in data) {
      commandLog.insert(0, (DateTime.now(), b));
    }
    if (commandLog.length > 40) commandLog.removeRange(40, commandLog.length);
    await _transport?.write(data);
  }

  Future<void> lock() => writeData([writeLock]);
  Future<void> unlock() => writeData([writeUnLock]);
  Future<void> toggleLight() => writeData([writeLight]);
  Future<void> ring() => writeData([writeRing]);
  Future<void> restart() => writeData([writeRestart]);
  Future<void> requestFrame() => writeData([writeRequestFrame]);
  Future<void> setMode(int mode) => writeData([ScooterCommand.forMode(mode)]);
  Future<void> setSpeedLimit(int kmh) => writeData(
      [kmh.clamp(ScooterCommand.minSpeedLimit, ScooterCommand.maxSpeedLimit)]);

  Future<void> _teardown() async {
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    final t = _transport;
    _transport = null;
    await t?.disconnect();
  }

  Future<void> disconnectFromDevice() async {
    _userClosed = true;
    await _teardown();
    deviceId = null;
    frame = null;
    _setPhase(LinkPhase.idle);
  }

  @override
  void dispose() {
    _teardown();
    _frames.close();
    _events.close();
    super.dispose();
  }
}
