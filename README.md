# Hexabitz eMobility

Three parts that work together, and also on their own:

| Folder | What it is | Built with |
| --- | --- | --- |
| `server/` | Mock backend: the old REST API plus new endpoints, and a simulator of the scooter hardware (BLE frame, commands, battery, motor, GPS) for a whole fleet | Dart, `shelf` |
| `server/emob_core/` | The shared core: frame codec, commands, virtual scooters, fleet simulator, store and API logic, with no HTTP in it | pure Dart |
| `client/` | Rider app (Android, iOS, web): scan the QR, sign in, pair, ride, end the ride | Flutter, Bloc, Dio, Provider, GetIt |
| `dashboard/` | Fleet dashboard (web): live map, scooters, remote control, rides, people, zones, alerts, firmware, organizations, settings | Flutter web, same stack as the app |

Both apps can run with **no server at all**: the same `emob_core` backend runs inside the app ("demo" mode). Point them at `server/` to share one live fleet between the app and the dashboard.

## Run it

Flutter 3.50 or newer (the apps use the `material_ui` and `cupertino_ui` packages).

```bash
# 1. the mock server (optional) on http://localhost:8080
cd server
dart pub get
dart run bin/server.dart            # --fresh to reseed, --port 9000, --data path/to/state.json

# 2. the dashboard
cd dashboard
flutter pub get
flutter run -d chrome                                   # demo inside the page
flutter run -d chrome --dart-define=EMOB_API=http://localhost:8080   # against the server

# 3. the rider app
cd client
flutter pub get
flutter run                                             # demo, simulated scooter
flutter run --dart-define=EMOB_API=http://<your-pc-ip>:8080          # server + simulated scooter over WebSocket
flutter run --dart-define=EMOB_MODE=ble --dart-define=EMOB_API=...   # a real scooter over Bluetooth
```

The connection can also be switched inside each app (the app's connection settings page, and the switch on the dashboard's sign-in page).

## Demo accounts

| Who | Username | Password |
| --- | --- | --- |
| Admin | `admin` | `Admin@2026` |
| Operator | `ops` | `Ops@2026` |
| Owner (Campus Ride) | `campus` | `Campus@2026` |
| Rider | `rider` | `Rider@2026` |

The seed has 2 organizations, 24 scooters (`HXB-S1-0001` … `0024`), 5 zones around Damascus, 3 firmware releases, 14 days of rides and 10 simulated riders who take scooters out so the fleet keeps moving. Turn them off in the dashboard's settings.

## How the hardware is simulated

Each scooter is a `VirtualScooter` that speaks the original controller protocol:

- the same GATT service and characteristics as the real controller,
- a 220-byte telemetry frame of tagged little-endian fields, sent as 20-byte notifications,
- the original one-byte commands (lock 98, unlock 99, restart 100, power off 101, activate 102, light 104, modes N/E/S, speed limit 5 to 22), plus ring 105 and frame request 106.

Under the frame there is a small physics model: a 10S 7.8 Ah pack with cell voltages (one cell drifts on older packs), motor current, controller and battery temperatures, tilt, speed limit, zone caps, faults from the controller manual (E10 to E44), charging, and firmware flashing.

The app reaches a scooter in one of three ways, all through `ScooterTransport`:

| Mode | Link |
| --- | --- |
| demo | in-process, straight to the simulator |
| server | `ws://…/ws/link/<serial or mac>`, binary packets out, command bytes in |
| ble | `flutter_blue_plus` to a real controller |

The dashboard watches `ws://…/ws/fleet` (staff only) for fleet snapshots, events and, on request, one scooter's raw frames.

## API

`GET /` on the server lists every endpoint. The old ones keep their shapes (`Account/Login`, `Scooter/ScanQR`, `Scooter/StartScooterSession`, `Scooter/PostReading`, `Scooter/EndUserSession`, raw JSON bodies and `{message}` errors); the new ones are grouped under `Account`, `Scooter`, `Rides`, `Fleet`, `Dashboard`, `Organizations`, `Zones`, `Alert`, `Firmware` and `Setting`.

## Code layout

Both apps keep the old app's structure: `lib/core` (app settings, DI, network with `ApiService` and `ParallelService`, design, motion, widgets) and one folder per page under `lib/features`, each with its `bloc`, `repositories` and `view`.

## Tests

```bash
cd server/emob_core && dart test     # codec, simulator, API
cd server && dart test               # HTTP, cookie, both sockets
cd client && flutter test            # the whole ride in demo mode
cd dashboard && flutter test         # sign in and every dashboard section in demo mode
```

`SHOTS=1` saves screenshots to `test/shots`; `LOCALE=ar` and `THEME=light` switch language and theme.

## Notes

- `flutter_blue_plus` is pinned to 1.36.8, the last BSD-3 release. Version 2 needs a paid licence for commercial use.
- The street graph used for simulated rides is drawn by hand around real Damascus landmarks; it is not a surveyed road map.
- Map tiles come from OpenStreetMap; check its tile usage policy before production use.
