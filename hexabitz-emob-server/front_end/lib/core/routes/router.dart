import 'package:emob_front/features/dashboard/views/dashboard_view.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'routes.dart';

class AppRouter {
  static Route<dynamic> generateRoutes(RouteSettings settings) {
    if (kDebugMode) {
      print('Current Route: ${settings.name!}');
    }
    final Map arguments = (settings.arguments ?? {}) as Map;

    switch (settings.name) {
      case AppRoutes.SPLASH_SCREEN_ROUTE:
        /*       {
          return MaterialPageRoute(builder: (_) => const SplashScreen());
        }*/
      case AppRoutes.DASHBOARD_PAGE:
        {
          return MaterialPageRoute(builder: (_) => const DashboardView());
        }

      default:
        return MaterialPageRoute(
            builder: (_) => Scaffold(
                  body: Center(
                      child: Text('No route defined for ${settings.name}.')),
                ));
    }
  }
}
