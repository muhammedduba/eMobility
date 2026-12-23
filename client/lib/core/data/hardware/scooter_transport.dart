import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:emob_core/emob_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../demo/embedded_backend.dart';
import '../network/services/api/api_service.dart';
import '../network/services/api/api_urls.dart';

/// One advertisement seen while scanning.
class ScanHit {
  ScanHit({required this.id, required this.name, required this.rssi, this.device});
  final String id; // MAC on Android, a UUID on iOS
  final String name;
  final int rssi;
  final BluetoothDevice? device;
}

/// The phone side of the scooter link. The app talks to the controller
/// only through this, so the simulated and the real scooter behave alike.
abstract class ScooterTransport {
  /// Raw notification packets from the read characteristic.
  Stream<List<int>> get notifications;

  /// Side channel: simulated GPS fixes and controller events. Empty for a
  /// real scooter.
  Stream<Map<String, dynamic>> get meta;

  /// Fires once when the link drops on its own.
  Future<void> get lost;

  Future<List<ScanHit>> scan({Duration timeout = const Duration(seconds: 4)});

  /// Connects, discovers the scooter service and subscribes to
  /// notifications. [onStep] reports progress for the pairing screen.
  Future<void> connect(String id, {void Function(String step)? onStep});

  Future<void> write(List<int> bytes);

  Future<void> disconnect();

  bool get isSimulated;
}

/// Pause that makes the simulated handshake feel like radio work.
Future<void> _radio(int ms) => Future.delayed(Duration(milliseconds: ms));

String _advName(String serial) => 'HXB-${serial.split('-').last}';

/// The scooter link through the mock server's WebSocket.
class SimTransport implements ScooterTransport {
  WebSocketChannel? _ch;
  final _packets = StreamController<List<int>>.broadcast();
  final _meta = StreamController<Map<String, dynamic>>.broadcast();
  Completer<void> _lost = Completer<void>();
  bool _closing = false;

  @override
  bool get isSimulated => true;
  @override
  Stream<List<int>> get notifications => _packets.stream;
  @override
  Stream<Map<String, dynamic>> get meta => _meta.stream;
  @override
  Future<void> get lost => _lost.future;

  @override
  Future<List<ScanHit>> scan({Duration timeout = const Duration(seconds: 4)}) async {
    await _radio(900);
    final r = await ApiService.sendRequest(url: ApiUrls.nearby);
    final list = r.responseData?.data;
    if (list is! List) return const [];
    final rnd = math.Random();
    return list
        .where((e) => e['status'] == ScooterStatus.available)
        .take(6)
        .map((e) => ScanHit(
            id: e['mac'] as String,
            name: _advName(e['serialNumber'] as String),
            rssi: -48 - rnd.nextInt(40)))
        .toList();
  }

  @override
  Future<void> connect(String id, {void Function(String step)? onStep}) async {
    _closing = false;
    _lost = Completer<void>();
    onStep?.call('scanning');
    await _radio(700);
    onStep?.call('found');
    await _radio(450);
    onStep?.call('connecting');
    final ch = WebSocketChannel.connect(Uri.parse(ApiUrls.linkSocket(id)));
    await ch.ready.timeout(const Duration(seconds: 8));
    _ch = ch;
    ch.stream.listen((m) {
      if (m is List<int>) {
        _packets.add(m);
      } else if (m is String) {
        try {
          _meta.add(jsonDecode(m) as Map<String, dynamic>);
        } catch (_) {}
      }
    }, onDone: _onDone, onError: (_) => _onDone());
    onStep?.call('services');
    await _radio(500);
    onStep?.call('notify');
    await _radio(350);
  }

  void _onDone() {
    if (!_closing && !_lost.isCompleted) _lost.complete();
  }

  @override
  Future<void> write(List<int> bytes) async => _ch?.sink.add(Uint8List.fromList(bytes));

  @override
  Future<void> disconnect() async {
    _closing = true;
    await _ch?.sink.close();
    _ch = null;
  }
}

/// The scooter link straight to the in-app simulator (demo mode).
class EmbeddedTransport implements ScooterTransport {
  VirtualLink? _link;
  final _packets = StreamController<List<int>>.broadcast();
  final _meta = StreamController<Map<String, dynamic>>.broadcast();
  final List<StreamSubscription> _subs = [];
  final Completer<void> _lost = Completer<void>();

  @override
  bool get isSimulated => true;
  @override
  Stream<List<int>> get notifications => _packets.stream;
  @override
  Stream<Map<String, dynamic>> get meta => _meta.stream;
  @override
  Future<void> get lost => _lost.future;

  @override
  Future<List<ScanHit>> scan({Duration timeout = const Duration(seconds: 4)}) async {
    await _radio(1100);
    final rnd = math.Random();
    return EmbeddedBackend.backend.store.scooters.values
        .where((s) => s.status == ScooterStatus.available)
        .take(6)
        .map((s) => ScanHit(id: s.mac, name: _advName(s.serialNumber), rssi: -48 - rnd.nextInt(40)))
        .toList();
  }

  @override
  Future<void> connect(String id, {void Function(String step)? onStep}) async {
    onStep?.call('scanning');
    await _radio(800);
    final link = EmbeddedBackend.backend.openLink(id);
    if (link == null) throw StateError('No scooter answers to $id');
    onStep?.call('found');
    await _radio(500);
    onStep?.call('connecting');
    await _radio(700);
    _link = link;
    _subs
      ..add(link.notifications.listen(_packets.add))
      ..add(link.meta.listen(_meta.add));
    onStep?.call('services');
    await _radio(550);
    onStep?.call('notify');
    await _radio(380);
  }

  @override
  Future<void> write(List<int> bytes) async => _link?.write(bytes);

  @override
  Future<void> disconnect() async {
    for (final s in _subs) {
      await s.cancel();
    }
    _subs.clear();
    await _link?.close();
    _link = null;
  }
}

/// A real Hexabitz scooter over Bluetooth LE (flutter_blue_plus).
class BleTransport implements ScooterTransport {
  BluetoothDevice? _device;
  BluetoothCharacteristic? _write;
  StreamSubscription<List<int>>? _notifySub;
  StreamSubscription<BluetoothConnectionState>? _stateSub;
  final _packets = StreamController<List<int>>.broadcast();
  final _meta = StreamController<Map<String, dynamic>>.broadcast();
  Completer<void> _lost = Completer<void>();
  bool _closing = false;

  @override
  bool get isSimulated => false;
  @override
  Stream<List<int>> get notifications => _packets.stream;
  @override
  Stream<Map<String, dynamic>> get meta => _meta.stream;
  @override
  Future<void> get lost => _lost.future;

  @override
  Future<List<ScanHit>> scan({Duration timeout = const Duration(seconds: 4)}) async {
    if (!await FlutterBluePlus.isSupported) return const [];
    final hits = <String, ScanHit>{};
    final sub = FlutterBluePlus.onScanResults.listen((results) {
      for (final r in results) {
        final name = r.advertisementData.advName.isNotEmpty
            ? r.advertisementData.advName
            : r.device.platformName;
        hits[r.device.remoteId.str] = ScanHit(
            id: r.device.remoteId.str, name: name.isEmpty ? r.device.remoteId.str : name, rssi: r.rssi, device: r.device);
      }
    });
    await FlutterBluePlus.startScan(timeout: timeout);
    await FlutterBluePlus.isScanning.where((s) => !s).first;
    await sub.cancel();
    final list = hits.values.toList()..sort((a, b) => b.rssi.compareTo(a.rssi));
    return list;
  }

  @override
  Future<void> connect(String id, {void Function(String step)? onStep}) async {
    _closing = false;
    _lost = Completer<void>();
    onStep?.call('scanning');
    BluetoothDevice? device;
    final target = id.toUpperCase();
    final hits = await scan(timeout: const Duration(seconds: 6));
    for (final h in hits) {
      if (h.id.toUpperCase() == target || h.name.toUpperCase() == target) {
        device = h.device;
      }
    }
    // Android can connect by MAC even without seeing an advertisement
    device ??= defaultTargetPlatform == TargetPlatform.android ? BluetoothDevice.fromId(id) : null;
    if (device == null) throw StateError('Scooter $id was not found nearby');
    onStep?.call('found');
    onStep?.call('connecting');
    await device.connect(timeout: const Duration(seconds: 20));
    _device = device;
    _stateSub = device.connectionState.listen((s) {
      if (s == BluetoothConnectionState.disconnected && !_closing && !_lost.isCompleted) {
        _lost.complete();
      }
    });
    onStep?.call('services');
    final services = await device.discoverServices();
    BluetoothCharacteristic? read;
    for (final s in services) {
      if (s.uuid.str128.toLowerCase() != ScooterGatt.service) continue;
      for (final c in s.characteristics) {
        final u = c.uuid.str128.toLowerCase();
        if (u == ScooterGatt.notify) read = c;
        if (u == ScooterGatt.write) _write = c;
      }
    }
    if (read == null || _write == null) {
      await disconnect();
      throw StateError('This device is not a Hexabitz scooter');
    }
    onStep?.call('notify');
    await read.setNotifyValue(true);
    _notifySub = read.onValueReceived.listen(_packets.add);
  }

  @override
  Future<void> write(List<int> bytes) async {
    try {
      await _write?.write(bytes, withoutResponse: false);
    } catch (e) {
      debugPrint('BLE write failed: $e');
    }
  }

  @override
  Future<void> disconnect() async {
    _closing = true;
    await _notifySub?.cancel();
    await _stateSub?.cancel();
    await _device?.disconnect();
    _device = null;
    _write = null;
  }
}
