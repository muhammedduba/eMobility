import 'package:flutter/material.dart';
import 'package:scooter_app/presentation/battery_screen.dart/battery_screen_view.dart';
import 'package:scooter_app/presentation/connection_screen/connection_screen_view.dart';
import 'package:scooter_app/presentation/main/view/main_view.dart';
import 'package:scooter_app/presentation/map_screen/map_screen_view.dart';
import 'package:scooter_app/presentation/qr_screen/veiw/qr_screen_view.dart';
import 'package:scooter_app/presentation/resources/strings_manager.dart';
import 'package:scooter_app/presentation/spalsh/splash_view.dart';
import 'package:scooter_app/presentation/status_screen/status_screen_view.dart';

import '../settings/settings_views.dart';

class Routes {
  static const String splashRout = '/';
  static const String mainRout = '/main';
  static const String mapViewRout = '/mapView';
  static const String connectionViewRout = '/connectionView';
  static const String qrViewRout = '/qrView';
  static const String statusViewRout = '/statusView';
  static const String batteryViewRout = '/batteryView';
  static const String settingsViewRout = '/SettingsView';
}

class RoutesGenerator {
  static Route<dynamic> getRout(RouteSettings settings) {
    switch (settings.name) {
      case Routes.splashRout:
        return MaterialPageRoute(builder: (_) => const SplashView());
      case Routes.mainRout:
        return MaterialPageRoute(builder: (_) => const MainView());
      case Routes.mapViewRout:
        return MaterialPageRoute(builder: (_) => const MapScreenView());
      case Routes.connectionViewRout:
        return MaterialPageRoute(builder: (_) => const ConnectionScreenView());
      case Routes.statusViewRout:
        return MaterialPageRoute(builder: (_) => const StatusScreenView());
      case Routes.qrViewRout:
        return MaterialPageRoute(builder: (_) => const QrScreenView());
      case Routes.batteryViewRout:
        return MaterialPageRoute(builder: (_) => const BatteryScreenView());
      case Routes.settingsViewRout:
        return MaterialPageRoute(builder: (_) => const SettingsScreenView());
      default:
        return unDefinedRoute();
    }
  }

  static Route<dynamic> unDefinedRoute() {
    return MaterialPageRoute(
      builder: (_) => Scaffold(
        appBar: AppBar(
          title: const Text(AppStrings.noRouteFound),
        ),
        body: const Center(
          child: Text(AppStrings.noRouteFound),
        ),
      ),
    );
  }
}
