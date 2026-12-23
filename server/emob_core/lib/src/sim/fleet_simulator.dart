import 'dart:async';
import 'dart:math' as math;

import '../models/models.dart';
import '../protocol/commands.dart';
import '../store/emob_store.dart';
import 'geo.dart';
import 'virtual_scooter.dart';

/// A message for live dashboards: an alert, a ride starting or ending, a
/// command, a firmware step.
class FleetEvent {
  FleetEvent(this.type, this.data);
  final String type;
  final Map<String, dynamic> data;
  Map<String, dynamic> toJson() => {'type': type, ...data};
}

/// Runs every scooter of the store as simulated hardware, rides some of them
/// with simulated riders, enforces zones and raises alerts.
class FleetSimulator {
  FleetSimulator(this.store, {int seed = 11, this.tickMs = 250})
      : _rnd = math.Random(seed);

  final EmobStore store;
  final int tickMs;
  final math.Random _rnd;
  final Map<int, VirtualScooter> devices = {};
  final _events = StreamController<FleetEvent>.broadcast();
  final Map<int, StreamSubscription> _deviceSubs = {};
  Timer? _timer;
  DateTime _clock = DateTime.now().toUtc();
  double _trackClock = 0;
  double _ghostClock = 0;

  // edge-triggered alert memory
  final Map<int, bool> _lowBattery = {};
  final Map<int, bool> _overheat = {};
  final Map<int, int?> _zoneIn = {};
  final Map<int, bool> _outOfArea = {};
  final Map<int, DateTime> _ghostEndsAt = {};

  Stream<FleetEvent> get events => _events.stream;

  void start() {
    for (final s in store.scooters.values) {
      _ensureDevice(s);
    }
    // rides that were left open by a previous run
    for (final r in store.rides.values.where((r) => r.active)) {
      final u = store.users[r.userId];
      final d = devices[r.scooterId];
      if (u == null || d == null) continue;
      if (u.virtual) {
        _finishRide(r, endedBy: 'restart');
      } else {
        store.scooters[r.scooterId]?.status = ScooterStatus.inUse;
        d.boardRider(u.fullName);
      }
    }
    _timer ??= Timer.periodic(Duration(milliseconds: tickMs), (_) {
      step(tickMs / 1000);
    });
  }

  VirtualScooter _ensureDevice(Scooter s) {
    return devices.putIfAbsent(s.id, () {
      final d = VirtualScooter(scooter: s, random: math.Random(s.id * 31 + 7));
      if (s.status == ScooterStatus.charging) {
        d.charging = true;
        d.setBatteryPercent(18 + _rnd.nextDouble() * 30);
      }
      if (s.status == ScooterStatus.maintenance) {
        d.injectFault(s.id.isEven ? 15 : 39);
      }
      if (s.status == ScooterStatus.offline) d.powered = false;
      d.frame.speedLimit = store.settings.defaultSpeedLimit.toDouble();
      _deviceSubs[s.id] = d.events.listen((e) => _onDeviceEvent(d, e));
      return d;
    });
  }

  VirtualScooter? device(int scooterId) {
    final s = store.scooters[scooterId];
    if (s == null) return null;
    return _ensureDevice(s);
  }

  void removeDevice(int scooterId) {
    _deviceSubs.remove(scooterId)?.cancel();
    devices.remove(scooterId)?.dispose();
  }

  void _onDeviceEvent(VirtualScooter d, DeviceEvent e) {
    switch (e.name) {
      case 'fault':
        final code = e.data['code'] as int;
        final a = store.addAlert(
          type: AlertType.fault,
          severity: ScooterErrors.isCritical(code)
              ? AlertSeverity.critical
              : AlertSeverity.warning,
          message: '${d.scooter.serialNumber} reported fault $code',
          scooterId: d.scooter.id,
          code: code,
          rideId: store.activeRideForScooter(d.scooter.id)?.id,
        );
        final ride = store.activeRideForScooter(d.scooter.id);
        if (ride != null && !ride.faults.contains(code)) {
          ride.faults = [...ride.faults, code];
        }
        _emit('alert', a.toJson());
      case 'poweredOff':
        final a = store.addAlert(
            type: AlertType.offline,
            severity: AlertSeverity.warning,
            message: '${d.scooter.serialNumber} was powered off',
            scooterId: d.scooter.id);
        _emit('alert', a.toJson());
      case 'charged':
        if (d.scooter.status == ScooterStatus.charging) {
          d.scooter.status = ScooterStatus.available;
        }
        _emit('charged', {'scooterId': d.scooter.id});
      case 'command':
        _emit('command', {'scooterId': d.scooter.id, ...e.data});
      case 'ring':
        _emit('ring', {'scooterId': d.scooter.id});
      default:
        _emit(e.name, {'scooterId': d.scooter.id, ...e.data});
    }
  }

  void _emit(String type, Map<String, dynamic> data) {
    if (!_events.isClosed) _events.add(FleetEvent(type, data));
  }

  /// Advances the world by [dt] seconds. Public so tests can drive it.
  void step(double dt) {
    _clock = _clock.add(Duration(milliseconds: (dt * 1000).round()));
    final activeZones = store.zones.values.where((z) => z.active).toList();
    for (final d in devices.values) {
      _applyZones(d, activeZones);
      d.tick(dt);
      _watch(d);
    }
    _trackClock += dt;
    if (_trackClock >= 3) {
      _trackClock = 0;
      _recordTracks();
    }
    _ghostClock += dt;
    if (_ghostClock >= 5) {
      _ghostClock = 0;
      _runGhosts();
      _runRollouts(5);
    }
  }

  void _applyZones(VirtualScooter d, List<Zone> zones) {
    double? cap;
    int? inside;
    var inArea = true;
    final hasArea = zones.any((z) => z.type == ZoneType.serviceArea);
    if (hasArea) {
      inArea = zones
          .where((z) => z.type == ZoneType.serviceArea)
          .any((z) => Geo.inPolygon(d.position, z.points));
    }
    for (final z in zones) {
      if (z.type == ZoneType.serviceArea) continue;
      if (!Geo.inPolygon(d.position, z.points)) continue;
      if (z.type == ZoneType.slow) {
        cap = cap == null ? z.speedCap : math.min(cap, z.speedCap);
        inside = z.id;
      } else if (z.type == ZoneType.noRide) {
        cap = 4; // walking pace, the rider has to push through
        inside = z.id;
      } else if (z.type == ZoneType.noParking) {
        inside ??= z.id;
      }
    }
    if (!inArea) cap = cap == null ? 8 : math.min(cap, 8);
    d.zoneCap = cap;

    final id = d.scooter.id;
    if (d.riderOnBoard && inside != _zoneIn[id] && inside != null) {
      final z = store.zones[inside]!;
      if (z.type != ZoneType.noParking) {
        final a = store.addAlert(
            type: AlertType.geofence,
            severity: z.type == ZoneType.noRide
                ? AlertSeverity.warning
                : AlertSeverity.info,
            message:
                '${d.scooter.serialNumber} entered ${z.name} (${z.type == ZoneType.noRide ? 'no riding' : 'max ${z.speedCap.round()} km/h'})',
            scooterId: id,
            rideId: store.activeRideForScooter(id)?.id);
        _emit('alert', a.toJson());
      }
    }
    _zoneIn[id] = inside;
    if (d.riderOnBoard && !inArea && _outOfArea[id] != true) {
      final a = store.addAlert(
          type: AlertType.geofence,
          severity: AlertSeverity.warning,
          message: '${d.scooter.serialNumber} left the service area',
          scooterId: id,
          rideId: store.activeRideForScooter(id)?.id);
      _emit('alert', a.toJson());
    }
    _outOfArea[id] = !inArea;
  }

  Zone? zoneAt(LatLngD p, {String? type}) {
    for (final z in store.zones.values) {
      if (!z.active || (type != null && z.type != type)) continue;
      if (Geo.inPolygon(p, z.points)) return z;
    }
    return null;
  }

  void _watch(VirtualScooter d) {
    final id = d.scooter.id;
    final pct = d.frame.batteryPercentage;
    final low = pct <= store.settings.lowBatteryThreshold;
    if (low && _lowBattery[id] != true && !d.charging) {
      final a = store.addAlert(
          type: AlertType.lowBattery,
          severity: pct < 6 ? AlertSeverity.critical : AlertSeverity.warning,
          message: '${d.scooter.serialNumber} battery at $pct%',
          scooterId: id,
          rideId: store.activeRideForScooter(id)?.id);
      _emit('alert', a.toJson());
    }
    _lowBattery[id] = low;
    final hot = d.frame.mosTemp >= store.settings.overheatThreshold ||
        d.frame.batteryTempS2 >= store.settings.overheatThreshold;
    if (hot && _overheat[id] != true) {
      final a = store.addAlert(
          type: AlertType.overheat,
          severity: AlertSeverity.critical,
          message:
              '${d.scooter.serialNumber} is running hot (${d.frame.mosTemp.toStringAsFixed(0)} °C)',
          scooterId: id);
      _emit('alert', a.toJson());
    }
    _overheat[id] = hot;
  }

  void _recordTracks() {
    for (final r in store.rides.values.where((r) => r.active)) {
      final d = devices[r.scooterId];
      if (d == null) continue;
      final t = _clock.difference(r.startedAt).inSeconds;
      r.track.add(TrackPoint(
          t,
          double.parse(d.position.lat.toStringAsFixed(6)),
          double.parse(d.position.lng.toStringAsFixed(6)),
          double.parse(d.speed.toStringAsFixed(1)),
          d.frame.batteryPercentage));
      r
        ..distanceM = d.rideMetres
        ..durationS = d.rideSeconds.round()
        ..maxSpeed = math.max(r.maxSpeed, d.speed)
        ..avgSpeed = d.frame.avgSpeed
        ..endBattery = d.frame.batteryPercentage
        ..energyWh = d.drainedWhThisRide;
    }
  }

  // ------------------------------------------------------------ rides

  /// Starts a ride for [user] on [scooterId]. Returns null if it cannot.
  Ride? startRide(AppUser user, int scooterId) {
    final s = store.scooters[scooterId];
    final d = device(scooterId);
    if (s == null || d == null) return null;
    final ride = Ride(
      id: store.nextId('ride'),
      userId: user.id,
      scooterId: scooterId,
      startedAt: _clock,
      startBattery: d.frame.batteryPercentage,
      endBattery: d.frame.batteryPercentage,
      currency: store.settings.currency,
    );
    store.rides[ride.id] = ride;
    s.status = ScooterStatus.inUse;
    d.boardRider(user.fullName);
    _emit('rideStarted', {
      'rideId': ride.id,
      'scooterId': scooterId,
      'userId': user.id,
      'rider': user.fullName,
    });
    store.touch();
    return ride;
  }

  Ride finishRide(Ride r, {String endedBy = 'rider'}) =>
      _finishRide(r, endedBy: endedBy);

  Ride _finishRide(Ride r, {required String endedBy}) {
    final d = devices[r.scooterId];
    r.endedAt = _clock;
    if (d != null) {
      r
        ..distanceM = math.max(r.distanceM, d.rideMetres)
        ..durationS = math.max(r.durationS, d.rideSeconds.round())
        ..avgSpeed = d.frame.avgSpeed
        ..endBattery = d.frame.batteryPercentage
        ..energyWh = d.drainedWhThisRide;
      final pos = d.position;
      d.alight();
      final np = zoneAt(pos, type: ZoneType.noParking);
      if (np != null) {
        final a = store.addAlert(
            type: AlertType.noParking,
            severity: AlertSeverity.info,
            message: '${d.scooter.serialNumber} was parked in ${np.name}',
            scooterId: d.scooter.id,
            rideId: r.id);
        _emit('alert', a.toJson());
      }
    }
    if (r.durationS == 0) {
      r.durationS = _clock.difference(r.startedAt).inSeconds;
    }
    final minutes = r.durationS / 60;
    r.cost = double.parse((store.settings.unlockFee +
            store.settings.perMinute * minutes)
        .toStringAsFixed(2));
    r.currency = store.settings.currency;
    r.endedBy = endedBy;
    final s = store.scooters[r.scooterId];
    if (s != null && s.status == ScooterStatus.inUse) {
      s.status = ScooterStatus.available;
    }
    _ghostEndsAt.remove(r.scooterId);
    _emit('rideEnded', {
      'rideId': r.id,
      'scooterId': r.scooterId,
      'userId': r.userId,
      'distanceM': r.distanceM,
    });
    store.touch();
    return r;
  }

  void _runGhosts() {
    final settings = store.settings;
    // finish ghost rides whose time is up
    for (final e in [..._ghostEndsAt.entries]) {
      if (_clock.isAfter(e.value)) {
        final r = store.activeRideForScooter(e.key);
        if (r != null) _finishRide(r, endedBy: 'rider');
        _ghostEndsAt.remove(e.key);
      }
    }
    if (!settings.ghostRiders) {
      for (final id in [..._ghostEndsAt.keys]) {
        final r = store.activeRideForScooter(id);
        if (r != null) _finishRide(r, endedBy: 'rider');
      }
      return;
    }
    if (_ghostEndsAt.length >= settings.ghostRiderCount) return;
    if (_rnd.nextDouble() > 0.5) return;
    final busyUsers = store.rides.values
        .where((r) => r.active)
        .map((r) => r.userId)
        .toSet();
    final ghosts = store.users.values
        .where((u) => u.virtual && u.active && !busyUsers.contains(u.id))
        .toList();
    final free = store.scooters.values.where((s) {
      final d = devices[s.id];
      return s.status == ScooterStatus.available &&
          d != null &&
          d.online &&
          d.frame.batteryPercentage > 25 &&
          d.frame.errorCode == 0 &&
          d.linkCount == 0;
    }).toList();
    if (ghosts.isEmpty || free.isEmpty) return;
    final u = ghosts[_rnd.nextInt(ghosts.length)];
    final s = free[_rnd.nextInt(free.length)];
    final d = devices[s.id]!;
    final r = startRide(u, s.id);
    if (r == null) return;
    d.handleCommand(ScooterCommand.activate, source: 'ghost');
    d.handleCommand(
        [ScooterCommand.modeNormal, ScooterCommand.modeEco, ScooterCommand.modeSport][_rnd.nextInt(3)],
        source: 'ghost');
    d.handleCommand(ScooterCommand.unlock, source: 'ghost');
    if (_rnd.nextDouble() < 0.4) d.handleCommand(ScooterCommand.light, source: 'ghost');
    _ghostEndsAt[s.id] =
        _clock.add(Duration(seconds: 180 + _rnd.nextInt(720)));
  }

  // --------------------------------------------------------- firmware

  FirmwareRollout startRollout(FirmwareRelease release, List<int> scooterIds) {
    final ro = FirmwareRollout(
      id: store.nextId('rollout'),
      releaseId: release.id,
      progress: {for (final id in scooterIds) id: 0},
      startedAt: _clock,
    );
    store.rollouts[ro.id] = ro;
    _emit('rollout', ro.toJson());
    store.touch();
    return ro;
  }

  void _runRollouts(double dt) {
    for (final ro in store.rollouts.values) {
      if (ro.done) continue;
      final rel = store.releases[ro.releaseId];
      if (rel == null) continue;
      for (final id in ro.progress.keys.toList()) {
        final p = ro.progress[id]!;
        if (p >= 100 || p < 0) continue;
        final d = devices[id];
        if (d == null) {
          ro.progress[id] = -1;
          continue;
        }
        // only parked, online scooters take the update
        if (d.riderOnBoard || !d.online) {
          d.updating = null;
          continue;
        }
        final next = math.min(100.0, p + 6 + _rnd.nextDouble() * 14);
        if (_rnd.nextDouble() < 0.01) {
          ro.progress[id] = -1;
          d.updating = null;
          final a = store.addAlert(
              type: AlertType.firmware,
              severity: AlertSeverity.warning,
              message:
                  '${d.scooter.serialNumber} failed to install ${rel.version}',
              scooterId: id);
          _emit('alert', a.toJson());
          continue;
        }
        ro.progress[id] = next;
        d.updating = next >= 100 ? null : next;
        if (next >= 100) {
          d.scooter.firmware = rel.version;
        }
      }
      _emit('rollout', ro.toJson());
      if (ro.done) {
        final ok = ro.progress.values.where((p) => p >= 100).length;
        final a = store.addAlert(
            type: AlertType.firmware,
            severity: AlertSeverity.info,
            message: 'Firmware ${rel.version} installed on $ok of ${ro.progress.length} scooters');
        _emit('alert', a.toJson());
        store.touch();
      }
    }
  }

  // --------------------------------------------------------- snapshot

  List<Map<String, dynamic>> snapshot() {
    final out = <Map<String, dynamic>>[];
    for (final s in store.scooters.values) {
      final d = devices[s.id];
      if (d == null) continue;
      final ride = store.activeRideForScooter(s.id);
      out.add({...d.snapshot(), 'rideId': ride?.id, 'userId': ride?.userId});
    }
    return out;
  }

  DateTime get now => _clock;

  Future<void> dispose() async {
    _timer?.cancel();
    for (final s in _deviceSubs.values) {
      await s.cancel();
    }
    for (final d in devices.values) {
      await d.dispose();
    }
    await _events.close();
  }
}
