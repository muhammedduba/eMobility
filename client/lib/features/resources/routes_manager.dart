import 'package:material_ui/material_ui.dart';

import '../../core/motion/hex_route.dart';
import '../battery/view/battery_view.dart';
import '../connection_settings/view/connection_settings_view.dart';
import '../diagnostics/view/diagnostics_view.dart';
import '../find_scooter/view/find_scooter_view.dart';
import '../home/view/home_view.dart';
import '../map/view/map_view.dart';
import '../pairing/view/pairing_view.dart';
import '../preferences/view/preferences_view.dart';
import '../qr_scan/view/qr_scan_view.dart';
import '../ride_detail/view/ride_detail_view.dart';
import '../ride_settings/view/ride_settings_view.dart';
import '../ride_status/view/ride_status_view.dart';
import '../rides/view/rides_view.dart';
import '../sign_in/view/sign_in_view.dart';
import '../splash/view/splash_view.dart';
import '../trip_summary/view/trip_summary_view.dart';

class Routes {
  static const String splashRoute = '/';
  static const String qrViewRoute = '/qrView';
  static const String signInRoute = '/signup';
  static const String pairingRoute = '/qrConnect';
  static const String mainRoute = '/main';
  static const String statusViewRoute = '/statusView';
  static const String batteryViewRoute = '/batteryView';
  static const String mapViewRoute = '/mapView';
  static const String settingsViewRoute = '/SettingsView';
  static const String ridesRoute = '/rides';
  static const String rideDetailRoute = '/rides/detail';
  static const String tripSummaryRoute = '/tripSummary';
  static const String diagnosticsRoute = '/diagnostics';
  static const String findRoute = '/find';
  static const String preferencesRoute = '/preferences';
  static const String connectionRoute = '/connection';
}

class RoutesGenerator {
  static Route<dynamic> getRoute(RouteSettings settings) {
    final args = (settings.arguments ?? const {}) as Map;
    Widget page(BuildContext _) => switch (settings.name) {
          Routes.splashRoute => const SplashView(),
          Routes.qrViewRoute => const QrScanView(),
          Routes.signInRoute => SignInView(serialNumber: args['serialNumber'] as String?),
          Routes.pairingRoute => const PairingView(),
          Routes.mainRoute => const HomePage(),
          Routes.statusViewRoute => const RideStatusView(),
          Routes.batteryViewRoute => const BatteryView(),
          Routes.mapViewRoute => const MapView(),
          Routes.settingsViewRoute => const RideSettingsView(),
          Routes.ridesRoute => const RidesView(),
          Routes.rideDetailRoute => RideDetailView(rideId: args['id'] as int),
          Routes.tripSummaryRoute => TripSummaryView(ride: (args['ride'] as Map).cast<String, dynamic>()),
          Routes.diagnosticsRoute => const DiagnosticsView(),
          Routes.findRoute => const FindScooterView(),
          Routes.preferencesRoute => const PreferencesView(),
          Routes.connectionRoute => const ConnectionSettingsView(),
          _ => const Scaffold(body: Center(child: Text('No route found'))),
        };
    if (settings.name == Routes.splashRoute) {
      return PageRouteBuilder(settings: settings, pageBuilder: (c, _, _) => page(c));
    }
    return HexRoute(builder: page, settings: settings);
  }
}
