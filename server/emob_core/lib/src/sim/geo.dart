import 'dart:math' as math;

class LatLngD {
  const LatLngD(this.lat, this.lng);
  final double lat;
  final double lng;

  List<double> toJson() => [lat, lng];
  @override
  String toString() => '($lat, $lng)';
}

class Geo {
  static const double earthRadiusM = 6371000;

  static double distanceM(LatLngD a, LatLngD b) {
    final dLat = _rad(b.lat - a.lat);
    final dLng = _rad(b.lng - a.lng);
    final h = math.pow(math.sin(dLat / 2), 2) +
        math.cos(_rad(a.lat)) *
            math.cos(_rad(b.lat)) *
            math.pow(math.sin(dLng / 2), 2);
    return 2 * earthRadiusM * math.asin(math.sqrt(h));
  }

  /// Degrees clockwise from north.
  static double bearing(LatLngD a, LatLngD b) {
    final y = math.sin(_rad(b.lng - a.lng)) * math.cos(_rad(b.lat));
    final x = math.cos(_rad(a.lat)) * math.sin(_rad(b.lat)) -
        math.sin(_rad(a.lat)) *
            math.cos(_rad(b.lat)) *
            math.cos(_rad(b.lng - a.lng));
    return (_deg(math.atan2(y, x)) + 360) % 360;
  }

  static LatLngD lerp(LatLngD a, LatLngD b, double t) =>
      LatLngD(a.lat + (b.lat - a.lat) * t, a.lng + (b.lng - a.lng) * t);

  /// Moves [m] metres from [p] towards [bearingDeg].
  static LatLngD offset(LatLngD p, double m, double bearingDeg) {
    final d = m / earthRadiusM;
    final b = _rad(bearingDeg);
    final lat1 = _rad(p.lat);
    final lng1 = _rad(p.lng);
    final lat2 = math.asin(math.sin(lat1) * math.cos(d) +
        math.cos(lat1) * math.sin(d) * math.cos(b));
    final lng2 = lng1 +
        math.atan2(math.sin(b) * math.sin(d) * math.cos(lat1),
            math.cos(d) - math.sin(lat1) * math.sin(lat2));
    return LatLngD(_deg(lat2), _deg(lng2));
  }

  static bool inPolygon(LatLngD p, List<List<double>> poly) {
    if (poly.length < 3) return false;
    var inside = false;
    for (var i = 0, j = poly.length - 1; i < poly.length; j = i++) {
      final yi = poly[i][0], xi = poly[i][1];
      final yj = poly[j][0], xj = poly[j][1];
      final intersect = ((yi > p.lat) != (yj > p.lat)) &&
          (p.lng < (xj - xi) * (p.lat - yi) / (yj - yi + 1e-12) + xi);
      if (intersect) inside = !inside;
    }
    return inside;
  }

  static double angleDiff(double a, double b) {
    var d = (b - a) % 360;
    if (d > 180) d -= 360;
    if (d < -180) d += 360;
    return d;
  }

  static double _rad(double d) => d * math.pi / 180;
  static double _deg(double r) => r * 180 / math.pi;
}
