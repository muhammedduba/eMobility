import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';

import '../models/models.dart';
import '../protocol/commands.dart';
import '../protocol/frame.dart';
import 'city.dart';
import 'geo.dart';

/// Something the simulated controller reports outside the telemetry frame.
class DeviceEvent {
  DeviceEvent(this.scooterId, this.name, [this.data = const {}]);
  final int scooterId;
  final String name; // command, ring, fault, restarted, poweredOff, ...
  final Map<String, dynamic> data;
}

/// A link to the controller as a phone would see it over BLE: notification
/// packets of up to 20 bytes, plus a side channel with the phone's simulated
/// GPS and controller events.
class VirtualLink {
  VirtualLink._(this._device) {
    _sub = _device._packets.stream.listen(_packets.add);
    _metaSub = _device._meta.stream.listen(_meta.add);
  }

  final VirtualScooter _device;
  final _packets = StreamController<Uint8List>.broadcast();
  final _meta = StreamController<Map<String, dynamic>>.broadcast();
  late final StreamSubscription _sub;
  late final StreamSubscription _metaSub;
  bool _closed = false;

  Stream<Uint8List> get notifications => _packets.stream;
  Stream<Map<String, dynamic>> get meta => _meta.stream;
  int get scooterId => _device.scooter.id;

  void write(List<int> bytes) {
    if (_closed) return;
    for (final b in bytes) {
      _device.handleCommand(b, source: 'ble');
    }
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await _sub.cancel();
    await _metaSub.cancel();
    await _packets.close();
    await _meta.close();
    _device._links.remove(this);
  }
}

/// Simulated scooter hardware: controller, motor, battery pack and IMU.
class VirtualScooter {
  VirtualScooter({
    required this.scooter,
    required math.Random random,
    this.graph,
    double? batteryPercent,
    int? cycles,
  }) : _rnd = random {
    graph ??= CityGraph.damascus;
    final pct = (batteryPercent ?? (35 + _rnd.nextDouble() * 60)) / 100;
    _remainingMah = totalCapacityMah * pct;
    frame
      ..batteryCycleTimes = cycles ?? (20 + _rnd.nextInt(260))
      ..batteryChargeTimes = frame.batteryCycleTimes + _rnd.nextInt(40)
      ..totalRideMileage = 200000 + _rnd.nextInt(1800000)
      ..totalRideTime = 20000 + _rnd.nextInt(300000)
      ..totalRunTime = 60000 + _rnd.nextInt(600000)
      ..overDischargeTimes = _rnd.nextInt(3)
      ..overflowingTimes = _rnd.nextInt(2)
      ..speedLimit = 20
      ..mode = ScooterFrame.modeNormal
      ..batteryDesignVoltage = 36.0
      ..totalBatteryCapacity = totalCapacityMah.round()
      ..lockState = ScooterFrame.lockLocked;
    // one cell a touch weaker on older packs, which diagnostics can spot
    _cellOffsets = List.generate(
        10, (i) => (_rnd.nextDouble() - 0.5) * 0.012);
    if (frame.batteryCycleTimes > 200) {
      _cellOffsets[_rnd.nextInt(10)] -= 0.045;
    }
    _health = (100 - frame.batteryCycleTimes / 12).clamp(72, 100).toDouble();
    position = LatLngD(scooter.homeLat, scooter.homeLng);
    _ambient = 21 + _rnd.nextDouble() * 6;
    _mosTemp = _ambient + 2;
    _bodyTemp = _ambient + 1;
    _battT1 = _ambient + 1;
    _battT2 = _ambient + 1.4;
    _refresh(0);
  }

  static const double totalCapacityMah = 7800;
  static const double nominalPackVolt = 36.0;

  final Scooter scooter;
  CityGraph? graph;
  final math.Random _rnd;
  final ScooterFrame frame = ScooterFrame();

  final _packets = StreamController<Uint8List>.broadcast();
  final _meta = StreamController<Map<String, dynamic>>.broadcast();
  final _events = StreamController<DeviceEvent>.broadcast();
  final List<VirtualLink> _links = [];

  late LatLngD position;
  double heading = 0;
  RouteCursor? _cursor;

  bool powered = true;
  bool activated = false;

  /// A rider is on board and the simulated ride is going.
  bool riderOnBoard = false;
  String? riderName;

  /// Hard cap in km/h from the zone the scooter is in (0 = stop).
  double? zoneCap;

  /// Charging on a dock.
  bool charging = false;

  /// Firmware update in progress (0..100), blocks riding.
  double? updating;

  double _remainingMah = 0;
  late List<double> _cellOffsets;
  double _health = 100;
  double _speed = 0;
  double _targetJitter = 0;
  double _stopTimer = 0;
  double _restartTimer = 0;
  double _ringTimer = 0;
  double _ambient = 24;
  double _mosTemp = 24;
  double _bodyTemp = 24;
  double _battT1 = 24;
  double _battT2 = 24;
  double _current = 0;
  double _rideMetres = 0;
  double _rideSeconds = 0;
  double _runSeconds = 0;
  double _chargeMetres = 0;
  double _speedSum = 0;
  int _speedSamples = 0;
  double _lastHeading = 0;
  double _roll = 0;
  double _pitchPhase = 0;
  double _drainedMahThisRide = 0;
  double _frameClock = 0;
  double linkIntervalS = 0.5;

  Stream<DeviceEvent> get events => _events.stream;
  bool get online => powered && _restartTimer <= 0;
  bool get ringing => _ringTimer > 0;
  double get speed => _speed;
  double get rideMetres => _rideMetres;
  double get rideSeconds => _rideSeconds;
  double get drainedWhThisRide =>
      _drainedMahThisRide / 1000 * frame.batteryVolt.clamp(30, 42);
  int get linkCount => _links.length;

  VirtualLink openLink() {
    final link = VirtualLink._(this);
    _links.add(link);
    // a fresh link gets a frame right away, like a notify subscription
    Future.microtask(_emitFrame);
    return link;
  }

  Uint8List frameBytes() => FrameCodec.encode(frame);

  void _emit(String name, [Map<String, dynamic> data = const {}]) {
    _events.add(DeviceEvent(scooter.id, name, data));
    _meta.add({'type': 'event', 'name': name, ...data});
  }

  // ---------------------------------------------------------------- control

  /// Applies one command byte from the app or the dashboard.
  void handleCommand(int b, {String source = 'ble'}) {
    if (!powered && b != ScooterCommand.activate) return;
    if (_restartTimer > 0) return;
    switch (b) {
      case ScooterCommand.lock:
        frame.lockState = ScooterFrame.lockLocked;
      case ScooterCommand.unlock:
        if (frame.errorCode != 0 && ScooterErrors.isCritical(frame.errorCode)) {
          _emit('refused', {'reason': 'fault', 'code': frame.errorCode});
          return;
        }
        if (updating != null) {
          _emit('refused', {'reason': 'updating'});
          return;
        }
        frame.lockState = ScooterFrame.lockUnlocked;
      case ScooterCommand.restart:
        _restartTimer = 2.5;
        frame.errorCode = 0;
        _speed = 0;
        _emit('restarting');
      case ScooterCommand.powerOff:
        powered = false;
        activated = false;
        _speed = 0;
        frame.lockState = ScooterFrame.lockLocked;
        _emit('poweredOff');
      case ScooterCommand.activate:
        powered = true;
        activated = true;
      case ScooterCommand.light:
        frame.light = frame.light == 1 ? 0 : 1;
      case ScooterCommand.modeNormal:
        frame.mode = ScooterFrame.modeNormal;
      case ScooterCommand.modeEco:
        frame.mode = ScooterFrame.modeEco;
      case ScooterCommand.modeSport:
        frame.mode = ScooterFrame.modeSport;
      case ScooterCommand.ring:
        _ringTimer = 6;
        _emit('ring', {'seconds': 6});
      case ScooterCommand.requestFrame:
        _emitFrame();
      default:
        if (ScooterCommand.isSpeedLimit(b)) {
          frame.speedLimit = b.toDouble();
        } else {
          return;
        }
    }
    _emit('command',
        {'byte': b, 'name': ScooterCommand.describe(b), 'source': source});
    _refresh(0);
    _emitFrame();
  }

  void injectFault(int code) {
    frame.errorCode = code;
    _emit('fault', {'code': code});
    _emitFrame();
  }

  void clearFault() {
    frame.errorCode = 0;
    _emitFrame();
  }

  /// Starts the simulated ride from where the scooter stands.
  void boardRider(String name) {
    riderOnBoard = true;
    riderName = name;
    final g = graph!;
    final n = g.nearestNode(position);
    final next = g.nextNode(n, null, _rnd);
    _cursor = RouteCursor(g, n, next, _rnd);
    _rideMetres = 0;
    _rideSeconds = 0;
    _speedSum = 0;
    _speedSamples = 0;
    _drainedMahThisRide = 0;
    _stopTimer = 1.5;
  }

  /// Ends the ride; the scooter is left parked near where it stopped.
  void alight() {
    riderOnBoard = false;
    riderName = null;
    final p = position;
    _cursor = null;
    position = Geo.offset(p, 4 + _rnd.nextDouble() * 6, heading + 90);
    frame.lockState = ScooterFrame.lockLocked;
    frame.light = 0;
  }

  void setBatteryPercent(double pct) {
    _remainingMah = totalCapacityMah * (pct / 100).clamp(0, 1);
    _refresh(0);
  }

  // ------------------------------------------------------------- physics

  double get _modeTop => switch (frame.mode) {
        ScooterFrame.modeEco => 15,
        ScooterFrame.modeSport => 25,
        _ => 20,
      };

  double get fullSpeed => math.min(_modeTop, frame.speedLimit);

  void tick(double dt) {
    if (_restartTimer > 0) {
      _restartTimer -= dt;
      if (_restartTimer <= 0) {
        activated = true;
        _emit('restarted');
      }
      return;
    }
    if (!powered) return;
    _runSeconds += dt;
    frame.totalRunTime = frame.totalRunTime + (dt).round();
    if (_ringTimer > 0) _ringTimer -= dt;

    final canRide = riderOnBoard &&
        !frame.isLocked &&
        updating == null &&
        !(frame.errorCode != 0 && ScooterErrors.isCritical(frame.errorCode)) &&
        _remainingMah > totalCapacityMah * 0.01;

    var target = 0.0;
    var braking = false;
    if (canRide && _cursor != null) {
      if (_stopTimer > 0) {
        _stopTimer -= dt;
        braking = _speed > 0.5;
      } else {
        _targetJitter += (_rnd.nextDouble() - 0.5) * dt * 3;
        _targetJitter = _targetJitter.clamp(-3, 2);
        target = fullSpeed - 1.5 + _targetJitter;
        final (sharp, dist) = _cursor!.upcomingTurn();
        if (dist < 45 && sharp > 0.2) {
          target = math.min(target, 22 * (1 - sharp) + 6);
        }
        if (zoneCap != null) target = math.min(target, zoneCap!);
        // soft battery protection, like the controller's limp mode
        if (frame.batteryPercentage < 8) target = math.min(target, 10);
        if (frame.errorCode != 0) target = math.min(target, 12);
      }
    }
    target = target.clamp(0, 30);

    final accel = frame.mode == ScooterFrame.modeSport
        ? 3.2
        : frame.mode == ScooterFrame.modeEco
            ? 1.6
            : 2.4; // km/h per s
    final prev = _speed;
    if (_speed < target) {
      _speed = math.min(target, _speed + accel * dt);
    } else {
      final decel = braking || target == 0 ? 6.0 : 3.0;
      _speed = math.max(target, _speed - decel * dt);
      if (prev - _speed > 2.0 * dt) braking = true;
    }
    if (!riderOnBoard || frame.isLocked) {
      _speed = math.max(0, _speed - 8 * dt);
    }

    // move
    final metres = _speed / 3.6 * dt;
    if (_cursor != null && metres > 0) {
      final passed = _cursor!.advance(metres);
      position = _cursor!.position;
      heading = _cursor!.heading;
      if (passed && _rnd.nextDouble() < 0.28) {
        _stopTimer = 4 + _rnd.nextDouble() * 10; // a red light
      }
    }
    if (metres > 0) {
      _rideMetres += metres;
      _chargeMetres += metres;
      frame.totalRideMileage = frame.totalRideMileage + metres.round();
    }
    if (riderOnBoard) {
      _rideSeconds += dt;
      if (_speed > 0.5) {
        frame.totalRideTime = frame.totalRideTime + dt.round();
        _speedSum += _speed;
        _speedSamples++;
      }
    }

    // electrical
    final accelPower = math.max(0, _speed - prev) / dt * 18;
    var power = (activated ? 6.0 : 2.0) +
        (_speed > 0.2 ? 30 + 0.55 * _speed * _speed + accelPower : 0);
    if (frame.light == 1) power += 4;
    if (braking && _speed > 3) power = -25; // regen
    final volt = math.max(frame.batteryVolt, 30.0);
    if (charging) {
      _current = -2.2 * (_remainingMah < totalCapacityMah * 0.9 ? 1 : 0.35);
    } else {
      _current = power / volt;
    }
    final mah = _current * dt / 3.6;
    _remainingMah = (_remainingMah - mah).clamp(0, totalCapacityMah);
    if (mah > 0 && riderOnBoard) _drainedMahThisRide += mah;
    if (charging && _remainingMah >= totalCapacityMah * 0.995) {
      charging = false;
      frame.batteryChargeTimes++;
      frame.batteryCycleTimes++;
      _chargeMetres = 0;
      _emit('charged');
    }

    // thermal (first order towards a target)
    final load = _current.abs();
    _mosTemp += ((_ambient + load * 2.6) - _mosTemp) * (dt / 25);
    _bodyTemp += ((_ambient + load * 0.9) - _bodyTemp) * (dt / 60);
    _battT1 += ((_ambient + load * 1.2) - _battT1) * (dt / 90);
    _battT2 += ((_ambient + 0.6 + load * 1.35) - _battT2) * (dt / 95);

    // IMU: lean into turns, gentle road pitch
    final turnRate = Geo.angleDiff(_lastHeading, heading) / dt;
    _lastHeading = heading;
    final targetRoll = (turnRate * _speed / 3.6 / 9.8 * 0.6).clamp(-18, 18);
    _roll += (targetRoll - _roll) * math.min(1, dt * 3);
    _pitchPhase += dt * (0.2 + _speed / 60);

    frame.brake = braking ? 1 : 0;
    _refresh(dt);

    _frameClock += dt;
    if (_frameClock >= linkIntervalS) {
      _frameClock = 0;
      _emitFrame();
    }
  }

  void _refresh(double dt) {
    final soc = _remainingMah / totalCapacityMah;
    final sag = _current * 0.006;
    double cellV(int i) {
      // a simple Li-ion open-circuit curve
      final ocv = 3.0 +
          1.2 * (0.12 * soc + 0.88 * math.pow(soc, 0.85)) -
          (soc < 0.1 ? (0.1 - soc) * 2.0 : 0);
      return (ocv - sag + _cellOffsets[i]).clamp(2.7, 4.22);
    }

    for (var i = 0; i < 10; i++) {
      frame.cellVolts[i] = double.parse(cellV(i).toStringAsFixed(3));
    }
    final packV = frame.cellVolts.fold<double>(0, (a, b) => a + b);
    final whPerKm = switch (frame.mode) {
      ScooterFrame.modeEco => 9.0,
      ScooterFrame.modeSport => 14.0,
      _ => 11.0,
    };
    final remainingWh = _remainingMah / 1000 * nominalPackVolt;

    frame
      ..batteryPercentage = (soc * 100).round()
      ..remainingCapacity = _remainingMah.round()
      ..remainingCapacityPercentage = (soc * 100).round()
      ..batteryCapacity = _remainingMah.round()
      ..batteryVolt = packV
      ..driverVolt = packV - 0.3
      ..batteryCurrent = _current
      ..motorCurrent = _speed > 0.2 ? math.max(0, _current - 0.15) : 0
      ..scooterPower = (_current * packV).round()
      ..currentSpeed = _speed
      ..fullSpeed = fullSpeed
      ..avgSpeed = _speedSamples == 0 ? 0 : _speedSum / _speedSamples
      ..actualMileage = _chargeMetres.round().clamp(0, 32767)
      ..predictedMileage =
          (remainingWh / whPerKm * 1000 * (_health / 100)).round().clamp(0, 32767)
      ..rideMileage = _rideMetres.round().clamp(0, 32767)
      ..rideTime = _rideSeconds.round().clamp(0, 32767)
      ..runTime = _runSeconds.round().clamp(0, 32767)
      ..bodyTemp = _bodyTemp
      ..mosTemp = _mosTemp
      ..batteryTempS1 = _battT1
      ..batteryTempS2 = _battT2
      ..roll = _roll
      ..pitch = 1.2 * math.sin(_pitchPhase) + 0.4 * math.sin(_pitchPhase * 2.7)
      ..batteryHealth = _health.round()
      ..capacityCoulomb = (soc * 100).round()
      ..capacityVoltage = (((packV / 10) - 3.0) / 1.2 * 100).round().clamp(0, 100)
      ..batteryChargeCapacity =
          (totalCapacityMah * frame.batteryChargeTimes * 0.82).round()
      ..calculatedDrainCapacity = _drainedMahThisRide;
  }

  void _emitFrame() {
    if (!online) return;
    final bytes = frameBytes();
    for (final c in FrameCodec.chunk(bytes)) {
      _packets.add(c);
    }
    _meta.add({
      'type': 'gps',
      'lat': position.lat,
      'lng': position.lng,
      'heading': heading,
      'accuracy': 4 + _rnd.nextDouble() * 4,
    });
  }

  Map<String, dynamic> snapshot() => {
        'id': scooter.id,
        'serialNumber': scooter.serialNumber,
        'nickname': scooter.nickname,
        'status': scooter.status,
        'lat': position.lat,
        'lng': position.lng,
        'heading': heading,
        'speed': _speed,
        'battery': frame.batteryPercentage,
        'locked': frame.isLocked,
        'light': frame.isLightOn,
        'mode': frame.mode,
        'speedLimit': frame.speedLimit,
        'errorCode': frame.errorCode,
        'online': online,
        'charging': charging,
        'ringing': ringing,
        'mosTemp': frame.mosTemp,
        'batteryTemp': math.max(frame.batteryTempS1, frame.batteryTempS2),
        'rider': riderName,
        'firmware': scooter.firmware,
        'updating': updating,
        'zoneCap': zoneCap,
        'links': _links.length,
      };

  Future<void> dispose() async {
    for (final l in [..._links]) {
      await l.close();
    }
    await _packets.close();
    await _meta.close();
    await _events.close();
  }
}
