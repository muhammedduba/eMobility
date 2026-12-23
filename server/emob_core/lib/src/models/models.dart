/// Plain data models shared by the server, the client and the dashboard.
library;

double _d(Object? v, [double or = 0]) => (v as num?)?.toDouble() ?? or;
int _i(Object? v, [int or = 0]) => (v as num?)?.toInt() ?? or;
DateTime? _t(Object? v) => v == null ? null : DateTime.tryParse(v as String);

class UserRole {
  static const int undefined = 0;
  static const int admin = 1;
  static const int operator = 2;
  static const int owner = 3;
  static const int renter = 4;

  static String name(int r) => switch (r) {
        admin => 'admin',
        operator => 'operator',
        owner => 'owner',
        renter => 'renter',
        _ => 'non',
      };

  static bool canManage(int r) => r == admin || r == operator || r == owner;
}

class AppUser {
  AppUser({
    required this.id,
    required this.username,
    required this.passwordHash,
    required this.firstName,
    required this.lastName,
    required this.role,
    this.organizationId,
    this.phone = '',
    this.email = '',
    this.active = true,
    this.virtual = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().toUtc();

  final int id;
  String username;
  String passwordHash;
  String firstName;
  String lastName;
  int role;
  int? organizationId;
  String phone;
  String email;
  bool active;

  /// Seeded riders the simulator rides for, so the fleet looks alive.
  bool virtual;
  final DateTime createdAt;

  String get fullName => '$firstName $lastName'.trim();

  /// The shape the original app's ClientModel reads.
  Map<String, dynamic> toClientJson(String token) => {
        'userId': id,
        'username': username,
        'firstName': firstName,
        'lastName': lastName,
        'userRole': role,
        'token': token,
        'organizationId': organizationId,
      };

  Map<String, dynamic> toPublicJson() => {
        'id': id,
        'username': username,
        'firstName': firstName,
        'lastName': lastName,
        'role': role,
        'organizationId': organizationId,
        'phone': phone,
        'email': email,
        'active': active,
        'virtual': virtual,
        'createdAt': createdAt.toIso8601String(),
      };

  Map<String, dynamic> toJson() =>
      {...toPublicJson(), 'passwordHash': passwordHash};

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        id: _i(j['id']),
        username: j['username'] as String,
        passwordHash: j['passwordHash'] as String? ?? '',
        firstName: j['firstName'] as String? ?? '',
        lastName: j['lastName'] as String? ?? '',
        role: _i(j['role'], UserRole.renter),
        organizationId: (j['organizationId'] as num?)?.toInt(),
        phone: j['phone'] as String? ?? '',
        email: j['email'] as String? ?? '',
        active: j['active'] as bool? ?? true,
        virtual: j['virtual'] as bool? ?? false,
        createdAt: _t(j['createdAt']),
      );
}

class Organization {
  Organization({
    required this.id,
    required this.name,
    this.city = '',
    this.colorHex = '#D4FF3A',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().toUtc();

  final int id;
  String name;
  String city;
  String colorHex;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'city': city,
        'colorHex': colorHex,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Organization.fromJson(Map<String, dynamic> j) => Organization(
        id: _i(j['id']),
        name: j['name'] as String,
        city: j['city'] as String? ?? '',
        colorHex: j['colorHex'] as String? ?? '#D4FF3A',
        createdAt: _t(j['createdAt']),
      );
}

class ScooterStatus {
  static const String available = 'available';
  static const String inUse = 'inUse';
  static const String maintenance = 'maintenance';
  static const String charging = 'charging';
  static const String offline = 'offline';
  static const String retired = 'retired';
  static const List<String> all = [
    available,
    inUse,
    maintenance,
    charging,
    offline,
    retired
  ];
}

class Scooter {
  Scooter({
    required this.id,
    required this.serialNumber,
    required this.mac,
    required this.organizationId,
    this.nickname = '',
    this.model = 'Hexabitz S1',
    this.firmware = '2.4.1',
    this.status = ScooterStatus.available,
    required this.homeLat,
    required this.homeLng,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().toUtc();

  final int id;
  String serialNumber;
  String mac;
  int organizationId;
  String nickname;
  String model;
  String firmware;
  String status;
  double homeLat;
  double homeLng;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'serialNumber': serialNumber,
        'mac': mac,
        'organizationId': organizationId,
        'nickname': nickname,
        'model': model,
        'firmware': firmware,
        'status': status,
        'homeLat': homeLat,
        'homeLng': homeLng,
        'createdAt': createdAt.toIso8601String(),
      };

  factory Scooter.fromJson(Map<String, dynamic> j) => Scooter(
        id: _i(j['id']),
        serialNumber: j['serialNumber'] as String,
        mac: j['mac'] as String? ?? '',
        organizationId: _i(j['organizationId'], 1),
        nickname: j['nickname'] as String? ?? '',
        model: j['model'] as String? ?? 'Hexabitz S1',
        firmware: j['firmware'] as String? ?? '2.4.1',
        status: j['status'] as String? ?? ScooterStatus.available,
        homeLat: _d(j['homeLat']),
        homeLng: _d(j['homeLng']),
        createdAt: _t(j['createdAt']),
      );
}

class TrackPoint {
  TrackPoint(this.t, this.lat, this.lng, this.speed, this.battery);
  final int t; // seconds since ride start
  final double lat;
  final double lng;
  final double speed;
  final int battery;

  List<num> toJson() => [t, lat, lng, speed, battery];
  factory TrackPoint.fromJson(List j) => TrackPoint(
      _i(j[0]), _d(j[1]), _d(j[2]), _d(j[3]), j.length > 4 ? _i(j[4]) : 0);
}

class Ride {
  Ride({
    required this.id,
    required this.userId,
    required this.scooterId,
    required this.startedAt,
    this.endedAt,
    this.distanceM = 0,
    this.durationS = 0,
    this.energyWh = 0,
    this.maxSpeed = 0,
    this.avgSpeed = 0,
    this.startBattery = 0,
    this.endBattery = 0,
    this.cost = 0,
    this.currency = 'USD',
    this.readings = 0,
    this.endedBy = '',
    this.faults = const [],
    List<TrackPoint>? track,
  }) : track = track ?? [];

  final int id;
  final int userId;
  final int scooterId;
  final DateTime startedAt;
  DateTime? endedAt;
  double distanceM;
  int durationS;
  double energyWh;
  double maxSpeed;
  double avgSpeed;
  int startBattery;
  int endBattery;
  double cost;
  String currency;
  int readings;
  String endedBy;
  List<int> faults;
  final List<TrackPoint> track;

  bool get active => endedAt == null;

  /// grams of CO2 a car would have emitted for the same distance.
  double get co2SavedG => distanceM / 1000 * 120;

  Map<String, dynamic> toJson({bool withTrack = true}) => {
        'id': id,
        'userId': userId,
        'scooterId': scooterId,
        'startedAt': startedAt.toIso8601String(),
        'endedAt': endedAt?.toIso8601String(),
        'distanceM': distanceM,
        'durationS': durationS,
        'energyWh': energyWh,
        'maxSpeed': maxSpeed,
        'avgSpeed': avgSpeed,
        'startBattery': startBattery,
        'endBattery': endBattery,
        'cost': cost,
        'currency': currency,
        'readings': readings,
        'endedBy': endedBy,
        'faults': faults,
        'co2SavedG': co2SavedG,
        'active': active,
        if (withTrack) 'track': track.map((e) => e.toJson()).toList(),
      };

  factory Ride.fromJson(Map<String, dynamic> j) => Ride(
        id: _i(j['id']),
        userId: _i(j['userId']),
        scooterId: _i(j['scooterId']),
        startedAt: _t(j['startedAt'])!,
        endedAt: _t(j['endedAt']),
        distanceM: _d(j['distanceM']),
        durationS: _i(j['durationS']),
        energyWh: _d(j['energyWh']),
        maxSpeed: _d(j['maxSpeed']),
        avgSpeed: _d(j['avgSpeed']),
        startBattery: _i(j['startBattery']),
        endBattery: _i(j['endBattery']),
        cost: _d(j['cost']),
        currency: j['currency'] as String? ?? 'USD',
        readings: _i(j['readings']),
        endedBy: j['endedBy'] as String? ?? '',
        faults: ((j['faults'] as List?) ?? const []).map((e) => _i(e)).toList(),
        track: ((j['track'] as List?) ?? const [])
            .map((e) => TrackPoint.fromJson(e as List))
            .toList(),
      );
}

class ZoneType {
  static const String serviceArea = 'serviceArea';
  static const String slow = 'slow';
  static const String noParking = 'noParking';
  static const String noRide = 'noRide';
  static const List<String> all = [serviceArea, slow, noParking, noRide];
}

class Zone {
  Zone({
    required this.id,
    required this.name,
    required this.type,
    this.speedCap = 0,
    required this.points,
    this.active = true,
  });

  final int id;
  String name;
  String type;

  /// km/h, for slow zones.
  double speedCap;

  /// [lat, lng] pairs, closed implicitly.
  List<List<double>> points;
  bool active;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'speedCap': speedCap,
        'points': points,
        'active': active,
      };

  factory Zone.fromJson(Map<String, dynamic> j) => Zone(
        id: _i(j['id']),
        name: j['name'] as String? ?? '',
        type: j['type'] as String? ?? ZoneType.slow,
        speedCap: _d(j['speedCap']),
        points: ((j['points'] as List?) ?? const [])
            .map((p) => [_d((p as List)[0]), _d(p[1])])
            .toList(),
        active: j['active'] as bool? ?? true,
      );
}

class AlertType {
  static const String fault = 'fault';
  static const String lowBattery = 'lowBattery';
  static const String overheat = 'overheat';
  static const String geofence = 'geofence';
  static const String offline = 'offline';
  static const String noParking = 'noParking';
  static const String firmware = 'firmware';
}

class AlertSeverity {
  static const String info = 'info';
  static const String warning = 'warning';
  static const String critical = 'critical';
}

class FleetAlert {
  FleetAlert({
    required this.id,
    required this.type,
    required this.severity,
    required this.message,
    this.scooterId,
    this.rideId,
    this.code,
    DateTime? createdAt,
    this.read = false,
  }) : createdAt = createdAt ?? DateTime.now().toUtc();

  final int id;
  final String type;
  final String severity;
  final String message;
  final int? scooterId;
  final int? rideId;
  final int? code;
  final DateTime createdAt;
  bool read;

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'severity': severity,
        'message': message,
        'scooterId': scooterId,
        'rideId': rideId,
        'code': code,
        'createdAt': createdAt.toIso8601String(),
        'read': read,
      };

  factory FleetAlert.fromJson(Map<String, dynamic> j) => FleetAlert(
        id: _i(j['id']),
        type: j['type'] as String? ?? AlertType.fault,
        severity: j['severity'] as String? ?? AlertSeverity.info,
        message: j['message'] as String? ?? '',
        scooterId: (j['scooterId'] as num?)?.toInt(),
        rideId: (j['rideId'] as num?)?.toInt(),
        code: (j['code'] as num?)?.toInt(),
        createdAt: _t(j['createdAt']),
        read: j['read'] as bool? ?? false,
      );
}

class FirmwareRelease {
  FirmwareRelease({
    required this.id,
    required this.version,
    this.notes = '',
    this.sizeKb = 512,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now().toUtc();

  final int id;
  String version;
  String notes;
  int sizeKb;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'version': version,
        'notes': notes,
        'sizeKb': sizeKb,
        'createdAt': createdAt.toIso8601String(),
      };

  factory FirmwareRelease.fromJson(Map<String, dynamic> j) => FirmwareRelease(
        id: _i(j['id']),
        version: j['version'] as String,
        notes: j['notes'] as String? ?? '',
        sizeKb: _i(j['sizeKb'], 512),
        createdAt: _t(j['createdAt']),
      );
}

class FirmwareRollout {
  FirmwareRollout({
    required this.id,
    required this.releaseId,
    required this.progress,
    DateTime? startedAt,
  }) : startedAt = startedAt ?? DateTime.now().toUtc();

  final int id;
  final int releaseId;

  /// scooterId -> 0..100, or -1 when that scooter failed.
  final Map<int, double> progress;
  final DateTime startedAt;

  bool get done => progress.values.every((p) => p >= 100 || p < 0);

  Map<String, dynamic> toJson() => {
        'id': id,
        'releaseId': releaseId,
        'progress': progress.map((k, v) => MapEntry('$k', v)),
        'startedAt': startedAt.toIso8601String(),
        'done': done,
      };

  factory FirmwareRollout.fromJson(Map<String, dynamic> j) => FirmwareRollout(
        id: _i(j['id']),
        releaseId: _i(j['releaseId']),
        progress: ((j['progress'] as Map?) ?? const {})
            .map((k, v) => MapEntry(int.parse('$k'), _d(v))),
        startedAt: _t(j['startedAt']),
      );
}

class FleetSettings {
  FleetSettings({
    this.currency = 'USD',
    this.unlockFee = 0.5,
    this.perMinute = 0.12,
    this.lowBatteryThreshold = 15,
    this.overheatThreshold = 60,
    this.defaultSpeedLimit = 20,
    this.telemetryIntervalMs = 1000,
    this.ghostRiders = true,
    this.ghostRiderCount = 6,
  });

  String currency;
  double unlockFee;
  double perMinute;
  int lowBatteryThreshold;
  double overheatThreshold;
  int defaultSpeedLimit;
  int telemetryIntervalMs;

  /// Let the simulator ride some scooters on its own so the fleet moves.
  bool ghostRiders;
  int ghostRiderCount;

  Map<String, dynamic> toJson() => {
        'currency': currency,
        'unlockFee': unlockFee,
        'perMinute': perMinute,
        'lowBatteryThreshold': lowBatteryThreshold,
        'overheatThreshold': overheatThreshold,
        'defaultSpeedLimit': defaultSpeedLimit,
        'telemetryIntervalMs': telemetryIntervalMs,
        'ghostRiders': ghostRiders,
        'ghostRiderCount': ghostRiderCount,
      };

  factory FleetSettings.fromJson(Map<String, dynamic> j) => FleetSettings(
        currency: j['currency'] as String? ?? 'USD',
        unlockFee: _d(j['unlockFee'], 0.5),
        perMinute: _d(j['perMinute'], 0.12),
        lowBatteryThreshold: _i(j['lowBatteryThreshold'], 15),
        overheatThreshold: _d(j['overheatThreshold'], 60),
        defaultSpeedLimit: _i(j['defaultSpeedLimit'], 20),
        telemetryIntervalMs: _i(j['telemetryIntervalMs'], 1000),
        ghostRiders: j['ghostRiders'] as bool? ?? true,
        ghostRiderCount: _i(j['ghostRiderCount'], 6),
      );
}

/// What a QR sticker on a scooter encodes (same keys as the original app,
/// including its spelling of "orginization").
class ScooterQr {
  ScooterQr(
      {required this.url,
      required this.organization,
      required this.mac,
      required this.serialNumber});
  final String url;
  final String organization;
  final String mac;
  final String serialNumber;

  Map<String, dynamic> toJson() => {
        'url': url,
        'orginization': organization,
        'serialNumber': serialNumber,
        'mac': mac,
      };

  factory ScooterQr.fromJson(Map<String, dynamic> j) => ScooterQr(
        url: j['url'] as String? ?? '',
        organization: j['orginization'] as String? ??
            j['organization'] as String? ??
            '',
        mac: j['mac'] as String? ?? '',
        serialNumber: j['serialNumber'] as String? ?? '',
      );
}
