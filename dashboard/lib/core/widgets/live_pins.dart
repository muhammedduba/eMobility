import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:emob_core/emob_core.dart' show LatLngD, ScooterStatus;
import 'package:flutter/scheduler.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';

import '../data/live/fleet_live.dart';
import '../design/palette.dart';
import '../design/type.dart';
import 'hex.dart';

Color scooterColor(Palette pal, LiveScooter s) {
  if (!s.online) return pal.textFaint;
  if (s.errorCode != 0) return pal.coral;
  if (s.updating != null) return pal.ion;
  return switch (s.status) {
    ScooterStatus.inUse => pal.volt,
    ScooterStatus.charging => pal.mint,
    ScooterStatus.maintenance => pal.copper,
    ScooterStatus.offline || ScooterStatus.retired => pal.textFaint,
    _ => pal.ion,
  };
}

/// Every scooter on the map, glided between the once-a-second fixes so they
/// drive instead of jump, with fading trails, pulses on riding ones and a
/// hover card. Painted in one pass, so a big fleet stays smooth.
class LivePinsLayer extends StatefulWidget {
  const LivePinsLayer({super.key, required this.scooters, required this.trails, this.selected, this.onTap, this.dim});
  final List<LiveScooter> scooters;
  final Map<int, List<LatLngD>> trails;
  final int? selected;
  final ValueChanged<int>? onTap;

  /// Scooters to draw faded (filtered out).
  final bool Function(LiveScooter)? dim;

  @override
  State<LivePinsLayer> createState() => _LivePinsLayerState();
}

class _Glide {
  _Glide(this.from, this.to, this.at);
  LatLngD from;
  LatLngD to;
  double at;
  double heading = 0;
}

class _LivePinsLayerState extends State<LivePinsLayer> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((e) => setState(() => _now = e.inMicroseconds / 1e6))..start();
  double _now = 0;
  final Map<int, _Glide> _g = {};
  int? _hover;
  Offset? _hoverAt;

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  LatLngD _at(_Glide g) {
    final t = ((_now - g.at) / 1.0).clamp(0.0, 1.0);
    return LatLngD(g.from.lat + (g.to.lat - g.from.lat) * t, g.from.lng + (g.to.lng - g.from.lng) * t);
  }

  void _sync() {
    final seen = <int>{};
    for (final s in widget.scooters) {
      seen.add(s.id);
      final g = _g[s.id];
      if (g == null) {
        _g[s.id] = _Glide(s.pos, s.pos, _now)..heading = s.heading;
      } else if (g.to.lat != s.pos.lat || g.to.lng != s.pos.lng) {
        g
          ..from = _at(g)
          ..to = s.pos
          ..at = _now;
      }
      final h = _g[s.id]!;
      // turn the heading the short way round
      var d = (s.heading - h.heading) % 360;
      if (d > 180) d -= 360;
      h.heading += d * 0.12;
    }
    _g.removeWhere((k, _) => !seen.contains(k));
  }

  int? _hit(MapCamera cam, Offset p) {
    int? best;
    var bestD = 22.0;
    for (final s in widget.scooters) {
      final g = _g[s.id];
      if (g == null) continue;
      final o = cam.latLngToScreenOffset(_ll(_at(g)));
      final d = (o - p).distance;
      if (d < bestD) {
        bestD = d;
        best = s.id;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) {
    final cam = MapCamera.of(context);
    final pal = context.pal;
    _sync();
    final pins = <(Offset, LiveScooter, double)>[];
    for (final s in widget.scooters) {
      final g = _g[s.id];
      if (g == null) continue;
      pins.add((cam.latLngToScreenOffset(_ll(_at(g))), s, g.heading));
    }
    final trails = <List<Offset>>[];
    final trailColors = <Color>[];
    for (final s in widget.scooters) {
      final t = widget.trails[s.id];
      if (t == null || t.length < 2 || s.rideId == null) continue;
      if (widget.dim?.call(s) ?? false) continue;
      trails.add([for (final p in t) cam.latLngToScreenOffset(_ll(p)), cam.latLngToScreenOffset(_ll(_at(_g[s.id]!)))]);
      trailColors.add(scooterColor(pal, s));
    }
    final hovered = _hover == null ? null : widget.scooters.where((s) => s.id == _hover).firstOrNull;
    return MouseRegion(
      cursor: _hover != null ? SystemMouseCursors.click : MouseCursor.defer,
      hitTestBehavior: HitTestBehavior.translucent,
      onHover: (e) {
        final h = _hit(cam, e.localPosition);
        if (h != _hover || h != null) {
          setState(() {
            _hover = h;
            _hoverAt = e.localPosition;
          });
        }
      },
      onExit: (_) => setState(() => _hover = null),
      child: Stack(children: [
        Positioned.fill(
          child: GestureDetector(
            behavior: HitTestBehavior.deferToChild,
            onTapUp: (d) {
              final h = _hit(cam, d.localPosition);
              if (h != null) widget.onTap?.call(h);
            },
            child: CustomPaint(
              painter: _PinsPainter(pins, trails, trailColors, pal, _now, widget.selected, _hover, widget.dim),
              child: const SizedBox.expand(),
            ),
          ),
        ),
        if (hovered != null && _hoverAt != null)
          Positioned(
            left: _hoverAt!.dx + 16,
            top: _hoverAt!.dy - 18,
            child: IgnorePointer(child: _HoverCard(s: hovered)),
          ),
      ]),
    );
  }
}

LatLng _ll(LatLngD p) => LatLng(p.lat, p.lng);

class _HoverCard extends StatelessWidget {
  const _HoverCard({required this.s});
  final LiveScooter s;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final c = scooterColor(pal, s);
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
          decoration: BoxDecoration(color: pal.glass, borderRadius: BorderRadius.circular(14), border: Border.all(color: c.withValues(alpha: 0.6))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              Container(width: 8, height: 8, decoration: ShapeDecoration(color: c, shape: const HexBorder(corner: 0))),
              const SizedBox(width: 6),
              Text(s.serial, style: T.number(pal.text, size: 12.5, w: FontWeight.w700)),
            ]),
            const SizedBox(height: 3),
            Text(
              [
                '${s.battery}%',
                if (s.speed > 0.5) '${s.speed.toStringAsFixed(1)} km/h',
                if (s.rider != null) s.rider!,
              ].join(' · '),
              style: T.label(pal.textDim, size: 11.5),
            ),
          ]),
        ),
      ),
    );
  }
}

class _PinsPainter extends CustomPainter {
  _PinsPainter(this.pins, this.trails, this.trailColors, this.pal, this.now, this.selected, this.hover, this.dim);
  final List<(Offset, LiveScooter, double)> pins;
  final List<List<Offset>> trails;
  final List<Color> trailColors;
  final Palette pal;
  final double now;
  final int? selected;
  final int? hover;
  final bool Function(LiveScooter)? dim;

  @override
  void paint(Canvas canvas, Size size) {
    // trails fade from tail to head
    for (var k = 0; k < trails.length; k++) {
      final t = trails[k];
      for (var i = 1; i < t.length; i++) {
        final a = i / t.length;
        canvas.drawLine(
            t[i - 1],
            t[i],
            Paint()
              ..color = trailColors[k].withValues(alpha: 0.75 * a)
              ..strokeWidth = 1.5 + 2.5 * a
              ..strokeCap = StrokeCap.round);
      }
    }
    // pins: dimmed first, the selected one last
    final order = [...pins]..sort((a, b) {
        int rank((Offset, LiveScooter, double) p) =>
            p.$2.id == selected ? 3 : (p.$2.id == hover ? 2 : ((dim?.call(p.$2) ?? false) ? 0 : 1));
        return rank(a).compareTo(rank(b));
      });
    for (final (o, s, heading) in order) {
      final faded = dim?.call(s) ?? false;
      final c = scooterColor(pal, s).withValues(alpha: faded ? 0.25 : 1);
      final big = s.id == selected || s.id == hover;
      final r = big ? 11.0 : 8.0;
      if (s.rideId != null && !faded) {
        final p = (now * 0.8 + s.id * 0.13) % 1.0;
        canvas.drawCircle(o, r + p * 16, Paint()..color = c.withValues(alpha: 0.35 * (1 - p)));
      }
      if (s.id == selected) {
        canvas.drawPath(
            hexPath(o, r + 9, rotation: math.pi / 6 + now * 0.8, corner: 3),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6
              ..color = c);
      }
      if (s.speed > 0.5) {
        final a = (heading - 90) * math.pi / 180;
        final wedge = Path()
          ..moveTo(o.dx + math.cos(a) * r * 1.9, o.dy + math.sin(a) * r * 1.9)
          ..lineTo(o.dx + math.cos(a + 0.55) * r * 1.0, o.dy + math.sin(a + 0.55) * r * 1.0)
          ..lineTo(o.dx + math.cos(a - 0.55) * r * 1.0, o.dy + math.sin(a - 0.55) * r * 1.0)
          ..close();
        canvas.drawPath(wedge, Paint()..color = c);
      }
      canvas.drawPath(hexPath(o, r + 2.2, rotation: math.pi / 6, corner: 2.5), Paint()..color = pal.bg.withValues(alpha: faded ? 0.4 : 1));
      canvas.drawPath(hexPath(o, r, rotation: math.pi / 6, corner: 2.2), Paint()..color = c);
      // a battery tick inside: how full, as a sliver
      if (!faded) {
        final h = r * 0.9 * (s.battery / 100);
        canvas.drawRect(Rect.fromLTWH(o.dx - 1.5, o.dy + r * 0.45 - h, 3, h), Paint()..color = pal.bg.withValues(alpha: 0.7));
      }
    }
  }

  @override
  bool? hitTest(Offset position) => pins.any((p) => (p.$1 - position).distance < 22);

  @override
  bool shouldRepaint(_PinsPainter old) => true;
}
