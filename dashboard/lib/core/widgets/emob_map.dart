import 'dart:math' as math;

import 'package:emob_core/emob_core.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';

import '../design/palette.dart';
import 'hex.dart';

LatLng ll(LatLngD p) => LatLng(p.lat, p.lng);

/// OpenStreetMap with the app's look: darkened tiles at night, zones as
/// tinted polygons.
class EmobMap extends StatelessWidget {
  const EmobMap({
    super.key,
    required this.center,
    this.zoom = 15,
    this.controller,
    this.zones = const [],
    this.polylines = const [],
    this.markers = const [],
    this.interactive = true,
    this.layers = const [],
    this.onTap,
    this.zoneOpacity = 1,
  });

  final LatLng center;
  final double zoom;
  final MapController? controller;
  final List<Map<String, dynamic>> zones;
  final List<Polyline> polylines;
  final List<Marker> markers;
  final bool interactive;

  /// Extra map layers drawn above the markers (live pins, editors).
  final List<Widget> layers;
  final void Function(LatLng point)? onTap;
  final double zoneOpacity;

  static Color zoneColor(Palette pal, String type) => switch (type) {
        ZoneType.slow => pal.copper,
        ZoneType.noRide => pal.coral,
        ZoneType.noParking => pal.coral,
        _ => pal.ion,
      };

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return ColoredBox(
      color: pal.surface2,
      child: FlutterMap(
        mapController: controller,
        options: MapOptions(
          initialCenter: center,
          initialZoom: zoom,
          backgroundColor: pal.surface2,
          onTap: onTap == null ? null : (_, p) => onTap!(p),
          interactionOptions: InteractionOptions(
              flags: interactive ? InteractiveFlag.all & ~InteractiveFlag.rotate : InteractiveFlag.none),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.hexabitz.emob_dashboard',
            tileBuilder: pal.isDark ? darkModeTileBuilder : null,
          ),
          PolygonLayer(polygons: [
            for (final z in zones)
              Polygon(
                points: [
                  for (final p in (z['points'] as List)) LatLng((p[0] as num).toDouble(), (p[1] as num).toDouble())
                ],
                color: zoneColor(pal, z['type'] as String)
                    .withValues(alpha: (z['type'] == ZoneType.serviceArea ? 0.04 : 0.16) * zoneOpacity),
                borderColor: zoneColor(pal, z['type'] as String).withValues(alpha: 0.8),
                borderStrokeWidth: z['type'] == ZoneType.serviceArea ? 1.5 : 2,
                pattern: z['type'] == ZoneType.serviceArea
                    ? StrokePattern.dashed(segments: const [10, 6])
                    : const StrokePattern.solid(),
              ),
          ]),
          PolylineLayer(polylines: polylines),
          MarkerLayer(markers: markers),
          ...layers,
        ],
      ),
    );
  }
}

/// The scooter on a map: a volt hex with a heading wedge and a halo.
class ScooterPin extends StatelessWidget {
  const ScooterPin({super.key, required this.heading, this.color, this.pulse = 0, this.size = 44});
  final double heading;
  final Color? color;
  final double pulse;
  final double size;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return CustomPaint(size: Size.square(size), painter: _PinPainter(heading, color ?? pal.volt, pal, pulse));
  }
}

class _PinPainter extends CustomPainter {
  _PinPainter(this.heading, this.color, this.pal, this.pulse);
  final double heading;
  final Color color;
  final Palette pal;
  final double pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width * 0.28;
    if (pulse > 0) {
      canvas.drawCircle(c, r + pulse * r * 1.2, Paint()..color = color.withValues(alpha: 0.35 * (1 - pulse)));
    }
    // heading wedge
    final a = (heading - 90) * math.pi / 180;
    final wedge = Path()
      ..moveTo(c.dx + math.cos(a) * r * 1.9, c.dy + math.sin(a) * r * 1.9)
      ..lineTo(c.dx + math.cos(a + 0.5) * r * 1.05, c.dy + math.sin(a + 0.5) * r * 1.05)
      ..lineTo(c.dx + math.cos(a - 0.5) * r * 1.05, c.dy + math.sin(a - 0.5) * r * 1.05)
      ..close();
    canvas.drawPath(wedge, Paint()..color = color.withValues(alpha: 0.9));
    canvas.drawPath(hexPath(c, r * 1.15, rotation: math.pi / 6, corner: 3), Paint()..color = pal.bg);
    canvas.drawPath(hexPath(c, r, rotation: math.pi / 6, corner: 3), Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PinPainter old) => old.heading != heading || old.pulse != pulse || old.color != color;
}

/// Polyline segments coloured by speed (ion slow, volt cruising, copper fast).
List<Polyline> speedPolylines(List<(LatLngD, double)> pts, Palette pal, {double width = 5}) {
  if (pts.length < 2) return const [];
  final out = <Polyline>[];
  var run = <LatLng>[ll(pts.first.$1)];
  Color colorFor(double s) => s < 8 ? pal.ion : (s < 18 ? pal.volt : pal.copper);
  var current = colorFor(pts.first.$2);
  for (var i = 1; i < pts.length; i++) {
    final c = colorFor(pts[i].$2);
    run.add(ll(pts[i].$1));
    if (c != current || i == pts.length - 1) {
      out.add(Polyline(points: run, color: current, strokeWidth: width, borderColor: pal.bg, borderStrokeWidth: 2));
      run = [ll(pts[i].$1)];
      current = c;
    }
  }
  return out;
}
