import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:emob_core/emob_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/ride_trail.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/rise_in.dart';
import '../../../core/motion/rolling_number.dart';
import '../../../core/motion/springs.dart';
import '../../../core/widgets/kit.dart';
import '../../../core/widgets/route_glyph.dart';
import '../../resources/routes_manager.dart';

/// The receipt after a ride: the route draws itself, the totals roll in and
/// a few leaves float up for the CO2 that was saved.
class TripSummaryView extends StatefulWidget {
  const TripSummaryView({super.key, required this.ride});
  final Map<String, dynamic> ride;

  @override
  State<TripSummaryView> createState() => _TripSummaryViewState();
}

class _TripSummaryViewState extends State<TripSummaryView> with SingleTickerProviderStateMixin {
  late final AnimationController _draw =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..forward();

  @override
  void initState() {
    super.initState();
    RideTrail.clear();
  }

  @override
  void dispose() {
    _draw.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final r = widget.ride;
    final track = ((r['track'] as List?) ?? const []).map((e) => TrackPoint.fromJson(e as List)).toList();
    final pts = [for (final p in track) [p.lat, p.lng]];
    final km = ((r['distanceM'] as num?) ?? 0) / 1000;
    final minutes = (((r['durationS'] as num?) ?? 0) / 60).round();
    final cost = ((r['cost'] as num?) ?? 0).toDouble();
    final co2 = ((r['co2SavedG'] as num?) ?? 0).toDouble();

    return AppPage(
      showBack: false,
      title: 'ride_complete'.tr(),
      subtitle: 'ride_complete_body'.tr(),
      bottom: VoltButton(
        label: 'done'.tr(),
        icon: Icons.check_rounded,
        onTap: () => Navigator.of(context).pushNamedAndRemoveUntil(Routes.qrViewRoute, (_) => false),
      ),
      children: [
        const SizedBox(height: 12),
        Panel(
          padding: EdgeInsets.zero,
          glow: pal.volt,
          child: Column(children: [
            SizedBox(
              height: 220,
              child: Stack(children: [
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _draw,
                    builder: (_, _) => CustomPaint(painter: _LeavesPainter(_draw.value, co2, pal)),
                  ),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: AnimatedBuilder(
                      animation: _draw,
                      builder: (_, _) => RouteGlyph(
                          points: pts.length < 2 ? const [] : pts,
                          progress: EmoSprings.emphasized.transform(_draw.value),
                          stroke: 3.2),
                    ),
                  ),
                ),
                if (pts.length < 2)
                  Center(child: Text('no_route_recorded'.tr(), style: T.body(pal.textDim))),
              ]),
            ),
            _Perforation(color: pal.bg, line: pal.line),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
              child: Column(children: [
                Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  RollingText(km.toStringAsFixed(2), style: T.display(pal.text, size: 52)),
                  Padding(padding: const EdgeInsets.only(bottom: 8, left: 6), child: Text('km'.tr(), style: T.title(pal.textDim, size: 18))),
                  const Spacer(),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    Text('total_cost'.tr(), style: T.label(pal.textDim)),
                    Text('${cost.toStringAsFixed(2)} ${r['currency'] ?? ''}', style: T.number(pal.voltInk, size: 22, w: FontWeight.w700)),
                  ]),
                ]),
                const SizedBox(height: 16),
                _Line('time'.tr(), '$minutes ${'minute'.tr()}'),
                _Line('max_speed'.tr(), '${((r['maxSpeed'] as num?) ?? 0).toStringAsFixed(1)} ${'km_per_hour'.tr()}'),
                _Line('avg_speed'.tr(), '${((r['avgSpeed'] as num?) ?? 0).toStringAsFixed(1)} ${'km_per_hour'.tr()}'),
                _Line('battery_used'.tr(), '${((r['startBattery'] as num?) ?? 0) - ((r['endBattery'] as num?) ?? 0)} %'),
                _Line('energy'.tr(), '${((r['energyWh'] as num?) ?? 0).toStringAsFixed(1)} Wh'),
                _Line('scooter'.tr(), '${r['scooterNickname'] ?? ''} · ${r['serialNumber'] ?? ''}', last: true),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        RiseIn(
          delay: const Duration(milliseconds: 900),
          child: Panel(
            color: pal.mint.withValues(alpha: 0.1),
            border: pal.mint.withValues(alpha: 0.4),
            child: Row(children: [
              Icon(Icons.eco_rounded, color: pal.mint, size: 28),
              const SizedBox(width: 12),
              Expanded(child: Text('co2_saved_line'.tr(args: [co2.toStringAsFixed(0)]), style: T.body(pal.text))),
            ]),
          ),
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.k, this.v, {this.last = false});
  final String k;
  final String v;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: pal.line.withValues(alpha: 0.6)))),
      child: Row(children: [
        Expanded(child: Text(k, style: T.body(pal.textDim, size: 14))),
        Text(v, style: T.number(pal.text, size: 14)),
      ]),
    );
  }
}

/// The tear line of a ticket.
class _Perforation extends StatelessWidget {
  const _Perforation({required this.color, required this.line});
  final Color color;
  final Color line;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 22,
        child: CustomPaint(painter: _PerfPainter(color, line), size: const Size(double.infinity, 22)),
      );
}

class _PerfPainter extends CustomPainter {
  _PerfPainter(this.color, this.line);
  final Color color;
  final Color line;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    canvas.drawCircle(Offset(0, y), 11, Paint()..color = color);
    canvas.drawCircle(Offset(size.width, y), 11, Paint()..color = color);
    final p = Paint()
      ..color = line
      ..strokeWidth = 1.2;
    for (var x = 18.0; x < size.width - 18; x += 9) {
      canvas.drawLine(Offset(x, y), Offset(x + 4, y), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LeavesPainter extends CustomPainter {
  _LeavesPainter(this.t, this.co2, this.pal);
  final double t;
  final double co2;
  final Palette pal;

  @override
  void paint(Canvas canvas, Size size) {
    final n = (co2 / 60).clamp(3, 14).toInt();
    final rnd = math.Random(9);
    for (var i = 0; i < n; i++) {
      final start = rnd.nextDouble() * 0.6;
      final k = ((t - start) / 0.4).clamp(0.0, 1.0);
      if (k <= 0) continue;
      final x = size.width * (0.1 + rnd.nextDouble() * 0.8) + math.sin(k * 6 + i) * 10;
      final y = size.height * (0.95 - k * 0.8);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(k * 3 + i);
      final leaf = Path()
        ..moveTo(0, -6)
        ..quadraticBezierTo(5, 0, 0, 6)
        ..quadraticBezierTo(-5, 0, 0, -6);
      canvas.drawPath(leaf, Paint()..color = pal.mint.withValues(alpha: 0.5 * (1 - k)));
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_LeavesPainter old) => old.t != t;
}
