import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:emob_core/emob_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/provider/ble_provider.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/rolling_number.dart';
import '../../../core/widgets/hex.dart';
import '../../../core/widgets/kit.dart';

/// The pack as a honeycomb: each of the ten cells is a hex filled with
/// charge that sloshes gently, the weakest cell is called out, and current
/// visibly flows in or out.
class BatteryView extends StatefulWidget {
  const BatteryView({super.key});

  @override
  State<BatteryView> createState() => _BatteryViewState();
}

class _BatteryViewState extends State<BatteryView> with SingleTickerProviderStateMixin {
  late final AnimationController _wave =
      AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
  int? _selected;

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final f = context.watch<BleProvider>().frame ?? ScooterFrame();
    final volts = f.cellVolts;
    final minV = volts.reduce(math.min);
    final maxV = volts.reduce(math.max);
    final weakest = volts.indexOf(minV);
    final imbalance = maxV - minV;
    final color = pal.battery(f.batteryPercentage);
    final charging = f.batteryCurrent < -0.1;

    return AppPage(
      title: 'battery'.tr(),
      subtitle: 'battery_subtitle'.tr(),
      children: [
        const SizedBox(height: 6),
        Panel(
          glow: color,
          child: Column(children: [
            Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              RollingText('${f.batteryPercentage}', style: T.display(pal.text, size: 64)),
              Padding(
                padding: const EdgeInsets.only(bottom: 8, left: 4),
                child: Text('%', style: T.title(pal.textDim, size: 22)),
              ),
              const Spacer(),
              Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text('${f.batteryVolt.toStringAsFixed(2)} V', style: T.number(pal.text, size: 18, w: FontWeight.w700)),
                const SizedBox(height: 4),
                Text('range_km'.tr(args: [(f.predictedMileage / 1000).toStringAsFixed(1)]), style: T.label(pal.textDim)),
              ]),
            ]),
            const SizedBox(height: 14),
            SizedBox(
              height: 300,
              child: LayoutBuilder(builder: (context, box) {
                return GestureDetector(
                  onTapDown: (d) {
                    final hit = _CombPainter.hitCell(d.localPosition, box.biggest);
                    setState(() => _selected = hit == _selected ? null : hit);
                  },
                  child: AnimatedBuilder(
                    animation: _wave,
                    builder: (_, _) => CustomPaint(
                      size: box.biggest,
                      painter: _CombPainter(volts, _wave.value, color, pal, weakest, _selected, charging),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 8),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: Text(
                key: ValueKey(_selected),
                _selected == null
                    ? 'tap_a_cell'.tr()
                    : 'cell_detail'.tr(args: ['${_selected! + 1}', volts[_selected!].toStringAsFixed(3)]),
                style: T.body(pal.textDim, size: 13),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        _FlowBar(current: f.batteryCurrent, pal: pal),
        if (imbalance > 0.035) ...[
          const SizedBox(height: 12),
          Panel(
            color: pal.copper.withValues(alpha: 0.1),
            border: pal.copper.withValues(alpha: 0.5),
            child: Row(children: [
              Icon(Icons.balance_rounded, color: pal.copper),
              const SizedBox(width: 12),
              Expanded(
                  child: Text('cell_imbalance'.tr(args: ['${weakest + 1}', (imbalance * 1000).toStringAsFixed(0)]),
                      style: T.body(pal.text, size: 13.5))),
            ]),
          ),
        ],
        SectionLabel('pack_health'.tr()),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.9,
          children: [
            StatTile(label: 'health'.tr(), value: '${f.batteryHealth}', unit: '%', icon: Icons.favorite_border_rounded, color: f.batteryHealth > 85 ? pal.mint : pal.copper),
            StatTile(label: 'cycles'.tr(), value: '${f.batteryCycleTimes}', icon: Icons.loop_rounded),
            StatTile(label: 'remaining'.tr(), value: '${f.remainingCapacity}', unit: 'mAh', icon: Icons.battery_5_bar_rounded),
            StatTile(label: 'design_capacity'.tr(), value: '${f.totalBatteryCapacity}', unit: 'mAh', icon: Icons.battery_full_rounded),
            StatTile(label: 'charge_times'.tr(), value: '${f.batteryChargeTimes}', icon: Icons.power_rounded),
            StatTile(label: 'drained_this_ride'.tr(), value: f.calculatedDrainCapacity.toStringAsFixed(0), unit: 'mAh', icon: Icons.south_east_rounded),
            StatTile(label: 'temp_s1'.tr(), value: f.batteryTempS1.toStringAsFixed(1), unit: '°C', icon: Icons.thermostat_rounded),
            StatTile(label: 'temp_s2'.tr(), value: f.batteryTempS2.toStringAsFixed(1), unit: '°C', icon: Icons.thermostat_rounded),
          ],
        ),
        const SizedBox(height: 10),
        Panel(
          child: Row(children: [
            Expanded(child: Text('protection_events'.tr(), style: T.body(pal.textDim))),
            Text('${'over_discharge'.tr()} ${f.overDischargeTimes} · ${'overcharge'.tr()} ${f.overflowingTimes}',
                style: T.number(pal.text, size: 13)),
          ]),
        ),
      ],
    );
  }
}

class _CombPainter extends CustomPainter {
  _CombPainter(this.volts, this.wave, this.color, this.pal, this.weakest, this.selected, this.charging);
  final List<double> volts;
  final double wave;
  final Color color;
  final Palette pal;
  final int weakest;
  final int? selected;
  final bool charging;

  /// 3-4-3 honeycomb layout.
  static List<Offset> centres(Size size) {
    final r = math.min(size.width / 7.4, size.height / 5.6);
    final w = r * math.sqrt(3) * 1.04;
    final h = r * 1.5 * 1.04;
    final c = size.center(Offset.zero);
    final out = <Offset>[];
    for (final (row, count) in [(-1, 3), (0, 4), (1, 3)]) {
      for (var i = 0; i < count; i++) {
        out.add(c + Offset((i - (count - 1) / 2) * w, row * h));
      }
    }
    return out;
  }

  static double radius(Size size) => math.min(size.width / 7.4, size.height / 5.6);

  static int? hitCell(Offset p, Size size) {
    final cs = centres(size);
    final r = radius(size);
    for (var i = 0; i < cs.length; i++) {
      if ((cs[i] - p).distance < r * 0.9) return i;
    }
    return null;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cs = centres(size);
    final r = radius(size);
    for (var i = 0; i < 10; i++) {
      final c = cs[i];
      final level = ((volts[i] - 3.0) / 1.2).clamp(0.0, 1.0);
      final isSel = selected == i;
      final path = hexPath(c, r * (isSel ? 0.98 : 0.92), rotation: math.pi / 6, corner: r * 0.12);
      canvas.drawPath(path, Paint()..color = pal.surface2);
      canvas.save();
      canvas.clipPath(path);
      // liquid with a moving surface wave
      final top = c.dy + r - 2 * r * level;
      final liquid = Path()..moveTo(c.dx - r, c.dy + r);
      for (var x = -r; x <= r; x += 4) {
        final y = top + math.sin((x / r * 2.2) + wave * 2 * math.pi + i) * r * 0.05 * (charging ? 1.6 : 1);
        liquid.lineTo(c.dx + x, y);
      }
      liquid
        ..lineTo(c.dx + r, c.dy + r)
        ..close();
      final cellColor = i == weakest && volts[i] < volts.reduce((a, b) => a + b) / 10 - 0.02 ? pal.copper : color;
      canvas.drawPath(
          liquid,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [cellColor, cellColor.withValues(alpha: 0.55)],
            ).createShader(Rect.fromCircle(center: c, radius: r)));
      // bubbles while charging
      if (charging) {
        for (var b = 0; b < 3; b++) {
          final t = (wave * 1.5 + b / 3 + i * 0.13) % 1;
          final y = c.dy + r - t * 2 * r * level;
          canvas.drawCircle(Offset(c.dx + (b - 1) * r * 0.35, y), 2, Paint()..color = pal.onVolt.withValues(alpha: 0.35 * (1 - t)));
        }
      }
      canvas.restore();
      canvas.drawPath(path, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isSel ? 2 : 1
        ..color = isSel ? pal.text : pal.line);
      final tp = TextPainter(
        text: TextSpan(children: [
          TextSpan(text: volts[i].toStringAsFixed(2), style: T.number(level > 0.55 ? pal.onVolt : pal.text, size: r * 0.3, w: FontWeight.w700)),
          TextSpan(text: '\n${i + 1}', style: T.tag(level > 0.55 ? pal.onVolt.withValues(alpha: 0.7) : pal.textDim, size: r * 0.2)),
        ]),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
    }
  }

  @override
  bool shouldRepaint(_CombPainter old) => true;
}

class _FlowBar extends StatefulWidget {
  const _FlowBar({required this.current, required this.pal});
  final double current;
  final Palette pal;

  @override
  State<_FlowBar> createState() => _FlowBarState();
}

class _FlowBarState extends State<_FlowBar> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = widget.pal;
    final i = widget.current;
    final charging = i < -0.1;
    final idle = i.abs() <= 0.1;
    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(children: [
        HexBadge(icon: charging ? Icons.bolt_rounded : Icons.electric_scooter_rounded, color: charging ? pal.mint : pal.voltInk, size: 36),
        const SizedBox(width: 12),
        Expanded(
          child: SizedBox(
            height: 22,
            child: AnimatedBuilder(
              animation: _c,
              builder: (_, _) => CustomPaint(painter: _FlowPainter(_c.value, i, pal)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${i.abs().toStringAsFixed(2)} A', style: T.number(pal.text, size: 15, w: FontWeight.w700)),
          Text(idle ? 'idle'.tr() : (charging ? 'charging'.tr() : 'discharging'.tr()), style: T.label(pal.textDim, size: 11)),
        ]),
      ]),
    );
  }
}

class _FlowPainter extends CustomPainter {
  _FlowPainter(this.t, this.current, this.pal);
  final double t;
  final double current;
  final Palette pal;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    canvas.drawLine(Offset(0, y), Offset(size.width, y), Paint()
      ..color = pal.line
      ..strokeWidth = 2);
    if (current.abs() < 0.1) return;
    final dir = current < 0 ? -1.0 : 1.0;
    final n = (3 + current.abs() * 0.8).clamp(3, 9).toInt();
    for (var k = 0; k < n; k++) {
      var p = (t * (0.6 + current.abs() / 8) + k / n) % 1;
      if (dir < 0) p = 1 - p;
      final x = p * size.width;
      canvas.drawCircle(Offset(x, y), 3, Paint()..color = (dir < 0 ? pal.mint : pal.volt));
    }
  }

  @override
  bool shouldRepaint(_FlowPainter old) => true;
}
