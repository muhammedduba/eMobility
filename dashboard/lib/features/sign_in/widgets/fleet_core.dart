import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../../core/design/palette.dart';
import '../../../core/widgets/hex.dart';

/// The sign-in hero: a hexagonal "reactor" with rings that turn at their own
/// pace, scooters running round them like charge carriers, and pulses that
/// leave the core every few seconds. Leans towards the mouse.
class FleetCore extends StatefulWidget {
  const FleetCore({super.key, this.charge = 0});

  /// 0..1, rises while signing in so the core spins up.
  final double charge;

  @override
  State<FleetCore> createState() => _FleetCoreState();
}

class _FleetCoreState extends State<FleetCore> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 60))..repeat();
  Offset _lean = Offset.zero;
  double _spin = 0;
  double _last = 0;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return MouseRegion(
      onHover: (e) {
        final box = context.findRenderObject() as RenderBox?;
        if (box == null) return;
        final s = box.size;
        setState(() => _lean = Offset((e.localPosition.dx / s.width - 0.5) * 2, (e.localPosition.dy / s.height - 0.5) * 2));
      },
      onExit: (_) => setState(() => _lean = Offset.zero),
      child: TweenAnimationBuilder<Offset>(
        tween: Tween(end: _lean),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        builder: (context, lean, _) => AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            // time in seconds, sped up by the charge
            final t = _c.value * 60;
            final dt = (t - _last) < 0 ? 0.016 : (t - _last);
            _last = t;
            _spin += dt * (1 + widget.charge * 5);
            return CustomPaint(painter: _CorePainter(_spin, t, lean, pal, widget.charge), size: Size.infinite);
          },
        ),
      ),
    );
  }
}

class _CorePainter extends CustomPainter {
  _CorePainter(this.spin, this.t, this.lean, this.pal, this.charge);
  final double spin;
  final double t;
  final Offset lean;
  final Palette pal;
  final double charge;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final base = math.min(size.width, size.height) * 0.40;

    // core glow
    canvas.drawCircle(
        c,
        base * 1.6,
        Paint()
          ..shader = ui.Gradient.radial(c, base * 1.6, [
            pal.volt.withValues(alpha: (pal.isDark ? 0.16 : 0.22) + charge * 0.2),
            pal.volt.withValues(alpha: 0),
          ]));

    // outward pulses, one every 2.6 s
    for (var k = 0; k < 3; k++) {
      final p = ((t / 2.6) + k / 3) % 1.0;
      final r = base * (0.28 + p * 1.25);
      canvas.drawPath(
          hexPath(c, r, rotation: math.pi / 6, corner: r * 0.08),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2
            ..color = pal.volt.withValues(alpha: 0.35 * (1 - p)));
    }

    // rings: each its own size, speed and parallax depth
    const rings = [(0.42, 0.05, 0.6), (0.66, -0.032, 1.0), (0.92, 0.021, 1.5)];
    for (var i = 0; i < rings.length; i++) {
      final (k, speed, depth) = rings[i];
      final r = base * k;
      final rc = c + lean * 10 * depth;
      final rot = spin * speed + i * 0.4;
      final ring = hexPath(rc, r, rotation: rot, corner: r * 0.16);
      canvas.drawPath(
          ring,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = i == 1 ? 1.6 : 1
            ..color = pal.line.withValues(alpha: 0.95));
      // ticks on the ring like a PCB scale
      final metric = ring.computeMetrics().first;
      final tick = Paint()..color = pal.textFaint.withValues(alpha: 0.6);
      for (var d = 0.0; d < metric.length; d += 22) {
        final pos = metric.getTangentForOffset(d)!.position;
        canvas.drawCircle(pos, 0.9, tick);
      }
      // charge carriers (scooters) running round the ring
      final carriers = 2 + i;
      for (var j = 0; j < carriers; j++) {
        final phase = ((t * (0.035 + i * 0.012) * (1 + charge * 3) * (i.isOdd ? -1 : 1)) + j / carriers) % 1.0;
        final head = metric.length * (phase < 0 ? phase + 1 : phase);
        final col = (i + j).isEven ? pal.volt : pal.ion;
        // trail
        const trail = 46.0;
        for (var s = 0; s < 10; s++) {
          final o = (head - trail * s / 10) % metric.length;
          final p = metric.getTangentForOffset(o < 0 ? o + metric.length : o)!.position;
          canvas.drawCircle(p, 2.6 * (1 - s / 10), Paint()..color = col.withValues(alpha: 0.5 * (1 - s / 10)));
        }
        final p = metric.getTangentForOffset(head)!.position;
        canvas.drawPath(hexPath(p, 6.5, rotation: math.pi / 6, corner: 1.5), Paint()..color = pal.bg);
        canvas.drawPath(hexPath(p, 5, rotation: math.pi / 6, corner: 1.2), Paint()..color = col);
      }
    }

    // the core itself
    final cc = c + lean * 4;
    final coreR = base * 0.26;
    canvas.drawPath(
        hexPath(cc, coreR, rotation: math.pi / 6, corner: coreR * 0.18),
        Paint()
          ..shader = ui.Gradient.linear(cc - Offset(coreR, coreR), cc + Offset(coreR, coreR), [
            pal.surface2,
            pal.surface,
          ]));
    canvas.drawPath(
        hexPath(cc, coreR, rotation: math.pi / 6, corner: coreR * 0.18),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = pal.volt.withValues(alpha: 0.7 + 0.3 * math.sin(t * 2)));
    // bolt
    final b = coreR * 0.5;
    final bolt = Path()
      ..moveTo(cc.dx + b * 0.15, cc.dy - b)
      ..lineTo(cc.dx - b * 0.55, cc.dy + b * 0.12)
      ..lineTo(cc.dx - b * 0.02, cc.dy + b * 0.12)
      ..lineTo(cc.dx - b * 0.2, cc.dy + b)
      ..lineTo(cc.dx + b * 0.55, cc.dy - b * 0.18)
      ..lineTo(cc.dx + b * 0.02, cc.dy - b * 0.18)
      ..close();
    canvas.drawPath(bolt, Paint()..color = pal.volt);
  }

  @override
  bool shouldRepaint(_CorePainter old) => true;
}
