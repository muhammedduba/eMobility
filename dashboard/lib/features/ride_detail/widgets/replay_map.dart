import 'dart:math' as math;

import 'package:emob_core/emob_core.dart' show LatLngD;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';

import '../../../core/design/palette.dart';
import '../../../core/widgets/emob_map.dart';

/// The ride's route coloured by speed, with a pin that rides it at [t] (0..1).
class ReplayMap extends StatefulWidget {
  const ReplayMap({super.key, required this.track, required this.t, this.height = 420});
  final List<List<double>> track;
  final double t;
  final double height;

  @override
  State<ReplayMap> createState() => _ReplayMapState();
}

class _ReplayMapState extends State<ReplayMap> {
  final _map = MapController();

  /// Position, heading and index along the track at progress [t].
  static (LatLngD, double, int) at(List<List<double>> track, double t) {
    if (track.isEmpty) return (const LatLngD(33.5128, 36.2885), 0, 0);
    if (track.length == 1) return (LatLngD(track[0][1], track[0][2]), 0, 0);
    final total = track.last[0] - track.first[0];
    final target = track.first[0] + total * t.clamp(0, 1);
    var i = 0;
    while (i < track.length - 2 && track[i + 1][0] < target) {
      i++;
    }
    final a = track[i], b = track[i + 1];
    final span = math.max(1e-6, b[0] - a[0]);
    final k = ((target - a[0]) / span).clamp(0.0, 1.0);
    final pos = LatLngD(a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k);
    final heading = math.atan2(b[2] - a[2], b[1] - a[1]) * 180 / math.pi;
    return (pos, heading, i);
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final track = widget.track;
    final pts = [for (final p in track) (LatLngD(p[1], p[2]), p[3])];
    final (pos, heading, idx) = at(track, widget.t);
    var center = const LatLng(33.5128, 36.2885);
    if (track.isNotEmpty) {
      final lats = track.map((p) => p[1]), lngs = track.map((p) => p[2]);
      center = LatLng((lats.reduce(math.min) + lats.reduce(math.max)) / 2, (lngs.reduce(math.min) + lngs.reduce(math.max)) / 2);
    }
    final travelled = [for (final p in track.take(idx + 1)) LatLng(p[1], p[2]), LatLng(pos.lat, pos.lng)];
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: widget.height,
        child: EmobMap(
          center: center,
          zoom: 15,
          controller: _map,
          polylines: [
            ...speedPolylines(pts, pal, width: 5).map((p) => Polyline(points: p.points, color: p.color.withValues(alpha: 0.35), strokeWidth: 5)),
            if (travelled.length > 1) Polyline(points: travelled, color: pal.volt, strokeWidth: 6, borderColor: pal.bg, borderStrokeWidth: 2),
          ],
          markers: [
            if (track.isNotEmpty) ...[
              Marker(point: LatLng(track.first[1], track.first[2]), width: 18, height: 18, child: _Dot(color: pal.mint)),
              Marker(point: LatLng(track.last[1], track.last[2]), width: 18, height: 18, child: _Dot(color: pal.coral)),
              Marker(point: LatLng(pos.lat, pos.lng), width: 54, height: 54, child: ScooterPin(heading: heading, size: 54)),
            ],
          ],
        ),
      ),
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: context.pal.bg, width: 3)),
      );
}
