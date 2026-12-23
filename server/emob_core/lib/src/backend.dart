import 'dart:async';

import 'api/emob_api.dart';
import 'sim/fleet_simulator.dart';
import 'sim/virtual_scooter.dart';
import 'store/emob_store.dart';

/// Store + simulated fleet + API in one object. The shelf server wraps it
/// with HTTP and WebSockets; the apps can also run it in-process (demo mode).
class EmobBackend {
  EmobBackend._(this.store, this.sim, this.api);

  factory EmobBackend.create({
    Map<String, dynamic>? snapshot,
    int seed = 2026,
    bool start = true,
    String publicBaseUrl = 'http://localhost:8080',
    int tickMs = 250,
  }) {
    final store = EmobStore();
    if (snapshot != null) {
      store.loadJson(snapshot);
    } else {
      store.seed(seed: seed);
    }
    final sim = FleetSimulator(store, tickMs: tickMs);
    final api = EmobApi(store, sim, publicBaseUrl: publicBaseUrl);
    final b = EmobBackend._(store, sim, api);
    if (start) sim.start();
    return b;
  }

  final EmobStore store;
  final FleetSimulator sim;
  final EmobApi api;

  Future<ApiResponse> handle(ApiRequest req) => api.handle(req);

  /// Opens the simulated BLE link of the scooter with this serial or MAC.
  VirtualLink? openLink(String serialOrMac) {
    final key = serialOrMac.trim().toUpperCase();
    for (final s in store.scooters.values) {
      if (s.serialNumber.toUpperCase() == key || s.mac.toUpperCase() == key) {
        return sim.device(s.id)?.openLink();
      }
    }
    return null;
  }

  Future<void> dispose() => sim.dispose();
}
