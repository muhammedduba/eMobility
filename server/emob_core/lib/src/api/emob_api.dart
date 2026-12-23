import 'dart:math' as math;

import '../models/models.dart';
import '../protocol/commands.dart';
import '../sim/fleet_simulator.dart';
import '../sim/geo.dart';
import '../store/emob_store.dart';

class ApiRequest {
  ApiRequest({
    required this.method,
    required this.path,
    this.query = const {},
    this.body,
    this.token,
  });

  final String method;

  /// Path after `/api/`, for example `Scooter/ScanQR`.
  final String path;
  final Map<String, String> query;
  final dynamic body;
  final String? token;

  String? q(String key) {
    for (final e in query.entries) {
      if (e.key.toLowerCase() == key.toLowerCase()) return e.value;
    }
    return null;
  }

  int? qi(String key) => int.tryParse(q(key) ?? '');

  Map<String, dynamic> get json =>
      body is Map<String, dynamic> ? body as Map<String, dynamic> : const {};

  dynamic b(String key) {
    for (final e in json.entries) {
      if (e.key.toLowerCase() == key.toLowerCase()) return e.value;
    }
    return null;
  }
}

class ApiResponse {
  ApiResponse(this.status, this.body, {this.setToken});
  final int status;
  final dynamic body;

  /// When set, the transport should hand this token to the caller (cookie).
  final String? setToken;

  static ApiResponse ok(dynamic body, {String? setToken}) =>
      ApiResponse(200, body, setToken: setToken);
  static ApiResponse error(int status, String message) =>
      ApiResponse(status, {'message': message});
}

class _Route {
  _Route(this.method, this.path, this.handler, {this.auth = true, this.manage = false});
  final String method;
  final String path;
  final Future<ApiResponse> Function(ApiRequest req, AppUser? me) handler;
  final bool auth;
  final bool manage;
}

/// The mock REST API, independent of any HTTP library so the shelf server,
/// the app's offline demo mode and the tests all call the same code.
class EmobApi {
  EmobApi(this.store, this.sim, {this.publicBaseUrl = 'http://localhost:8080'}) {
    _register();
  }

  final EmobStore store;
  final FleetSimulator sim;
  final String publicBaseUrl;
  final List<_Route> _routes = [];
  final math.Random _rnd = math.Random();

  /// Artificial latency, so loading states are visible like on a real API.
  Duration latency = Duration.zero;

  Future<ApiResponse> handle(ApiRequest req) async {
    if (latency > Duration.zero) await Future.delayed(latency);
    final path = req.path.replaceAll(RegExp(r'^/+|/+$'), '').toLowerCase();
    final route = _routes.where(
        (r) => r.path.toLowerCase() == path && r.method == req.method.toUpperCase());
    if (route.isEmpty) {
      final anyMethod = _routes.any((r) => r.path.toLowerCase() == path);
      return ApiResponse.error(anyMethod ? 405 : 404,
          anyMethod ? 'Method not allowed' : 'No such endpoint: ${req.path}');
    }
    final r = route.first;
    AppUser? me;
    if (req.token != null) {
      final id = store.tokens[req.token];
      if (id != null) me = store.users[id];
    }
    if (r.auth && me == null) {
      return ApiResponse.error(401, 'Please sign in again');
    }
    if (r.manage && !UserRole.canManage(me!.role)) {
      return ApiResponse.error(403, 'This account cannot manage the fleet');
    }
    try {
      return await r.handler(req, me);
    } on _ApiError catch (e) {
      return ApiResponse.error(e.status, e.message);
    } catch (e) {
      return ApiResponse.error(500, 'Server error: $e');
    }
  }

  void _get(String p, Future<ApiResponse> Function(ApiRequest, AppUser?) h,
          {bool auth = true, bool manage = false}) =>
      _routes.add(_Route('GET', p, h, auth: auth, manage: manage));
  void _post(String p, Future<ApiResponse> Function(ApiRequest, AppUser?) h,
          {bool auth = true, bool manage = false}) =>
      _routes.add(_Route('POST', p, h, auth: auth, manage: manage));
  void _put(String p, Future<ApiResponse> Function(ApiRequest, AppUser?) h,
          {bool manage = true}) =>
      _routes.add(_Route('PUT', p, h, manage: manage));
  void _delete(String p, Future<ApiResponse> Function(ApiRequest, AppUser?) h,
          {bool manage = true}) =>
      _routes.add(_Route('DELETE', p, h, manage: manage));

  /// Every endpoint, for the server's index page.
  List<String> get endpoints =>
      _routes.map((r) => '${r.method.padRight(6)} /api/${r.path}').toList();

  String _newToken() => List.generate(
          32, (_) => '0123456789abcdef'[_rnd.nextInt(16)])
      .join();

  void _register() {
    // ------------------------------------------------------------ account
    _post('Account/Login', (req, _) async {
      final username = req.q('username') ?? req.b('username') as String? ?? '';
      final password = req.q('password') ?? req.b('password') as String? ?? '';
      final u = store.findUser(username);
      if (u == null ||
          u.passwordHash != EmobStore.hashPassword(password) ||
          u.virtual) {
        throw _ApiError(400, 'Wrong username or password');
      }
      if (!u.active) throw _ApiError(403, 'This account is disabled');
      final token = _newToken();
      store.tokens[token] = u.id;
      store.touch();
      return ApiResponse.ok(u.toClientJson(token), setToken: token);
    }, auth: false);

    _post('Account/Logout', (req, me) async {
      store.tokens.remove(req.token);
      return ApiResponse.ok({'ok': true});
    });

    _get('Account/Me', (req, me) async => ApiResponse.ok(me!.toPublicJson()));

    _post('Account/Register', (req, _) async {
      final username = (req.b('username') as String? ?? '').trim();
      final password = req.b('password') as String? ?? '';
      if (username.length < 3) throw _ApiError(400, 'Username is too short');
      if (password.length < 6) {
        throw _ApiError(400, 'Password must be at least 6 characters');
      }
      if (store.findUser(username) != null) {
        throw _ApiError(409, 'This username is taken');
      }
      final u = AppUser(
        id: store.nextId('user'),
        username: username,
        passwordHash: EmobStore.hashPassword(password),
        firstName: req.b('firstName') as String? ?? username,
        lastName: req.b('lastName') as String? ?? '',
        role: UserRole.renter,
        phone: req.b('phone') as String? ?? '',
        email: req.b('email') as String? ?? '',
      );
      store.users[u.id] = u;
      final token = _newToken();
      store.tokens[token] = u.id;
      store.touch();
      return ApiResponse.ok(u.toClientJson(token), setToken: token);
    }, auth: false);

    _get('Account/GetUsers', (req, me) async {
      final role = req.qi('role');
      final list = store.users.values
          .where((u) => role == null || u.role == role)
          .map((u) => {
                ...u.toPublicJson(),
                'rides': store.rides.values.where((r) => r.userId == u.id).length,
                'distanceM': store.rides.values
                    .where((r) => r.userId == u.id)
                    .fold<double>(0, (a, r) => a + r.distanceM),
                'activeRideId': store.activeRideForUser(u.id)?.id,
              })
          .toList();
      return ApiResponse.ok(list);
    }, manage: true);

    _post('Account/PostUser', (req, me) async {
      final username = (req.b('username') as String? ?? '').trim();
      if (username.isEmpty) throw _ApiError(400, 'Username is required');
      if (store.findUser(username) != null) {
        throw _ApiError(409, 'This username is taken');
      }
      final role = (req.b('role') as num?)?.toInt() ?? UserRole.renter;
      if (role == UserRole.admin && me!.role != UserRole.admin) {
        throw _ApiError(403, 'Only an admin can add admins');
      }
      final u = AppUser(
        id: store.nextId('user'),
        username: username,
        passwordHash:
            EmobStore.hashPassword(req.b('password') as String? ?? 'Rider@2026'),
        firstName: req.b('firstName') as String? ?? '',
        lastName: req.b('lastName') as String? ?? '',
        role: role,
        organizationId: (req.b('organizationId') as num?)?.toInt(),
        phone: req.b('phone') as String? ?? '',
        email: req.b('email') as String? ?? '',
      );
      store.users[u.id] = u;
      store.touch();
      return ApiResponse.ok(u.toPublicJson());
    }, manage: true);

    _put('Account/PutUser', (req, me) async {
      final id = (req.b('id') as num?)?.toInt() ?? req.qi('id');
      final u = store.users[id];
      if (u == null) throw _ApiError(404, 'User not found');
      if (req.b('username') != null) u.username = req.b('username') as String;
      if (req.b('firstName') != null) u.firstName = req.b('firstName') as String;
      if (req.b('lastName') != null) u.lastName = req.b('lastName') as String;
      if (req.b('phone') != null) u.phone = req.b('phone') as String;
      if (req.b('email') != null) u.email = req.b('email') as String;
      if (req.b('role') != null) u.role = (req.b('role') as num).toInt();
      if (req.b('active') != null) {
        u.active = req.b('active') as bool;
        if (!u.active) store.tokens.removeWhere((_, v) => v == u.id);
      }
      if (req.json.containsKey('organizationId')) {
        u.organizationId = (req.b('organizationId') as num?)?.toInt();
      }
      final pw = req.b('password') as String?;
      if (pw != null && pw.isNotEmpty) {
        u.passwordHash = EmobStore.hashPassword(pw);
      }
      store.touch();
      return ApiResponse.ok(u.toPublicJson());
    });

    _delete('Account/DeleteUser', (req, me) async {
      final id = req.qi('id');
      if (id == me!.id) throw _ApiError(400, 'You cannot delete yourself');
      if (store.activeRideForUser(id ?? -1) != null) {
        throw _ApiError(409, 'This rider is on a ride right now');
      }
      if (store.users.remove(id) == null) throw _ApiError(404, 'User not found');
      store.tokens.removeWhere((_, v) => v == id);
      store.touch();
      return ApiResponse.ok({'deleted': id});
    });

    // ------------------------------------------------- scooter (rider app)
    _post('Scooter/ScanQR', (req, _) async {
      final orgName = req.q('OrgnizationName') ?? req.q('organizationName') ?? '';
      final serial = req.q('SerialNumber') ?? '';
      final s = store.findScooterBySerial(serial);
      if (s == null) throw _ApiError(404, 'This QR code is not a known scooter');
      final org = store.organizations[s.organizationId];
      if (orgName.isNotEmpty &&
          org != null &&
          org.name.toLowerCase() != orgName.toLowerCase()) {
        throw _ApiError(400, 'This scooter belongs to another operator');
      }
      switch (s.status) {
        case ScooterStatus.maintenance:
          throw _ApiError(409, 'This scooter is in maintenance');
        case ScooterStatus.retired:
          throw _ApiError(409, 'This scooter is retired');
        case ScooterStatus.charging:
          throw _ApiError(409, 'This scooter is charging');
      }
      return ApiResponse.ok(s.id);
    }, auth: false);

    _get('Scooter/GetScooter', (req, me) async {
      final s = store.scooters[req.qi('scooterId') ?? req.qi('id')];
      if (s == null) throw _ApiError(404, 'Scooter not found');
      return ApiResponse.ok(_scooterJson(s));
    }, auth: false);

    _get('Scooter/Nearby', (req, _) async {
      final lat = double.tryParse(req.q('lat') ?? '');
      final lng = double.tryParse(req.q('lng') ?? '');
      final list = store.scooters.values
          .where((s) =>
              s.status == ScooterStatus.available ||
              s.status == ScooterStatus.inUse)
          .map((s) {
        final d = sim.devices[s.id];
        final j = {
          ..._scooterJson(s),
          'qr': _qr(s).toJson(),
        };
        if (lat != null && lng != null && d != null) {
          j['distanceM'] = Geo.distanceM(LatLngD(lat, lng), d.position);
        }
        return j;
      }).toList();
      if (lat != null) {
        list.sort((a, b) =>
            (a['distanceM'] as double).compareTo(b['distanceM'] as double));
      }
      return ApiResponse.ok(list);
    }, auth: false);

    _post('Scooter/StartScooterSession', (req, me) async {
      final id = req.qi('scooterId') ?? (req.b('scooterId') as num?)?.toInt();
      final s = store.scooters[id];
      if (s == null) throw _ApiError(404, 'Scooter not found');
      final mine = store.activeRideForUser(me!.id);
      if (mine != null) {
        if (mine.scooterId == s.id) return ApiResponse.ok(mine.id);
        throw _ApiError(409, 'You already have a ride on another scooter');
      }
      final busy = store.activeRideForScooter(s.id);
      if (busy != null) throw _ApiError(409, 'Someone else is riding this scooter');
      if (s.status != ScooterStatus.available) {
        throw _ApiError(409, 'This scooter is not available right now');
      }
      final r = sim.startRide(me, s.id);
      if (r == null) throw _ApiError(500, 'Could not start the ride');
      return ApiResponse.ok(r.id);
    });

    _post('Scooter/PostReading', (req, me) async {
      final sessionId = (req.b('sessionId') as num?)?.toInt();
      final ride = sessionId == null
          ? store.activeRideForUser(me!.id)
          : store.rides[sessionId];
      if (ride == null || !ride.active) {
        throw _ApiError(404, 'No active session');
      }
      ride.readings++;
      store.lastReadings[ride.scooterId] = {
        ...req.json,
        'receivedAt': sim.now.toIso8601String(),
      };
      final d = sim.devices[ride.scooterId];
      final z = d == null ? null : sim.zoneAt(d.position);
      return ApiResponse.ok({
        'accepted': true,
        'readings': ride.readings,
        'zone': z?.toJson(),
        'zoneCap': d?.zoneCap,
      });
    });

    _post('Scooter/EndUserSession', (req, me) async {
      final r = store.activeRideForUser(me!.id);
      if (r == null) throw _ApiError(404, 'No active session');
      sim.finishRide(r);
      return ApiResponse.ok(_rideJson(r));
    });

    _get('Scooter/GetActiveSession', (req, me) async {
      final r = store.activeRideForUser(me!.id);
      return ApiResponse.ok(r == null ? null : _rideJson(r));
    });

    _get('Scooter/GetZones', (req, _) async => ApiResponse.ok(
        store.zones.values.where((z) => z.active).map((z) => z.toJson()).toList()),
        auth: false);

    _get('Scooter/GetPricing', (req, _) async => ApiResponse.ok({
          'currency': store.settings.currency,
          'unlockFee': store.settings.unlockFee,
          'perMinute': store.settings.perMinute,
        }), auth: false);

    _get('Scooter/GetQr', (req, me) async {
      final s = store.scooters[req.qi('scooterId') ?? req.qi('id')] ??
          store.findScooterBySerial(req.q('serial') ?? '');
      if (s == null) throw _ApiError(404, 'Scooter not found');
      return ApiResponse.ok(_qr(s).toJson());
    }, auth: false);

    // ---------------------------------------------------------- rides
    _get('Rides/GetMyRides', (req, me) async {
      final list = store.rides.values.where((r) => r.userId == me!.id).toList()
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
      return ApiResponse.ok(list.map((r) => _rideJson(r, track: false)).toList());
    });

    _get('Rides/GetMyStats', (req, me) async {
      final list = store.rides.values.where((r) => r.userId == me!.id && !r.active);
      final dist = list.fold<double>(0, (a, r) => a + r.distanceM);
      return ApiResponse.ok({
        'rides': list.length,
        'distanceM': dist,
        'durationS': list.fold<int>(0, (a, r) => a + r.durationS),
        'co2SavedG': dist / 1000 * 120,
        'energyWh': list.fold<double>(0, (a, r) => a + r.energyWh),
        'spent': list.fold<double>(0, (a, r) => a + r.cost),
        'currency': store.settings.currency,
      });
    });

    _get('Rides/GetRide', (req, me) async {
      final r = store.rides[req.qi('id')];
      if (r == null) throw _ApiError(404, 'Ride not found');
      if (r.userId != me!.id && !UserRole.canManage(me.role)) {
        throw _ApiError(403, 'This is not your ride');
      }
      return ApiResponse.ok(_rideJson(r));
    });

    _get('Rides/GetRides', (req, me) async {
      final status = req.q('status');
      final scooterId = req.qi('scooterId');
      final userId = req.qi('userId');
      final from = DateTime.tryParse(req.q('from') ?? '');
      final to = DateTime.tryParse(req.q('to') ?? '');
      final list = store.rides.values.where((r) {
        if (status == 'active' && !r.active) return false;
        if (status == 'ended' && r.active) return false;
        if (scooterId != null && r.scooterId != scooterId) return false;
        if (userId != null && r.userId != userId) return false;
        if (from != null && r.startedAt.isBefore(from)) return false;
        if (to != null && r.startedAt.isAfter(to)) return false;
        return true;
      }).toList()
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
      final limit = req.qi('limit') ?? 500;
      return ApiResponse.ok(
          list.take(limit).map((r) => _rideJson(r, track: false)).toList());
    }, manage: true);

    _post('Rides/EndRide', (req, me) async {
      final r = store.rides[req.qi('id') ?? (req.b('id') as num?)?.toInt()];
      if (r == null || !r.active) throw _ApiError(404, 'No active ride with this id');
      final d = sim.devices[r.scooterId];
      d?.handleCommand(ScooterCommand.lock, source: 'dashboard');
      sim.finishRide(r, endedBy: 'operator');
      return ApiResponse.ok(_rideJson(r));
    }, manage: true);

    // ---------------------------------------------------------- fleet
    _get('Fleet/GetScooters', (req, me) async {
      final org = req.qi('organizationId');
      return ApiResponse.ok(store.scooters.values
          .where((s) => org == null || s.organizationId == org)
          .map(_scooterJson)
          .toList());
    }, manage: true);

    _get('Fleet/GetScooter', (req, me) async {
      final s = store.scooters[req.qi('id')];
      if (s == null) throw _ApiError(404, 'Scooter not found');
      final d = sim.device(s.id);
      final rides = store.rides.values.where((r) => r.scooterId == s.id).toList()
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
      return ApiResponse.ok({
        ..._scooterJson(s),
        'frame': d?.frame.toJson(),
        'qr': _qr(s).toJson(),
        'recentRides': rides.take(12).map((r) => _rideJson(r, track: false)).toList(),
        'lastReading': store.lastReadings[s.id],
        'totalRides': rides.length,
        'totalDistanceM': rides.fold<double>(0, (a, r) => a + r.distanceM),
      });
    }, manage: true);

    _get('Fleet/GetTelemetry', (req, me) async {
      final d = sim.device(req.qi('id') ?? -1);
      if (d == null) throw _ApiError(404, 'Scooter not found');
      return ApiResponse.ok({
        'snapshot': d.snapshot(),
        'frame': d.frame.toJson(),
        'hex': d.frameBytes().map((b) => b.toRadixString(16).padLeft(2, '0')).join(' '),
      });
    }, manage: true);

    _post('Fleet/PostScooter', (req, me) async {
      final serial = (req.b('serialNumber') as String? ?? '').trim().toUpperCase();
      if (serial.isEmpty) throw _ApiError(400, 'Serial number is required');
      if (store.findScooterBySerial(serial) != null) {
        throw _ApiError(409, 'This serial number already exists');
      }
      final orgId = (req.b('organizationId') as num?)?.toInt() ??
          me!.organizationId ??
          store.organizations.keys.first;
      if (!store.organizations.containsKey(orgId)) {
        throw _ApiError(400, 'Unknown organization');
      }
      final lat = (req.b('homeLat') as num?)?.toDouble() ?? 33.5128;
      final lng = (req.b('homeLng') as num?)?.toDouble() ?? 36.2885;
      final s = Scooter(
        id: store.nextId('scooter'),
        serialNumber: serial,
        mac: (req.b('mac') as String?)?.toUpperCase() ?? _mac(),
        organizationId: orgId,
        nickname: req.b('nickname') as String? ?? '',
        model: req.b('model') as String? ?? 'Hexabitz S1',
        firmware: store.releases.values.isEmpty
            ? '2.4.1'
            : store.releases.values.last.version,
        homeLat: lat,
        homeLng: lng,
      );
      store.scooters[s.id] = s;
      sim.device(s.id);
      store.touch();
      return ApiResponse.ok(_scooterJson(s));
    }, manage: true);

    _put('Fleet/PutScooter', (req, me) async {
      final id = (req.b('id') as num?)?.toInt() ?? req.qi('id');
      final s = store.scooters[id];
      if (s == null) throw _ApiError(404, 'Scooter not found');
      if (req.b('nickname') != null) s.nickname = req.b('nickname') as String;
      if (req.b('model') != null) s.model = req.b('model') as String;
      if (req.b('organizationId') != null) {
        s.organizationId = (req.b('organizationId') as num).toInt();
      }
      final status = req.b('status') as String?;
      if (status != null) _setStatus(s, status);
      store.touch();
      return ApiResponse.ok(_scooterJson(s));
    });

    _post('Fleet/SetStatus', (req, me) async {
      final s = store.scooters[(req.b('scooterId') as num?)?.toInt() ?? req.qi('scooterId')];
      if (s == null) throw _ApiError(404, 'Scooter not found');
      _setStatus(s, req.b('status') as String? ?? req.q('status') ?? '');
      store.touch();
      return ApiResponse.ok(_scooterJson(s));
    }, manage: true);

    _delete('Fleet/DeleteScooter', (req, me) async {
      final id = req.qi('id');
      if (store.activeRideForScooter(id ?? -1) != null) {
        throw _ApiError(409, 'This scooter is on a ride right now');
      }
      if (store.scooters.remove(id) == null) {
        throw _ApiError(404, 'Scooter not found');
      }
      sim.removeDevice(id!);
      store.touch();
      return ApiResponse.ok({'deleted': id});
    });

    _post('Fleet/Command', (req, me) async {
      final id = (req.b('scooterId') as num?)?.toInt() ?? req.qi('scooterId');
      final d = sim.device(id ?? -1);
      if (d == null) throw _ApiError(404, 'Scooter not found');
      final name = req.b('command') as String? ?? req.q('command') ?? '';
      final value = (req.b('value') as num?)?.toInt();
      final byte = (req.b('byte') as num?)?.toInt() ??
          ScooterCommand.fromName(name, value: value);
      if (byte == null) throw _ApiError(400, 'Unknown command "$name"');
      if (!d.online && byte != ScooterCommand.activate) {
        throw _ApiError(409, 'The scooter is offline');
      }
      d.handleCommand(byte, source: 'dashboard');
      return ApiResponse.ok({
        'sent': byte,
        'name': ScooterCommand.describe(byte),
        'snapshot': d.snapshot(),
      });
    }, manage: true);

    _post('Fleet/InjectFault', (req, me) async {
      final d = sim.device((req.b('scooterId') as num?)?.toInt() ?? -1);
      if (d == null) throw _ApiError(404, 'Scooter not found');
      final code = (req.b('code') as num?)?.toInt() ?? 0;
      if (code == 0) {
        d.clearFault();
      } else {
        if (!ScooterErrors.en.containsKey(code)) {
          throw _ApiError(400, 'Unknown fault code $code');
        }
        d.injectFault(code);
      }
      return ApiResponse.ok(d.snapshot());
    }, manage: true);

    _post('Fleet/SetBattery', (req, me) async {
      final d = sim.device((req.b('scooterId') as num?)?.toInt() ?? -1);
      if (d == null) throw _ApiError(404, 'Scooter not found');
      d.setBatteryPercent(((req.b('percent') as num?) ?? 50).toDouble());
      return ApiResponse.ok(d.snapshot());
    }, manage: true);

    _get('Fleet/GetLive', (req, me) async => ApiResponse.ok(sim.snapshot()),
        manage: true);

    _get('Fleet/GetErrorCodes', (req, me) async => ApiResponse.ok([
          for (final e in ScooterErrors.en.entries)
            {
              'code': e.key,
              'message': e.value,
              'area': ScooterErrors.area(e.key),
              'critical': ScooterErrors.isCritical(e.key),
            }
        ]), auth: false);

    // ------------------------------------------------------- dashboard
    _get('Dashboard/GetOverview', (req, me) async => ApiResponse.ok(_overview()),
        manage: true);

    // ---------------------------------------------------- organizations
    _get('Organizations/GetOrganizations', (req, me) async => ApiResponse.ok(
        store.organizations.values
            .map((o) => {
                  ...o.toJson(),
                  'scooters': store.scooters.values
                      .where((s) => s.organizationId == o.id)
                      .length,
                  'staff': store.users.values
                      .where((u) => u.organizationId == o.id)
                      .length,
                })
            .toList()), manage: true);

    _post('Organizations/PostOrganization', (req, me) async {
      final name = (req.b('name') as String? ?? '').trim();
      if (name.isEmpty) throw _ApiError(400, 'Name is required');
      if (store.findOrganization(name) != null) {
        throw _ApiError(409, 'This organization already exists');
      }
      final o = Organization(
          id: store.nextId('org'),
          name: name,
          city: req.b('city') as String? ?? '',
          colorHex: req.b('colorHex') as String? ?? '#D4FF3A');
      store.organizations[o.id] = o;
      store.touch();
      return ApiResponse.ok(o.toJson());
    }, manage: true);

    _put('Organizations/PutOrganization', (req, me) async {
      final o = store.organizations[(req.b('id') as num?)?.toInt()];
      if (o == null) throw _ApiError(404, 'Organization not found');
      if (req.b('name') != null) o.name = req.b('name') as String;
      if (req.b('city') != null) o.city = req.b('city') as String;
      if (req.b('colorHex') != null) o.colorHex = req.b('colorHex') as String;
      store.touch();
      return ApiResponse.ok(o.toJson());
    });

    _delete('Organizations/DeleteOrganization', (req, me) async {
      final id = req.qi('id');
      if (store.scooters.values.any((s) => s.organizationId == id)) {
        throw _ApiError(409, 'Move or delete its scooters first');
      }
      if (store.organizations.remove(id) == null) {
        throw _ApiError(404, 'Organization not found');
      }
      store.touch();
      return ApiResponse.ok({'deleted': id});
    });

    // ------------------------------------------------------------ zones
    _get('Zones/GetZones', (req, me) async =>
        ApiResponse.ok(store.zones.values.map((z) => z.toJson()).toList()),
        manage: true);

    _post('Zones/PostZone', (req, me) async {
      final z = Zone.fromJson({...req.json, 'id': store.nextId('zone')});
      if (z.points.length < 3) throw _ApiError(400, 'A zone needs at least 3 points');
      if (!ZoneType.all.contains(z.type)) throw _ApiError(400, 'Unknown zone type');
      store.zones[z.id] = z;
      store.touch();
      return ApiResponse.ok(z.toJson());
    }, manage: true);

    _put('Zones/PutZone', (req, me) async {
      final id = (req.b('id') as num?)?.toInt();
      if (!store.zones.containsKey(id)) throw _ApiError(404, 'Zone not found');
      final z = Zone.fromJson(req.json);
      if (z.points.length < 3) throw _ApiError(400, 'A zone needs at least 3 points');
      store.zones[id!] = z;
      store.touch();
      return ApiResponse.ok(z.toJson());
    });

    _delete('Zones/DeleteZone', (req, me) async {
      if (store.zones.remove(req.qi('id')) == null) {
        throw _ApiError(404, 'Zone not found');
      }
      store.touch();
      return ApiResponse.ok({'deleted': req.qi('id')});
    });

    // ----------------------------------------------------------- alerts
    _get('Alert/GetAllAlerts', (req, me) async {
      final unread = req.q('unread') == 'true';
      final list = store.alerts.values.where((a) => !unread || !a.read).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return ApiResponse.ok(list.take(req.qi('limit') ?? 300).map((a) => {
            ...a.toJson(),
            'serialNumber': store.scooters[a.scooterId]?.serialNumber,
          }).toList());
    }, manage: true);

    _post('Alert/MarkAsRead', (req, me) async {
      final a = store.alerts[req.qi('id') ?? (req.b('id') as num?)?.toInt()];
      if (a == null) throw _ApiError(404, 'Alert not found');
      a.read = true;
      store.touch();
      return ApiResponse.ok(a.toJson());
    }, manage: true);

    _post('Alert/MarkAllAsRead', (req, me) async {
      for (final a in store.alerts.values) {
        a.read = true;
      }
      store.touch();
      return ApiResponse.ok({'ok': true});
    }, manage: true);

    _delete('Alert/DeleteAlert', (req, me) async {
      if (store.alerts.remove(req.qi('id')) == null) {
        throw _ApiError(404, 'Alert not found');
      }
      store.touch();
      return ApiResponse.ok({'deleted': req.qi('id')});
    });

    // --------------------------------------------------------- firmware
    _get('Firmware/GetReleases', (req, me) async => ApiResponse.ok(
        store.releases.values.map((f) => {
              ...f.toJson(),
              'installed': store.scooters.values
                  .where((s) => s.firmware == f.version)
                  .length,
            }).toList()), manage: true);

    _post('Firmware/PostRelease', (req, me) async {
      final v = (req.b('version') as String? ?? '').trim();
      if (!RegExp(r'^\d+\.\d+\.\d+$').hasMatch(v)) {
        throw _ApiError(400, 'Version must look like 2.6.0');
      }
      if (store.releases.values.any((r) => r.version == v)) {
        throw _ApiError(409, 'This version already exists');
      }
      final f = FirmwareRelease(
          id: store.nextId('fw'),
          version: v,
          notes: req.b('notes') as String? ?? '',
          sizeKb: (req.b('sizeKb') as num?)?.toInt() ?? 540);
      store.releases[f.id] = f;
      store.touch();
      return ApiResponse.ok(f.toJson());
    }, manage: true);

    _post('Firmware/Rollout', (req, me) async {
      final rel = store.releases[(req.b('releaseId') as num?)?.toInt()];
      if (rel == null) throw _ApiError(404, 'Release not found');
      final ids = ((req.b('scooterIds') as List?) ?? const [])
          .map((e) => (e as num).toInt())
          .where(store.scooters.containsKey)
          .toList();
      final targets = ids.isEmpty
          ? store.scooters.values
              .where((s) =>
                  s.firmware != rel.version && s.status != ScooterStatus.retired)
              .map((s) => s.id)
              .toList()
          : ids;
      if (targets.isEmpty) throw _ApiError(409, 'Every scooter already has ${rel.version}');
      final ro = sim.startRollout(rel, targets);
      return ApiResponse.ok(ro.toJson());
    }, manage: true);

    _get('Firmware/GetRollouts', (req, me) async {
      final list = store.rollouts.values.toList()
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));
      return ApiResponse.ok(list.map((r) => {
            ...r.toJson(),
            'version': store.releases[r.releaseId]?.version,
          }).toList());
    }, manage: true);

    // --------------------------------------------------------- settings
    _get('Setting/GetSettings', (req, me) async =>
        ApiResponse.ok(store.settings.toJson()), manage: true);

    _post('Setting/SetSettings', (req, me) async {
      store.settings = FleetSettings.fromJson({
        ...store.settings.toJson(),
        ...req.json,
      });
      for (final d in sim.devices.values) {
        d.linkIntervalS = math.max(0.2, store.settings.telemetryIntervalMs / 2000);
      }
      store.touch();
      return ApiResponse.ok(store.settings.toJson());
    }, manage: true);
  }

  // -------------------------------------------------------------- helpers

  void _setStatus(Scooter s, String status) {
    if (!ScooterStatus.all.contains(status)) {
      throw _ApiError(400, 'Unknown status "$status"');
    }
    final d = sim.device(s.id);
    if (status == ScooterStatus.inUse) {
      throw _ApiError(400, 'A scooter becomes in use when a ride starts');
    }
    if (store.activeRideForScooter(s.id) != null) {
      throw _ApiError(409, 'End the ride on this scooter first');
    }
    s.status = status;
    if (d != null) {
      d.charging = status == ScooterStatus.charging;
      if (status == ScooterStatus.offline) {
        d.handleCommand(ScooterCommand.powerOff, source: 'dashboard');
      } else if (!d.powered) {
        d.handleCommand(ScooterCommand.activate, source: 'dashboard');
      }
      if (status != ScooterStatus.available) {
        d.handleCommand(ScooterCommand.lock, source: 'dashboard');
      }
    }
  }

  String _mac() => [
        'C4', 'DE', 'E2',
        for (var i = 0; i < 3; i++)
          _rnd.nextInt(256).toRadixString(16).padLeft(2, '0').toUpperCase(),
      ].join(':');

  ScooterQr _qr(Scooter s) => ScooterQr(
        url: publicBaseUrl,
        organization: store.organizations[s.organizationId]?.name ?? '',
        mac: s.mac,
        serialNumber: s.serialNumber,
      );

  Map<String, dynamic> _scooterJson(Scooter s) {
    final d = sim.devices[s.id];
    final ride = store.activeRideForScooter(s.id);
    return {
      ...s.toJson(),
      'organization': store.organizations[s.organizationId]?.name,
      'battery': d?.frame.batteryPercentage,
      'rangeM': d?.frame.predictedMileage,
      'lat': d?.position.lat ?? s.homeLat,
      'lng': d?.position.lng ?? s.homeLng,
      'locked': d?.frame.isLocked ?? true,
      'online': d?.online ?? false,
      'errorCode': d?.frame.errorCode ?? 0,
      'speed': d?.speed ?? 0,
      'activeRideId': ride?.id,
      'rider': d?.riderName,
      'updating': d?.updating,
    };
  }

  Map<String, dynamic> _rideJson(Ride r, {bool track = true}) {
    final u = store.users[r.userId];
    final s = store.scooters[r.scooterId];
    final preview = <List<double>>[];
    if (!track && r.track.isNotEmpty) {
      final step = math.max(1, r.track.length ~/ 24);
      for (var i = 0; i < r.track.length; i += step) {
        preview.add([r.track[i].lat, r.track[i].lng]);
      }
      preview.add([r.track.last.lat, r.track.last.lng]);
    }
    return {
      ...r.toJson(withTrack: track),
      if (!track) 'preview': preview,
      'riderName': u?.fullName,
      'username': u?.username,
      'serialNumber': s?.serialNumber,
      'scooterNickname': s?.nickname,
    };
  }

  Map<String, dynamic> _overview() {
    final now = sim.now;
    final today = DateTime.utc(now.year, now.month, now.day);
    final rides = store.rides.values.toList();
    final ridesToday = rides.where((r) => r.startedAt.isAfter(today)).toList();
    final snap = sim.snapshot();
    final days = <Map<String, dynamic>>[];
    for (var i = 13; i >= 0; i--) {
      final d0 = today.subtract(Duration(days: i));
      final d1 = d0.add(const Duration(days: 1));
      final rs = rides.where((r) => !r.startedAt.isBefore(d0) && r.startedAt.isBefore(d1));
      days.add({
        'day': d0.toIso8601String(),
        'rides': rs.length,
        'distanceKm': rs.fold<double>(0, (a, r) => a + r.distanceM) / 1000,
        'revenue': rs.fold<double>(0, (a, r) => a + r.cost),
      });
    }
    final hours = List<int>.filled(24, 0);
    for (final r in rides) {
      hours[(r.startedAt.hour + 3) % 24]++; // Damascus local hour
    }
    final byStatus = <String, int>{};
    for (final s in store.scooters.values) {
      byStatus[s.status] = (byStatus[s.status] ?? 0) + 1;
    }
    final batteries = snap.map((e) => e['battery'] as int).toList();
    return {
      'scooters': store.scooters.length,
      'byStatus': byStatus,
      'online': snap.where((e) => e['online'] == true).length,
      'activeRides': rides.where((r) => r.active).length,
      'ridesToday': ridesToday.length,
      'distanceTodayKm':
          ridesToday.fold<double>(0, (a, r) => a + r.distanceM) / 1000,
      'revenueToday': ridesToday.fold<double>(0, (a, r) => a + r.cost),
      'currency': store.settings.currency,
      'avgBattery': batteries.isEmpty
          ? 0
          : batteries.reduce((a, b) => a + b) / batteries.length,
      'lowBattery': batteries
          .where((b) => b <= store.settings.lowBatteryThreshold)
          .length,
      'faults': snap.where((e) => (e['errorCode'] as int) != 0).length,
      'unreadAlerts': store.alerts.values.where((a) => !a.read).length,
      'riders': store.users.values.where((u) => u.role == UserRole.renter).length,
      'co2SavedKg': rides.fold<double>(0, (a, r) => a + r.distanceM) / 1000 * 0.12,
      'days': days,
      'hours': hours,
      'batteryBuckets': [
        for (var b = 0; b < 5; b++)
          batteries.where((x) => x >= b * 20 && (b == 4 ? x <= 100 : x < (b + 1) * 20)).length
      ],
    };
  }
}

class _ApiError implements Exception {
  _ApiError(this.status, this.message);
  final int status;
  final String message;
}
