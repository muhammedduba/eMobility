import 'package:emob_core/emob_core.dart';

/// Where the scooter has been during the current ride, kept in memory for
/// the live map.
class RideTrail {
  static final List<(LatLngD, double)> points = [];
  static DateTime? startedAt;

  static void start() {
    if (startedAt != null) return;
    points.clear();
    startedAt = DateTime.now();
  }

  static void add(LatLngD p, double speed) {
    if (points.isNotEmpty && Geo.distanceM(points.last.$1, p) < 3) return;
    points.add((p, speed));
    if (points.length > 3000) points.removeAt(0);
  }

  static void clear() {
    points.clear();
    startedAt = null;
  }
}
