import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_settings.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/springs.dart';
import '../../../core/widgets/hex.dart';
import '../../../core/widgets/kit.dart';
import '../../home/repositories/main_services.dart';
import '../../resources/routes_manager.dart';

/// Seven cells fly together into the Hexabitz honeycomb, charge up one by one
/// and fire current out along three traces; then the app decides where to go.
class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2300));

  @override
  void initState() {
    super.initState();
    Future.wait([_c.forward().orCancel.catchError((_) {}), _decide()]).then((r) {
      if (!mounted) return;
      final route = r[1] as String;
      Navigator.of(context).pushReplacementNamed(route);
    });
  }

  Future<String> _decide() async {
    if (!AppSettings.isSignedIn) return Routes.qrViewRoute;
    // a ride still open on the server: pair again and carry on
    final r = await MainServices.activeSession();
    final d = r.responseData?.data;
    if (r.hasError) {
      if (r.error?.code == 401) AppSettings.clearSession();
      return Routes.qrViewRoute;
    }
    if (d is Map<String, dynamic> && d['active'] == true && AppSettings.mac != null) {
      AppSettings.sessionId = (d['id'] as num).toInt();
      AppSettings.scooterId = (d['scooterId'] as num).toInt();
      return Routes.pairingRoute;
    }
    return Routes.qrViewRoute;
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Scaffold(
      backgroundColor: pal.bg,
      body: Stack(children: [
        Positioned.fill(
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, _) => Opacity(
                opacity: Curves.easeOut.transform((_c.value * 2).clamp(0, 1)),
                child: const CircuitBackdrop(animate: false)),
          ),
        ),
        Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            SizedBox(
              width: 220,
              height: 220,
              child: AnimatedBuilder(
                animation: _c,
                builder: (_, _) => CustomPaint(painter: _MarkPainter(_c.value, pal)),
              ),
            ),
            const SizedBox(height: 26),
            AnimatedBuilder(
              animation: _c,
              builder: (_, _) {
                final t = EmoSprings.outSoft.transform(((_c.value - 0.45) / 0.4).clamp(0, 1));
                return Opacity(
                  opacity: t,
                  child: Transform.translate(
                    offset: Offset(0, 18 * (1 - t)),
                    child: Column(children: [
                      Text('hexabitz', style: T.title(pal.text, size: 34).copyWith(letterSpacing: -1)),
                      const SizedBox(height: 6),
                      Text('splash_tagline'.tr().toUpperCase(), style: T.tag(pal.voltInk, size: 11.5)),
                    ]),
                  ),
                );
              },
            ),
          ]),
        ),
      ]),
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.t, this.pal);
  final double t;
  final Palette pal;

  static final _scatter = [
    const Offset(-150, -260),
    const Offset(240, -120),
    const Offset(220, 260),
    const Offset(-40, 320),
    const Offset(-260, 180),
    const Offset(-230, -90),
    const Offset(10, -330),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    const r = 30.0;
    final cells = [
      Offset.zero,
      for (var i = 0; i < 6; i++) Offset.fromDirection(math.pi / 6 + i * math.pi / 3, r * math.sqrt(3) * 1.04),
    ];
    // traces fire after the cells charge
    final fire = ((t - 0.62) / 0.3).clamp(0.0, 1.0);
    if (fire > 0) {
      final p = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round;
      for (var k = 0; k < 3; k++) {
        final dir = -math.pi / 2 + k * 2 * math.pi / 3;
        final start = c + Offset.fromDirection(dir, r * 2.9);
        final mid = start + Offset.fromDirection(dir, 34);
        final end = mid + Offset.fromDirection(dir + 0.78, 40);
        final path = Path()
          ..moveTo(start.dx, start.dy)
          ..lineTo(mid.dx, mid.dy)
          ..lineTo(end.dx, end.dy);
        final m = path.computeMetrics().first;
        final drawn = m.extractPath(0, m.length * EmoSprings.outSoft.transform(fire));
        p.color = (k == 1 ? pal.ion : pal.volt).withValues(alpha: 0.9);
        canvas.drawPath(drawn, p);
        final tip = m.getTangentForOffset(m.length * EmoSprings.outSoft.transform(fire))?.position;
        if (tip != null) {
          canvas.drawCircle(tip, 3.5, Paint()..color = p.color);
          canvas.drawCircle(
              tip,
              10,
              Paint()
                ..color = p.color.withValues(alpha: 0.25)
                ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
        }
      }
    }
    for (var i = 0; i < cells.length; i++) {
      // fly in
      final fly = EmoSprings.outSoft.transform(((t - i * 0.035) / 0.42).clamp(0.0, 1.0));
      final pos = c + Offset.lerp(_scatter[i], cells[i], fly)!;
      final rot = (1 - fly) * (i.isEven ? 1.4 : -1.2);
      // charge: outer cells first, the centre last
      final order = i == 0 ? 6 : i - 1;
      final charge = Curves.easeOutCubic.transform(((t - 0.36 - order * 0.035) / 0.2).clamp(0.0, 1.0));
      final path = hexPath(pos, r * (0.6 + 0.4 * fly), rotation: math.pi / 6 + rot, corner: 6);
      final color = i == 0 ? pal.volt : (i.isOdd ? pal.volt : pal.ion);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = Color.lerp(pal.line, color, fly)!.withValues(alpha: 0.4 + 0.6 * fly),
      );
      if (charge > 0) {
        canvas.drawPath(path, Paint()..color = color.withValues(alpha: (i == 0 ? 1.0 : 0.22) * charge));
        if (i == 0) {
          canvas.drawPath(
              path,
              Paint()
                ..color = pal.volt.withValues(alpha: 0.45 * charge)
                ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16));
        }
      }
    }
    // bolt in the centre cell
    final bolt = ((t - 0.58) / 0.2).clamp(0.0, 1.0);
    if (bolt > 0) {
      final s = 13.0 * EmoSprings.outSoft.transform(bolt);
      final b = Path()
        ..moveTo(c.dx + s * 0.2, c.dy - s * 1.1)
        ..lineTo(c.dx - s * 0.55, c.dy + s * 0.15)
        ..lineTo(c.dx - s * 0.02, c.dy + s * 0.15)
        ..lineTo(c.dx - s * 0.22, c.dy + s * 1.1)
        ..lineTo(c.dx + s * 0.58, c.dy - s * 0.2)
        ..lineTo(c.dx + s * 0.05, c.dy - s * 0.2)
        ..close();
      canvas.drawPath(b, Paint()..color = pal.onVolt);
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.t != t;
}
