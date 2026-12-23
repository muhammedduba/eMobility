import 'package:material_ui/material_ui.dart';

import '../../core/motion/hex_route.dart';
import '../ride_detail/view/ride_detail_view.dart';
import '../rider_detail/view/rider_detail_view.dart';
import '../scooter_detail/view/scooter_detail_view.dart';
import '../shell/view/shell_view.dart';
import '../sign_in/view/sign_in_view.dart';

class Routes {
  static const String signInRoute = '/';
  static const String shellRoute = '/fleet';
}

class RoutesGenerator {
  static Route<dynamic> getRoute(RouteSettings s) => switch (s.name) {
        Routes.shellRoute => HexRoute(settings: s, builder: (_) => const ShellView()),
        _ => HexRoute(settings: s, builder: (_) => const SignInView()),
      };
}

/// Detail pages open inside the current section, so the rail stays put.
class DashNav {
  static Future<void> scooter(BuildContext context, int id) =>
      Navigator.of(context).push(HexRoute(builder: (_) => ScooterDetailView(id: id)));

  static Future<void> ride(BuildContext context, int id) =>
      Navigator.of(context).push(HexRoute(builder: (_) => RideDetailView(id: id)));

  static Future<void> rider(BuildContext context, Map<String, dynamic> user) =>
      Navigator.of(context).push(HexRoute(builder: (_) => RiderDetailView(user: user)));
}
