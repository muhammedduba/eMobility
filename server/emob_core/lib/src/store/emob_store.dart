import 'dart:convert';
import 'dart:math' as math;

import 'package:crypto/crypto.dart';

import '../models/models.dart';
import '../sim/city.dart';
import '../sim/geo.dart';

/// In-memory database for the mock backend, with seed data and JSON
/// snapshots so the shelf server can keep state between runs.
class EmobStore {
  EmobStore();

  final Map<int, AppUser> users = {};
  final Map<int, Organization> organizations = {};
  final Map<int, Scooter> scooters = {};
  final Map<int, Ride> rides = {};
  final Map<int, Zone> zones = {};
  final Map<int, FleetAlert> alerts = {};
  final Map<int, FirmwareRelease> releases = {};
  final Map<int, FirmwareRollout> rollouts = {};

  /// token -> userId
  final Map<String, int> tokens = {};

  /// scooterId -> last reading the app posted
  final Map<int, Map<String, dynamic>> lastReadings = {};
  FleetSettings settings = FleetSettings();

  final Map<String, int> _seq = {};
  int nextId(String table) => _seq[table] = (_seq[table] ?? 0) + 1;

  void Function()? onChanged;
  void touch() => onChanged?.call();

  static String hashPassword(String password) =>
      sha256.convert(utf8.encode('hexabitz-emob:$password')).toString();

  AppUser? findUser(String username) {
    final u = username.trim().toLowerCase();
    for (final x in users.values) {
      if (x.username.toLowerCase() == u) return x;
    }
    return null;
  }

  Organization? findOrganization(String name) {
    final n = name.trim().toLowerCase();
    for (final o in organizations.values) {
      if (o.name.toLowerCase() == n) return o;
    }
    return null;
  }

  Scooter? findScooterBySerial(String serial) {
    final s = serial.trim().toUpperCase();
    for (final x in scooters.values) {
      if (x.serialNumber.toUpperCase() == s) return x;
    }
    return null;
  }

  Ride? activeRideForUser(int userId) {
    for (final r in rides.values) {
      if (r.userId == userId && r.active) return r;
    }
    return null;
  }

  Ride? activeRideForScooter(int scooterId) {
    for (final r in rides.values) {
      if (r.scooterId == scooterId && r.active) return r;
    }
    return null;
  }

  FleetAlert addAlert({
    required String type,
    required String severity,
    required String message,
    int? scooterId,
    int? rideId,
    int? code,
    DateTime? at,
  }) {
    final a = FleetAlert(
      id: nextId('alert'),
      type: type,
      severity: severity,
      message: message,
      scooterId: scooterId,
      rideId: rideId,
      code: code,
      createdAt: at,
    );
    alerts[a.id] = a;
    // keep the list bounded
    if (alerts.length > 600) {
      final oldest = alerts.keys.toList()..sort();
      for (final k in oldest.take(alerts.length - 600)) {
        alerts.remove(k);
      }
    }
    return a;
  }

  // --------------------------------------------------------------- seed

  void seed({int seed = 2026, DateTime? now}) {
    final rnd = math.Random(seed);
    now ??= DateTime.now().toUtc();
    final g = CityGraph.damascus;

    final hex = Organization(
        id: nextId('org'),
        name: 'Hexabitz Mobility',
        city: 'Damascus',
        colorHex: '#D4FF3A',
        createdAt: now.subtract(const Duration(days: 220)));
    final campus = Organization(
        id: nextId('org'),
        name: 'Campus Ride',
        city: 'Damascus',
        colorHex: '#5CE1E6',
        createdAt: now.subtract(const Duration(days: 90)));
    organizations[hex.id] = hex;
    organizations[campus.id] = campus;

    AppUser user(String username, String password, String first, String last,
        int role,
        {int? org, bool virtual = false, int daysAgo = 60}) {
      final u = AppUser(
        id: nextId('user'),
        username: username,
        passwordHash: hashPassword(password),
        firstName: first,
        lastName: last,
        role: role,
        organizationId: org,
        email: '$username@example.com',
        phone: '+963 9${rnd.nextInt(90000000) + 10000000}',
        virtual: virtual,
        createdAt: now!.subtract(Duration(days: daysAgo)),
      );
      users[u.id] = u;
      return u;
    }

    user('admin', 'Admin@2026', 'Fleet', 'Admin', UserRole.admin,
        org: hex.id, daysAgo: 220);
    user('ops', 'Ops@2026', 'Field', 'Operator', UserRole.operator,
        org: hex.id, daysAgo: 150);
    user('campus', 'Campus@2026', 'Campus', 'Owner', UserRole.owner,
        org: campus.id, daysAgo: 90);
    user('rider', 'Rider@2026', 'Demo', 'Rider', UserRole.renter, daysAgo: 30);
    const ghostNames = [
      ('Lina', 'Haddad'), ('Omar', 'Khoury'), ('Rami', 'Saleh'),
      ('Maya', 'Nasr'), ('Yara', 'Hamdan'), ('Karim', 'Azar'),
      ('Nour', 'Sabbagh'), ('Hadi', 'Mansour'), ('Tala', 'Rizk'),
      ('Sami', 'Daher'),
    ];
    for (final n in ghostNames) {
      user(n.$1.toLowerCase(), 'Rider@2026', n.$1, n.$2, UserRole.renter,
          virtual: true, daysAgo: 10 + rnd.nextInt(80));
    }

    const nicknames = [
      'Volt', 'Ion', 'Flux', 'Spark', 'Ohm', 'Joule', 'Tesla', 'Amp',
      'Watt', 'Kelvin', 'Neon', 'Argon', 'Pulse', 'Drift', 'Comet', 'Orbit',
      'Quark', 'Lumen', 'Echo', 'Nova', 'Zephyr', 'Halo', 'Prism', 'Rune',
    ];
    for (var i = 0; i < 24; i++) {
      final org = i < 18 ? hex : campus;
      final node = org == campus
          ? [10, 11, 16][rnd.nextInt(3)]
          : rnd.nextInt(g.nodes.length);
      final spot = g.spotNear(node, rnd);
      final s = Scooter(
        id: nextId('scooter'),
        serialNumber: 'HXB-S1-${(i + 1).toString().padLeft(4, '0')}',
        mac: _mac(rnd),
        organizationId: org.id,
        nickname: nicknames[i],
        model: i % 5 == 4 ? 'Hexabitz S1 Pro' : 'Hexabitz S1',
        firmware: i % 7 == 3 ? '2.3.0' : '2.4.1',
        status: switch (i) {
          5 || 17 => ScooterStatus.maintenance,
          8 || 20 => ScooterStatus.charging,
          _ => ScooterStatus.available,
        },
        homeLat: spot.lat,
        homeLng: spot.lng,
        createdAt: now.subtract(Duration(days: 30 + rnd.nextInt(180))),
      );
      scooters[s.id] = s;
    }

    List<double> p(double lat, double lng) => [lat, lng];
    void zone(String name, String type, List<List<double>> pts,
        {double cap = 0}) {
      final z = Zone(
          id: nextId('zone'), name: name, type: type, speedCap: cap, points: pts);
      zones[z.id] = z;
    }

    zone('Central Damascus service area', ZoneType.serviceArea, [
      p(33.5285, 36.2655), p(33.5290, 36.2985), p(33.5215, 36.3230),
      p(33.5060, 36.3235), p(33.4905, 36.3045), p(33.4920, 36.2420),
      p(33.5040, 36.2390), p(33.5190, 36.2560),
    ]);
    zone('Old City', ZoneType.slow, [
      p(33.5150, 36.3020), p(33.5160, 36.3185), p(33.5105, 36.3200),
      p(33.5085, 36.3040),
    ], cap: 10);
    zone('Tishreen Park', ZoneType.slow, [
      p(33.5222, 36.2705), p(33.5218, 36.2765), p(33.5172, 36.2768),
      p(33.5175, 36.2712),
    ], cap: 12);
    zone('Al Hamidiyah Souq', ZoneType.noRide, [
      p(33.5117, 36.3030), p(33.5117, 36.3058), p(33.5106, 36.3058),
      p(33.5106, 36.3030),
    ]);
    final sq = g.nodes[0];
    zone('Umayyad Square roundabout', ZoneType.noParking, [
      for (var a = 0; a < 360; a += 45)
        Geo.offset(sq, 120, a.toDouble()).toJson(),
    ]);

    for (final r in [
      ('2.3.0', 'Smoother throttle curve, brake light fix.', 132),
      ('2.4.1', 'Eco mode range +6%, faster BLE reconnect.', 98),
      ('2.5.0', 'Find-my-scooter ring, cell balancing, zone speed caps.', 30),
    ]) {
      final f = FirmwareRelease(
          id: nextId('fw'),
          version: r.$1,
          notes: r.$2,
          sizeKb: 480 + rnd.nextInt(200),
          createdAt: now.subtract(Duration(days: r.$3)));
      releases[f.id] = f;
    }

    _seedHistory(rnd, now);
  }

  String _mac(math.Random rnd) => [
        'C4', 'DE', 'E2',
        for (var i = 0; i < 3; i++)
          rnd.nextInt(256).toRadixString(16).padLeft(2, '0').toUpperCase(),
      ].join(':');

  /// Two weeks of finished rides with tracks, so charts have something to
  /// show on the first start.
  void _seedHistory(math.Random rnd, DateTime now) {
    final g = CityGraph.damascus;
    final riders = users.values
        .where((u) => u.role == UserRole.renter)
        .toList(growable: false);
    final fleet = scooters.values.toList(growable: false);
    for (var day = 14; day >= 0; day--) {
      final count = 6 + rnd.nextInt(8) + (day % 7 == 5 ? 5 : 0);
      for (var k = 0; k < count; k++) {
        final hour = [8, 9, 12, 13, 15, 17, 18, 19, 20, 21][rnd.nextInt(10)];
        final start = DateTime.utc(now.year, now.month, now.day)
            .subtract(Duration(days: day))
            .add(Duration(hours: hour - 3, minutes: rnd.nextInt(60)));
        if (start.isAfter(now.subtract(const Duration(minutes: 40)))) continue;
        final rider = riders[rnd.nextInt(riders.length)];
        final sc = fleet[rnd.nextInt(fleet.length)];
        final ride = _syntheticRide(rnd, g, rider, sc, start);
        rides[ride.id] = ride;
      }
    }
    // a few historical alerts
    for (var i = 0; i < 14; i++) {
      final sc = fleet[rnd.nextInt(fleet.length)];
      final kind = rnd.nextInt(4);
      final at = now.subtract(Duration(hours: 2 + rnd.nextInt(300)));
      switch (kind) {
        case 0:
          final code = [14, 15, 18, 39, 21][rnd.nextInt(5)];
          addAlert(
              type: AlertType.fault,
              severity: AlertSeverity.warning,
              message: '${sc.serialNumber} reported fault $code',
              scooterId: sc.id,
              code: code,
              at: at);
        case 1:
          addAlert(
              type: AlertType.lowBattery,
              severity: AlertSeverity.warning,
              message: '${sc.serialNumber} battery under 15%',
              scooterId: sc.id,
              at: at);
        case 2:
          addAlert(
              type: AlertType.geofence,
              severity: AlertSeverity.info,
              message: '${sc.serialNumber} entered the Old City slow zone',
              scooterId: sc.id,
              at: at);
        default:
          addAlert(
              type: AlertType.noParking,
              severity: AlertSeverity.info,
              message: '${sc.serialNumber} was parked in a no-parking zone',
              scooterId: sc.id,
              at: at);
      }
      alerts.values.last.read = rnd.nextDouble() < 0.6;
    }
  }

  Ride _syntheticRide(math.Random rnd, CityGraph g, AppUser rider, Scooter sc,
      DateTime start) {
    final from = rnd.nextInt(g.nodes.length);
    final cursor = RouteCursor(g, from, g.nextNode(from, null, rnd), rnd);
    final targetMin = 5 + rnd.nextInt(22);
    var t = 0;
    var dist = 0.0;
    var maxSpeed = 0.0;
    var speedSum = 0.0;
    var battery = 45 + rnd.nextInt(55);
    final startBattery = battery;
    var batteryF = battery.toDouble();
    final track = <TrackPoint>[];
    var speed = 0.0;
    final top = 14 + rnd.nextDouble() * 9;
    while (t < targetMin * 60) {
      final dt = 5;
      final target = rnd.nextDouble() < 0.08 ? 0.0 : top + rnd.nextDouble() * 3 - 2;
      speed += (target - speed) * 0.5;
      speed = speed.clamp(0, 25);
      final m = speed / 3.6 * dt;
      cursor.advance(m);
      dist += m;
      maxSpeed = math.max(maxSpeed, speed);
      speedSum += speed;
      batteryF -= m / 1000 * 0.32;
      battery = batteryF.round();
      final pos = cursor.position;
      track.add(TrackPoint(t, double.parse(pos.lat.toStringAsFixed(6)),
          double.parse(pos.lng.toStringAsFixed(6)), double.parse(speed.toStringAsFixed(1)), battery));
      t += dt;
    }
    final minutes = t / 60;
    return Ride(
      id: nextId('ride'),
      userId: rider.id,
      scooterId: sc.id,
      startedAt: start,
      endedAt: start.add(Duration(seconds: t)),
      distanceM: dist,
      durationS: t,
      energyWh: dist / 1000 * 11,
      maxSpeed: maxSpeed,
      avgSpeed: speedSum / math.max(1, track.length),
      startBattery: startBattery,
      endBattery: battery,
      cost: double.parse(
          (settings.unlockFee + settings.perMinute * minutes).toStringAsFixed(2)),
      currency: settings.currency,
      readings: track.length,
      endedBy: 'rider',
      track: track,
    );
  }

  // ------------------------------------------------------------ snapshot

  Map<String, dynamic> toJson() => {
        'version': 1,
        'seq': _seq,
        'settings': settings.toJson(),
        'users': users.values.map((e) => e.toJson()).toList(),
        'organizations': organizations.values.map((e) => e.toJson()).toList(),
        'scooters': scooters.values.map((e) => e.toJson()).toList(),
        'rides': rides.values.map((e) => e.toJson()).toList(),
        'zones': zones.values.map((e) => e.toJson()).toList(),
        'alerts': alerts.values.map((e) => e.toJson()).toList(),
        'releases': releases.values.map((e) => e.toJson()).toList(),
        'rollouts': rollouts.values.map((e) => e.toJson()).toList(),
        'tokens': tokens,
      };

  void loadJson(Map<String, dynamic> j) {
    _seq
      ..clear()
      ..addAll((j['seq'] as Map).map((k, v) => MapEntry('$k', (v as num).toInt())));
    settings = FleetSettings.fromJson(j['settings'] as Map<String, dynamic>);
    void fill<T>(Map<int, T> into, String key, T Function(Map<String, dynamic>) f,
        int Function(T) id) {
      into.clear();
      for (final e in (j[key] as List? ?? const [])) {
        final v = f(e as Map<String, dynamic>);
        into[id(v)] = v;
      }
    }

    fill(users, 'users', AppUser.fromJson, (e) => e.id);
    fill(organizations, 'organizations', Organization.fromJson, (e) => e.id);
    fill(scooters, 'scooters', Scooter.fromJson, (e) => e.id);
    fill(rides, 'rides', Ride.fromJson, (e) => e.id);
    fill(zones, 'zones', Zone.fromJson, (e) => e.id);
    fill(alerts, 'alerts', FleetAlert.fromJson, (e) => e.id);
    fill(releases, 'releases', FirmwareRelease.fromJson, (e) => e.id);
    fill(rollouts, 'rollouts', FirmwareRollout.fromJson, (e) => e.id);
    tokens
      ..clear()
      ..addAll(((j['tokens'] as Map?) ?? const {})
          .map((k, v) => MapEntry('$k', (v as num).toInt())));
  }
}
