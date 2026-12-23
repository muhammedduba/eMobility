import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:emob_core/emob_core.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/press.dart';
import '../../../core/motion/rolling_number.dart';
import '../../../core/motion/springs.dart';
import '../../../core/widgets/hex.dart';
import '../../../core/widgets/kit.dart';

/// Ten tiny hex cells, one per battery cell, filled by their voltage.
class BatteryStrip extends StatelessWidget {
  const BatteryStrip({super.key, required this.frame, this.onTap});
  final ScooterFrame frame;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final pct = frame.batteryPercentage;
    final color = pal.battery(pct);
    return Pressable(
      onTap: onTap,
      child: Panel(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: Row(children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              RollingText('$pct', style: T.number(pal.text, size: 30, w: FontWeight.w700)),
              Padding(padding: const EdgeInsets.only(bottom: 4, left: 2), child: Text('%', style: T.label(pal.textDim))),
            ]),
            const SizedBox(height: 4),
            Text('range_km'.tr(args: [(frame.predictedMileage / 1000).toStringAsFixed(1)]), style: T.label(pal.textDim)),
          ]),
          const SizedBox(width: 16),
          Expanded(
            child: SizedBox(
              height: 46,
              child: SpringValue(
                value: pct.toDouble(),
                builder: (_, v, _) => CustomPaint(painter: _CellsPainter(frame.cellVolts, color, pal)),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Icon(Icons.chevron_right_rounded, color: pal.textFaint),
        ]),
      ),
    );
  }
}

class _CellsPainter extends CustomPainter {
  _CellsPainter(this.volts, this.color, this.pal);
  final List<double> volts;
  final Color color;
  final Palette pal;

  @override
  void paint(Canvas canvas, Size size) {
    // two staggered rows of five
    final r = math.min(size.width / 11.2, size.height / 3.6);
    final w = r * 2.05;
    for (var i = 0; i < 10; i++) {
      final row = i ~/ 5, col = i % 5;
      final c = Offset(r + col * w + (row == 1 ? w / 2 : 0), r * 0.95 + row * r * 1.7);
      final level = ((volts[i] - 3.0) / 1.2).clamp(0.0, 1.0);
      final path = hexPath(c, r * 0.92, rotation: math.pi / 6, corner: 2.5);
      canvas.drawPath(path, Paint()..color = pal.surface2);
      canvas.save();
      canvas.clipPath(path);
      final top = c.dy + r - 2 * r * level;
      canvas.drawRect(Rect.fromLTRB(c.dx - r, top, c.dx + r, c.dy + r), Paint()..color = color.withValues(alpha: 0.9));
      canvas.restore();
      canvas.drawPath(path, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = pal.line);
    }
  }

  @override
  bool shouldRepaint(_CellsPainter old) => true;
}

/// Eco / Normal / Sport, with a highlight that slides on a spring and a hex
/// glyph whose corners get sharper the faster the mode.
class ModeSwitch extends StatelessWidget {
  const ModeSwitch({super.key, required this.mode, required this.onChanged});
  final int mode;
  final ValueChanged<int> onChanged;

  static const order = [ScooterFrame.modeEco, ScooterFrame.modeNormal, ScooterFrame.modeSport];

  static String label(int mode) => switch (mode) {
        ScooterFrame.modeEco => 'mode_eco'.tr(),
        ScooterFrame.modeSport => 'mode_sport'.tr(),
        _ => 'mode_normal'.tr(),
      };

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final idx = math.max(0, order.indexOf(mode));
    return Container(
      height: 54,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: pal.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: pal.line),
      ),
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth / 3;
        return Stack(children: [
          SpringValue(
            value: idx.toDouble(),
            spring: EmoSprings.bouncy,
            builder: (_, v, _) => PositionedDirectional(
              start: v * w,
              top: 0,
              bottom: 0,
              width: w,
              child: DecoratedBox(
                decoration: BoxDecoration(color: pal.volt, borderRadius: BorderRadius.circular(16)),
              ),
            ),
          ),
          Row(children: [
            for (final m in order)
              Expanded(
                child: Pressable(
                  onTap: () => onChanged(m),
                  scale: 0.92,
                  child: Center(
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      CustomPaint(
                        size: const Size(14, 14),
                        painter: _ModeGlyph(m, m == mode ? pal.onVolt : pal.textDim),
                      ),
                      const SizedBox(width: 6),
                      AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 200),
                        style: T.label(m == mode ? pal.onVolt : pal.textDim, size: 13),
                        child: Text(label(m)),
                      ),
                    ]),
                  ),
                ),
              ),
          ]),
        ]);
      }),
    );
  }
}

class _ModeGlyph extends CustomPainter {
  _ModeGlyph(this.mode, this.color);
  final int mode;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final corner = switch (mode) { ScooterFrame.modeEco => 4.5, ScooterFrame.modeSport => 0.0, _ => 2.0 };
    canvas.drawPath(hexPath(size.center(Offset.zero), size.width / 2, rotation: math.pi / 6, corner: corner),
        Paint()
          ..style = mode == ScooterFrame.modeSport ? PaintingStyle.fill : PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = color);
  }

  @override
  bool shouldRepaint(_ModeGlyph old) => old.color != color;
}

/// A square control with an icon that glows when [active].
class ControlTile extends StatelessWidget {
  const ControlTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.active = false,
    this.activeColor,
    this.painter,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool active;
  final Color? activeColor;
  final CustomPainter? painter;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final c = activeColor ?? pal.volt;
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        height: 96,
        decoration: BoxDecoration(
          color: active ? c.withValues(alpha: pal.isDark ? 0.14 : 0.22) : pal.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: active ? c.withValues(alpha: 0.7) : pal.line),
          boxShadow: [if (active) BoxShadow(color: c.withValues(alpha: 0.25), blurRadius: 22, spreadRadius: -6)],
        ),
        child: Stack(children: [
          if (painter != null) Positioned.fill(child: CustomPaint(painter: painter)),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon, color: active ? (pal.isDark ? c : pal.text) : pal.textDim, size: 24),
              const Spacer(),
              Text(label, style: T.label(active ? pal.text : pal.textDim, size: 12.5), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
        ]),
      ),
    );
  }
}

/// A beam of light fanning out of the headlight tile when it is on.
class BeamPainter extends CustomPainter {
  BeamPainter(this.on, this.color);
  final double on;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (on <= 0) return;
    final o = Offset(30, 26);
    final path = Path()
      ..moveTo(o.dx, o.dy - 4)
      ..lineTo(size.width, o.dy - 28 * on)
      ..lineTo(size.width, o.dy + 34 * on)
      ..lineTo(o.dx, o.dy + 4)
      ..close();
    canvas.drawPath(path, Paint()
      ..shader = LinearGradient(colors: [color.withValues(alpha: 0.45 * on), color.withValues(alpha: 0)])
          .createShader(Rect.fromLTWH(o.dx, 0, size.width - o.dx, size.height)));
  }

  @override
  bool shouldRepaint(BeamPainter old) => old.on != on;
}

/// A tile that leads to another page.
class FeatureTile extends StatelessWidget {
  const FeatureTile({super.key, required this.icon, required this.title, required this.subtitle, required this.onTap, this.color});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Pressable(
      onTap: onTap,
      child: Panel(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          HexBadge(icon: icon, color: color ?? pal.voltInk, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, style: T.heading(pal.text, size: 15), maxLines: 1, overflow: TextOverflow.ellipsis),
              const SizedBox(height: 2),
              Text(subtitle, style: T.label(pal.textDim), maxLines: 1, overflow: TextOverflow.ellipsis),
            ]),
          ),
        ]),
      ),
    );
  }
}
