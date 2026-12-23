import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/rolling_number.dart';
import '../../../core/motion/springs.dart';
import '../../../core/widgets/hex.dart';

/// The speed "halo": a ring of hex cells that light up with speed, streams of
/// air rushing through the middle, a red flash on braking and a notch for
/// the speed cap.
class HaloSpeedometer extends StatefulWidget {
  const HaloSpeedometer({
    super.key,
    required this.speed,
    required this.limit,
    required this.braking,
    required this.locked,
    this.zoneCap,
    this.modeLabel = '',
    this.size = 300,
  });

  final double speed;
  final double limit;
  final bool braking;
  final bool locked;
  final double? zoneCap;
  final String modeLabel;
  final double size;

  @override
  State<HaloSpeedometer> createState() => _HaloSpeedometerState();
}

class _HaloSpeedometerState extends State<HaloSpeedometer> with SingleTickerProviderStateMixin {
  late final AnimationController _clock =
      AnimationController(vsync: this, duration: const Duration(seconds: 60))..repeat();

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return SizedBox.square(
      dimension: widget.size,
      child: SpringValue(
        value: widget.speed,
        spring: EmoSprings.lazy,
        builder: (context, speed, _) => SpringValue(
          value: widget.braking ? 1 : 0,
          spring: EmoSprings.snappy,
          builder: (context, brake, _) => Stack(alignment: Alignment.center, children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _clock,
                builder: (_, _) => CustomPaint(
                  painter: _HaloPainter(
                    speed: speed.clamp(0, 40),
                    limit: widget.limit,
                    zoneCap: widget.zoneCap,
                    brake: brake.clamp(0, 1),
                    locked: widget.locked,
                    time: _clock.value * 60,
                    pal: pal,
                  ),
                ),
              ),
            ),
            Column(mainAxisSize: MainAxisSize.min, children: [
              Text(widget.locked ? 'locked'.tr().toUpperCase() : widget.modeLabel.toUpperCase(),
                  style: T.tag(widget.locked ? pal.textDim : pal.voltInk, size: 11)),
              const SizedBox(height: 6),
              RollingText(widget.speed.clamp(0, 99).toStringAsFixed(0).padLeft(2, '0'),
                  style: T.display(pal.text, size: widget.size * 0.27)),
              const SizedBox(height: 4),
              Text('km_per_hour'.tr(), style: T.label(pal.textDim, size: 13)),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _HaloPainter extends CustomPainter {
  _HaloPainter({
    required this.speed,
    required this.limit,
    required this.zoneCap,
    required this.brake,
    required this.locked,
    required this.time,
    required this.pal,
  });

  final double speed;
  final double limit;
  final double? zoneCap;
  final double brake;
  final bool locked;
  final double time;
  final Palette pal;

  static const int cells = 36;
  static const double maxScale = 30;
  static const double sweepStart = math.pi * 0.75; // 7:30 o'clock
  static const double sweepAngle = math.pi * 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final R = size.width / 2;
    final ringR = R - 16;

    // inner disc
    final disc = R * 0.68;
    canvas.drawCircle(c, disc, Paint()..color = pal.surface.withValues(alpha: pal.isDark ? 0.9 : 0.95));
    canvas.drawCircle(c, disc, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = pal.line);

    // slipstream: streaks rushing through the disc, faster with speed
    canvas.save();
    canvas.clipPath(Path()..addOval(Rect.fromCircle(center: c, radius: disc - 1)));
    final rnd = math.Random(4);
    final speedK = (speed / 25).clamp(0.0, 1.4);
    for (var i = 0; i < 26; i++) {
      final y = c.dy - disc + rnd.nextDouble() * disc * 2;
      final len = 18 + rnd.nextDouble() * 50;
      final v = 40 + rnd.nextDouble() * 120;
      final travel = (time * v * (0.15 + speedK * 2.2) + rnd.nextDouble() * 1000) % (disc * 2 + len);
      final x = c.dx + disc - travel;
      final alpha = (0.05 + 0.3 * speedK) * (1 - ((y - c.dy).abs() / disc));
      canvas.drawLine(Offset(x, y), Offset(x + len * (0.4 + speedK), y), Paint()
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round
        ..color = (i.isEven ? pal.ion : pal.volt).withValues(alpha: alpha.clamp(0, 1)));
    }
    canvas.restore();

    // brake flash
    if (brake > 0.01) {
      canvas.drawCircle(c, disc + 6, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8
        ..color = pal.coral.withValues(alpha: 0.55 * brake)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
    }

    // hex cells on the ring
    final lit = speed / maxScale * cells;
    final limitCell = limit / maxScale * cells;
    final capCell = zoneCap == null ? null : zoneCap! / maxScale * cells;
    final cellR = (ringR * sweepAngle / cells) * 0.42;
    for (var i = 0; i < cells; i++) {
      final a = sweepStart + sweepAngle * (i + 0.5) / cells;
      final p = c + Offset.fromDirection(a, ringR);
      final on = (lit - i).clamp(0.0, 1.0);
      final over = i >= limitCell;
      final t = i / cells;
      final base = Color.lerp(Color.lerp(pal.ion, pal.volt, (t * 2).clamp(0, 1))!, pal.copper, ((t - 0.55) * 2.2).clamp(0, 1))!;
      final color = locked ? pal.textFaint : base;
      final path = hexPath(p, cellR * (0.75 + 0.25 * on), rotation: a, corner: 2);
      if (on > 0) {
        canvas.drawPath(path, Paint()
          ..color = color.withValues(alpha: 0.35 * on)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7));
      }
      canvas.drawPath(path, Paint()
        ..color = on > 0
            ? color.withValues(alpha: 0.25 + 0.75 * on)
            : (over ? pal.line.withValues(alpha: 0.35) : pal.line.withValues(alpha: 0.9)));
    }

    // speed limit notch and zone cap notch
    void notch(double cell, Color color, double len) {
      final a = sweepStart + sweepAngle * cell / cells;
      final p1 = c + Offset.fromDirection(a, ringR + cellR + 4);
      final p2 = c + Offset.fromDirection(a, ringR + cellR + 4 + len);
      canvas.drawLine(p1, p2, Paint()
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..color = color);
    }

    notch(limitCell, pal.textDim, 8);
    if (capCell != null) notch(capCell, pal.copper, 12);

    // scale labels
    for (final v in [0, 10, 20, 30]) {
      final a = sweepStart + sweepAngle * v / maxScale;
      final p = c + Offset.fromDirection(a, ringR - cellR - 14);
      final tp = TextPainter(text: TextSpan(text: '$v', style: T.tag(pal.textFaint, size: 9.5)), textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_HaloPainter old) => true;
}
