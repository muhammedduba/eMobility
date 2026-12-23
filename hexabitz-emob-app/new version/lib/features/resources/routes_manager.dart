import 'package:flutter/material.dart';
import 'package:scooter_app/features/battery_screen.dart/battery_screen_view.dart';
import 'package:scooter_app/features/connection_screen/connection_screen_view.dart';
import 'package:scooter_app/features/main/view/main_view.dart';
import 'package:scooter_app/features/map_screen/map_screen_view.dart';
import 'package:scooter_app/features/qr_screen/veiw/qr_screen_view.dart';
import 'package:scooter_app/features/resources/strings_manager.dart';
import 'package:scooter_app/features/spalsh/splash_view.dart';
import 'package:scooter_app/features/status_screen/status_screen_view.dart';

import '../account/views/sign_in_page.dart';
import '../qr_connect_screen/view/qr_connect_view.dart';
import '../settings/settings_views.dart';

class Routes {
  static const String splashRout = '/';
  static const String mainRout = '/main';
  static const String signup = '/signup';
  static const String mapViewRout = '/mapView';
  static const String connectionViewRout = '/connectionView';
  static const String qrViewRout = '/qrView';
  static const String qrConnectViewRout = '/qrConnectViewRout';
  static const String statusViewRout = '/statusView';
  static const String batteryViewRout = '/batteryView';
  static const String settingsViewRout = '/SettingsView';
}

class RoutesGenerator {
  static Route<dynamic> getRout(RouteSettings settings) {
    final Map arguments = (settings.arguments ?? {}) as Map;
    switch (settings.name) {
      case Routes.splashRout:
        return MaterialPageRoute(builder: (_) => const SplashView());
      case Routes.mainRout:
        return MaterialPageRoute(builder: (_) => const MainPage());
      case Routes.mapViewRout:
        return MaterialPageRoute(builder: (_) => const MapScreenView());
      case Routes.connectionViewRout:
        return MaterialPageRoute(builder: (_) => const ConnectionScreenView());
      case Routes.statusViewRout:
        return MaterialPageRoute(builder: (_) => const StatusScreenView());
      case Routes.qrViewRout:
        return MaterialPageRoute(builder: (_) =>  QrScreenView());
      case Routes.qrConnectViewRout:
        return MaterialPageRoute(builder: (_) =>  const QrConnectScreen());
      case Routes.batteryViewRout:
        return MaterialPageRoute(builder: (_) => const BatteryScreenView());
      case Routes.settingsViewRout:
        return MaterialPageRoute(builder: (_) => const SettingsScreenView());
      case Routes.signup:
        return MaterialPageRoute(builder: (_) =>  SignInPage(serialNumber: arguments['serialNumber'],));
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
