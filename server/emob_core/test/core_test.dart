import 'dart:async';

import 'package:emob_core/emob_core.dart';
import 'package:test/test.dart';

void main() {
  group('frame codec', () {
    test('field names line up with the tags', () {
      expect(FrameCodec.fieldNames.length, FrameCodec.tagOffsets.length);
      expect(FrameCodec.fieldSizes.length, FrameCodec.tagOffsets.length);
      final last = FrameCodec.tagOffsets.last + 1 + FrameCodec.fieldSizes.last;
      expect(last, 213);
    });
    test('tags sit at the offsets the original app checks', () {
      final bytes = FrameCodec.encode(ScooterFrame());
      expect(bytes.length, 220);
      const expected = {
        0: 97, 3: 98, 6: 99, 9: 100, 12: 101, 17: 102, 22: 103, 27: 104,
        32: 105, 37: 106, 42: 107, 47: 108, 52: 109, 57: 110, 59: 111,
        64: 112, 69: 113, 72: 114, 75: 115, 80: 116, 85: 117, 88: 118,
        91: 119, 94: 120, 97: 121, 102: 122, 105: 65, 108: 66, 113: 67,
        115: 68, 117: 69, 120: 70, 123: 71, 128: 72, 133: 73, 138: 74,
        143: 75, 146: 76, 149: 77, 152: 78, 157: 79, 162: 80, 167: 81,
        172: 82, 177: 83, 182: 84, 187: 85, 192: 86, 197: 87, 202: 88,
        204: 89, 206: 90, 211: 91,
      };
      expected.forEach((offset, tag) => expect(bytes[offset], tag, reason: 'offset $offset'));
    });

    test('round trip keeps values', () {
      final f = ScooterFrame(
        errorCode: 15,
        batteryPercentage: 77,
        currentSpeed: 18.5,
        lockState: ScooterFrame.lockUnlocked,
        speedLimit: 20,
        mode: ScooterFrame.modeSport,
        light: 1,
        brake: 1,
        totalRideMileage: 1234567,
        cellVolts: List.generate(10, (i) => 3.9 + i / 100),
      );
      final back = FrameCodec.decode(FrameCodec.encode(f));
      expect(back.errorCode, 15);
      expect(back.batteryPercentage, 77);
      expect(back.currentSpeed, closeTo(18.5, 1e-4));
      expect(back.isLocked, isFalse);
      expect(back.mode, ScooterFrame.modeSport);
      expect(back.isLightOn, isTrue);
      expect(back.isBraking, isTrue);
      expect(back.totalRideMileage, 1234567);
      expect(back.cellVolts[9], closeTo(3.99, 1e-4));
    });

    test('assembler rebuilds frames from 20-byte packets and resyncs', () {
      final a = FrameAssembler();
      final bytes = FrameCodec.encode(ScooterFrame(batteryPercentage: 50));
      final noisy = <int>[1, 2, 3, 97, 4, ...bytes, ...bytes];
      final frames = <ScooterFrame>[];
      for (var i = 0; i < noisy.length; i += 20) {
        frames.addAll(a.add(noisy.sublist(i, (i + 20).clamp(0, noisy.length))));
      }
      expect(frames.length, 2);
      expect(frames.first.batteryPercentage, 50);
      expect(a.droppedBytes, 5);
    });
  });

  group('virtual scooter', () {
    test('rides when unlocked, stops and keeps state', () {
      final b = EmobBackend.create(start: false);
      final d = b.sim.device(1)!;
      d.handleCommand(ScooterCommand.activate);
      d.boardRider('Test');
      d.handleCommand(ScooterCommand.unlock);
      for (var i = 0; i < 240; i++) {
        d.tick(0.25);
      }
      expect(d.speed, greaterThan(0));
      expect(d.rideMetres, greaterThan(50));
      d.handleCommand(ScooterCommand.lock);
      for (var i = 0; i < 20; i++) {
        d.tick(0.25);
      }
      expect(d.speed, 0);
      d.handleCommand(ScooterCommand.modeEco);
      d.handleCommand(12);
      expect(d.frame.mode, ScooterFrame.modeEco);
      expect(d.frame.speedLimit, 12);
      expect(d.fullSpeed, 12);
    });

    test('critical fault refuses unlock until restart', () async {
      final b = EmobBackend.create(start: false);
      final d = b.sim.device(2)!;
      d.injectFault(18);
      d.handleCommand(ScooterCommand.unlock);
      expect(d.frame.isLocked, isTrue);
      d.handleCommand(ScooterCommand.restart);
      for (var i = 0; i < 12; i++) {
        d.tick(0.25);
      }
      d.handleCommand(ScooterCommand.unlock);
      expect(d.frame.isLocked, isFalse);
    });

    test('link streams packets that decode to frames', () async {
      final b = EmobBackend.create(start: false);
      final serial = b.store.scooters[3]!.serialNumber;
      final link = b.openLink(serial)!;
      final asm = FrameAssembler();
      final got = Completer<ScooterFrame>();
      link.notifications.listen((p) {
        for (final f in asm.add(p)) {
          if (!got.isCompleted && f.isLightOn) got.complete(f);
        }
      });
      link.write([ScooterCommand.activate, ScooterCommand.light]);
      final f = await got.future.timeout(const Duration(seconds: 2));
      expect(f.isLightOn, isTrue);
      await link.close();
    });
  });

  group('api', () {
    late EmobBackend b;
    setUp(() => b = EmobBackend.create(start: false));

    Future<ApiResponse> call(String method, String path,
            {Map<String, String> q = const {}, dynamic body, String? token}) =>
        b.handle(ApiRequest(method: method, path: path, query: q, body: body, token: token));

    test('old app flow: scan, login, session, reading, end', () async {
      final s = b.store.scooters.values.firstWhere((s) => s.status == ScooterStatus.available);
      final org = b.store.organizations[s.organizationId]!.name;
      final scan = await call('POST', 'Scooter/ScanQR',
          q: {'OrgnizationName': org, 'SerialNumber': s.serialNumber});
      expect(scan.status, 200);
      expect(scan.body, s.id);

      final bad = await call('POST', 'Account/Login', q: {'username': 'rider', 'password': 'nope'});
      expect(bad.status, 400);
      final login = await call('POST', 'Account/Login', q: {'username': 'rider', 'password': 'Rider@2026'});
      expect(login.status, 200);
      final token = login.setToken!;
      expect((login.body as Map)['userRole'], UserRole.renter);

      final start = await call('POST', 'Scooter/StartScooterSession',
          q: {'scooterId': '${s.id}'}, token: token);
      expect(start.status, 200);
      final sessionId = start.body as int;

      final read = await call('POST', 'Scooter/PostReading',
          body: {'sessionId': sessionId, 'batteryPercentage': 70}, token: token);
      expect(read.status, 200);

      b.sim.step(4);
      final end = await call('POST', 'Scooter/EndUserSession', token: token);
      expect(end.status, 200);
      expect((end.body as Map)['active'], isFalse);
      expect(b.store.scooters[s.id]!.status, ScooterStatus.available);
    });

    test('renters cannot use fleet endpoints', () async {
      final login = await call('POST', 'Account/Login', q: {'username': 'rider', 'password': 'Rider@2026'});
      final r = await call('GET', 'Fleet/GetScooters', token: login.setToken);
      expect(r.status, 403);
      final admin = await call('POST', 'Account/Login', q: {'username': 'admin', 'password': 'Admin@2026'});
      final ok = await call('GET', 'Fleet/GetScooters', token: admin.setToken);
      expect(ok.status, 200);
      expect((ok.body as List).length, 24);
      final ov = await call('GET', 'Dashboard/GetOverview', token: admin.setToken);
      expect((ov.body as Map)['days'], hasLength(14));
    });

    test('dashboard command reaches the hardware', () async {
      final admin = await call('POST', 'Account/Login', q: {'username': 'admin', 'password': 'Admin@2026'});
      final r = await call('POST', 'Fleet/Command',
          body: {'scooterId': 4, 'command': 'speedLimit', 'value': 14}, token: admin.setToken);
      expect(r.status, 200);
      expect(b.sim.device(4)!.frame.speedLimit, 14);
    });

    test('slow zone caps the speed', () {
      final d = b.sim.device(1)!;
      final oldCity = b.store.zones.values.firstWhere((z) => z.name == 'Old City');
      d.position = LatLngD(oldCity.points[0][0] - 0.002, oldCity.points[0][1] + 0.006);
      b.sim.step(0.25);
      expect(d.zoneCap, 10);
    });

    test('store survives a json round trip', () {
      final j = b.store.toJson();
      final again = EmobStore()..loadJson(j);
      expect(again.scooters.length, b.store.scooters.length);
      expect(again.rides.length, b.store.rides.length);
      expect(again.nextId('ride'), b.store.nextId('ride'));
    });
  });
}
