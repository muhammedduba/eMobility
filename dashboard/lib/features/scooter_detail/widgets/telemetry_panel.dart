import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../core/data/live/fleet_live.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/rolling_number.dart';
import '../../../core/motion/springs.dart';
import '../../../core/widgets/hex.dart';
import '../../../core/widgets/kit.dart';

/// Live readings: a speed arc of hex LEDs that light up to the current speed
/// with the speed limit marked, and the main electrical and thermal values.
class TelemetryPanel extends StatelessWidget {
  const TelemetryPanel({super.key, required this.frame, required this.live});
  final Map<String, dynamic>? frame;
  final LiveScooter? live;

  double _d(String k) => ((frame?[k] as num?) ?? 0).toDouble();

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final speed = live?.speed ?? _d('currentSpeed');
    final limit = live?.speedLimit ?? _d('speedLimit');
    final battery = live?.battery ?? _d('batteryPercentage').round();
    final stats = [
      ('battery'.tr(), '$battery', '%', Icons.battery_full_rounded, pal.battery(battery)),
      ('range'.tr(), (_d('predictedMileage') / 1000).toStringAsFixed(1), 'km', Icons.route_rounded, pal.ion),
      ('pack_voltage'.tr(), _d('batteryVolt').toStringAsFixed(1), 'V', Icons.electric_bolt_rounded, pal.voltInk),
      ('current'.tr(), _d('batteryCurrent').toStringAsFixed(1), 'A', Icons.waves_rounded, pal.ion),
      ('power'.tr(), _d('scooterPower').toStringAsFixed(0), 'W', Icons.bolt_rounded, pal.copper),
      ('mos_temp'.tr(), _d('mosTemp').toStringAsFixed(1), '°C', Icons.device_thermostat_rounded, _d('mosTemp') > 55 ? pal.coral : pal.copper),
      ('battery_temp'.tr(), math.max(_d('batteryTempS1'), _d('batteryTempS2')).toStringAsFixed(1), '°C', Icons.thermostat_auto_rounded, pal.copper),
      ('health'.tr(), _d('batteryHealth').toStringAsFixed(0), '%', Icons.favorite_rounded, pal.mint),
      ('cycles'.tr(), _d('batteryCycleTimes').toStringAsFixed(0), '', Icons.loop_rounded, pal.textDim),
      ('odometer'.tr(), (_d('totalRideMileage') / 1000).toStringAsFixed(0), 'km', Icons.speed_rounded, pal.textDim),
    ];
    return Panel(
      child: LayoutBuilder(builder: (context, box) {
        final narrow = box.maxWidth < 620;
        final gauge = SizedBox(
          width: 250,
          height: 210,
          child: SpringValue(
            value: speed,
            builder: (_, v, _) => CustomPaint(
              painter: _ArcPainter(v, limit, 30, pal, live?.zoneCap),
              child: Padding(
                padding: const EdgeInsets.only(top: 50),
                child: Column(children: [
                  RollingText(v.toStringAsFixed(1), style: T.display(pal.text, size: 48)),
                  Text('km/h', style: T.label(pal.textDim)),
                  const SizedBox(height: 8),
                  Text('limit_value'.tr(args: [limit.toStringAsFixed(0)]), style: T.number(pal.voltInk, size: 12)),
                  if (live?.zoneCap != null)
                    Text('zone_cap'.tr(args: [live!.zoneCap!.toStringAsFixed(0)]), style: T.number(pal.copper, size: 11.5)),
                ]),
              ),
            ),
          ),
        );
        final gridW = narrow ? box.maxWidth : box.maxWidth - 250 - 18;
        final cols = (gridW / 150).floor().clamp(1, 5);
        final cellW = (gridW - 10 * (cols - 1)) / cols;
        final grid = Wrap(spacing: 10, runSpacing: 10, children: [
          for (final (l, v, u, i, c) in stats)
            SizedBox(
              width: cellW,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: pal.surface2.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(16)),
                child: Row(children: [
                  Icon(i, size: 16, color: c),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(l, style: T.label(pal.textDim, size: 11), maxLines: 1, overflow: TextOverflow.ellipsis),
                      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                        Flexible(child: RollingText(v, style: T.number(pal.text, size: 16, w: FontWeight.w700))),
                        const SizedBox(width: 3),
                        Padding(padding: const EdgeInsets.only(bottom: 2), child: Text(u, style: T.label(pal.textFaint, size: 11))),
                      ]),
                    ]),
                  ),
                ]),
              ),
            ),
        ]);
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SectionLabel('live_telemetry'.tr(),
              trailing: StatusPill(label: (live?.online ?? false) ? 'online'.tr() : 'offline'.tr(), color: (live?.online ?? false) ? pal.mint : pal.textFaint)),
          narrow
              ? Column(children: [gauge, const SizedBox(height: 10), grid])
              : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [gauge, const SizedBox(width: 18), Expanded(child: grid)]),
        ]);
      }),
    );
  }
}

class _ArcPainter extends CustomPainter {
  _ArcPainter(this.speed, this.limit, this.max, this.pal, this.cap);
  final double speed;
  final double limit;
  final double max;
  final Palette pal;
  final double? cap;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.62);
    final r = size.width * 0.44;
    const n = 30;
    const start = math.pi * 0.8, sweep = math.pi * 1.4;
    for (var i = 0; i < n; i++) {
      final v = (i + 0.5) / n * max;
      final a = start + sweep * (i / (n - 1));
      final p = c + Offset(math.cos(a), math.sin(a)) * r;
      final lit = v <= speed;
      final over = v > limit;
      final col = lit ? (over ? pal.coral : (v > limit * 0.8 ? pal.copper : pal.volt)) : pal.line.withValues(alpha: 0.6);
      final hp = hexPath(p, lit ? 6.2 : 5.2, rotation: a, corner: 1.4);
      if (lit) canvas.drawPath(hp, Paint()..color = col.withValues(alpha: 0.4)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
      canvas.drawPath(hp, Paint()..color = col);
    }
    void mark(double value, Color col) {
      final a = start + sweep * (value / max).clamp(0, 1);
      final p1 = c + Offset(math.cos(a), math.sin(a)) * (r - 14);
      final p2 = c + Offset(math.cos(a), math.sin(a)) * (r + 14);
      canvas.drawLine(p1, p2, Paint()
        ..color = col
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round);
    }

    mark(limit, pal.voltInk);
    if (cap != null) mark(cap!, pal.copper);
    // faint inner glow that follows the speed
    canvas.drawCircle(c, r * 0.7, Paint()
      ..shader = ui.Gradient.radial(c, r * 0.7, [pal.volt.withValues(alpha: 0.10 * (speed / max).clamp(0, 1)), pal.volt.withValues(alpha: 0)]));
  }

  @override
  bool shouldRepaint(_ArcPainter old) => old.speed != speed || old.limit != limit || old.pal != pal || old.cap != cap;
}

/// Ten cell voltages as a honeycomb; cells that drift from the pack's
/// average turn copper, then coral.
class CellComb extends StatefulWidget {
  const CellComb({super.key, required this.cells});
  final List<double> cells;

  @override
  State<CellComb> createState() => _CellCombState();
}

class _CellCombState extends State<CellComb> {
  int? _hover;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final cells = widget.cells;
    if (cells.isEmpty) return const SizedBox(height: 60);
    final mean = cells.reduce((a, b) => a + b) / cells.length;
    final minI = cells.indexOf(cells.reduce(math.min));
    final spread = cells.reduce(math.max) - cells.reduce(math.min);
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SectionLabel('cells'.tr(), trailing: Text('spread_value'.tr(args: [(spread * 1000).toStringAsFixed(0)]), style: T.number(spread > 0.08 ? pal.coral : pal.textDim, size: 12))),
        LayoutBuilder(builder: (context, box) {
          final r = math.min(box.maxWidth / (5 * 1.75 + 1), 36.0);
          final h = r * math.sqrt(3);
          final centres = [
            for (var i = 0; i < cells.length; i++)
              Offset(r * 1.1 + (i % 5) * r * 1.75 + (i >= 5 ? r * 0.875 : 0), h * 0.55 + (i ~/ 5) * h * 0.9),
          ];
          return SizedBox(
            height: h * 1.55 + 26,
            child: MouseRegion(
              onHover: (e) {
                int? best;
                for (var i = 0; i < centres.length; i++) {
                  if ((centres[i] - e.localPosition).distance < r) best = i;
                }
                setState(() => _hover = best);
              },
              onExit: (_) => setState(() => _hover = null),
              child: CustomPaint(painter: _CombPainter(cells, centres, r, mean, minI, pal, _hover), size: Size.infinite),
            ),
          );
        }),
      ]),
    );
  }
}

class _CombPainter extends CustomPainter {
  _CombPainter(this.cells, this.centres, this.r, this.mean, this.minI, this.pal, this.hover);
  final List<double> cells;
  final List<Offset> centres;
  final double r;
  final double mean;
  final int minI;
  final Palette pal;
  final int? hover;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < cells.length; i++) {
      final dev = (cells[i] - mean).abs();
      final col = dev > 0.1 ? pal.coral : (dev > 0.04 ? pal.copper : pal.volt);
      final fill = ((cells[i] - 3.0) / 1.2).clamp(0.0, 1.0);
      final c = centres[i];
      final rr = r * (hover == i ? 0.98 : 0.9);
      final hex = hexPath(c, rr, rotation: math.pi / 6, corner: 4);
      canvas.drawPath(hex, Paint()..color = pal.surface2);
      canvas.save();
      canvas.clipPath(hex);
      canvas.drawRect(Rect.fromLTRB(c.dx - rr, c.dy + rr - 2 * rr * fill, c.dx + rr, c.dy + rr), Paint()..color = col.withValues(alpha: 0.55));
      canvas.restore();
      canvas.drawPath(hex, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = i == minI ? 2 : 1
        ..color = i == minI ? pal.coral : pal.line);
      final tp = TextPainter(
          text: TextSpan(text: cells[i].toStringAsFixed(hover == i ? 3 : 2), style: T.number(pal.text, size: hover == i ? 11.5 : 10.5, w: FontWeight.w700)),
          textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
      final lp = TextPainter(text: TextSpan(text: 'C${i + 1}', style: T.label(pal.textFaint, size: 9)), textDirection: TextDirection.ltr)..layout();
      lp.paint(canvas, c + Offset(-lp.width / 2, tp.height / 2 + 1));
    }
  }

  @override
  bool shouldRepaint(_CombPainter old) => true;
}
