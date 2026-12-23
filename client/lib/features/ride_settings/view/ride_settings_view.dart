import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:emob_core/emob_core.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/provider/ble_provider.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/press.dart';
import '../../../core/motion/rolling_number.dart';
import '../../../core/motion/springs.dart';
import '../../../core/widgets/hex.dart';
import '../../../core/widgets/kit.dart';
import '../../home/widgets/cockpit_parts.dart';

/// Ride mode and speed limit, written to the scooter the way the original
/// settings screen did: the mode byte, then the limit byte.
class RideSettingsView extends StatefulWidget {
  const RideSettingsView({super.key});

  @override
  State<RideSettingsView> createState() => _RideSettingsViewState();
}

class _RideSettingsViewState extends State<RideSettingsView> {
  int? _mode;
  int? _limit;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final ble = context.watch<BleProvider>();
    final f = ble.frame ?? ScooterFrame();
    final mode = _mode ?? f.mode;
    final limit = _limit ?? f.speedLimit.round().clamp(ScooterCommand.minSpeedLimit, ScooterCommand.maxSpeedLimit);
    final dirty = mode != f.mode || limit != f.speedLimit.round();
    final rangeKm = (f.predictedMileage / 1000);

    return AppPage(
      title: 'ride_preferences'.tr(),
      subtitle: 'ride_preferences_subtitle'.tr(),
      bottom: VoltButton(
        label: dirty ? 'save'.tr() : 'saved_on_scooter'.tr(),
        icon: dirty ? Icons.upload_rounded : Icons.check_rounded,
        busy: _saving,
        onTap: dirty && ble.isReady
            ? () async {
                setState(() => _saving = true);
                await ble.setMode(mode);
                await Future.delayed(const Duration(milliseconds: 100));
                await ble.setSpeedLimit(limit);
                await Future.delayed(const Duration(milliseconds: 600));
                if (!mounted || !context.mounted) return;
                setState(() {
                  _saving = false;
                  _mode = null;
                  _limit = null;
                });
                showMessage(context, message: 'settings_written'.tr());
              }
            : null,
      ),
      children: [
        SectionLabel('mode'.tr()),
        for (final m in ModeSwitch.order)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ModeCard(
              mode: m,
              selected: m == mode,
              current: m == f.mode,
              rangeKm: _rangeFor(m, rangeKm, f.mode),
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _mode = m);
              },
            ),
          ),
        SectionLabel('speed_limit'.tr(),
            trailing: Text('${ScooterCommand.minSpeedLimit}–${ScooterCommand.maxSpeedLimit} ${'km_per_hour'.tr()}',
                style: T.tag(pal.textDim))),
        Panel(
          child: Column(children: [
            _LimitDial(
              value: limit,
              onChanged: (v) => setState(() => _limit = v),
            ),
            const SizedBox(height: 6),
            Text('speed_limit_hint'.tr(), style: T.body(pal.textDim, size: 13), textAlign: TextAlign.center),
          ]),
        ),
      ],
    );
  }

  /// Rough range for another mode, scaled by the energy use of each mode.
  double _rangeFor(int m, double rangeNow, int modeNow) {
    double whKm(int x) => switch (x) { ScooterFrame.modeEco => 9.0, ScooterFrame.modeSport => 14.0, _ => 11.0 };
    return rangeNow * whKm(modeNow) / whKm(m);
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({required this.mode, required this.selected, required this.current, required this.rangeKm, required this.onTap});
  final int mode;
  final bool selected;
  final bool current;
  final double rangeKm;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final (top, desc, icon) = switch (mode) {
      ScooterFrame.modeEco => (15, 'mode_eco_desc'.tr(), Icons.eco_outlined),
      ScooterFrame.modeSport => (25, 'mode_sport_desc'.tr(), Icons.local_fire_department_outlined),
      _ => (20, 'mode_normal_desc'.tr(), Icons.electric_scooter_outlined),
    };
    return Pressable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: selected ? pal.volt.withValues(alpha: pal.isDark ? 0.12 : 0.2) : pal.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: selected ? pal.voltInk : pal.line, width: selected ? 1.5 : 1),
        ),
        child: Row(children: [
          HexBadge(icon: icon, color: selected ? pal.onVolt : pal.textDim, fill: selected ? pal.volt : pal.surface2, size: 48),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(ModeSwitch.label(mode), style: T.heading(pal.text)),
                if (current) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(color: pal.surface2, borderRadius: BorderRadius.circular(8)),
                    child: Text('on_scooter'.tr(), style: T.tag(pal.textDim, size: 9.5)),
                  ),
                ],
              ]),
              const SizedBox(height: 3),
              Text(desc, style: T.body(pal.textDim, size: 13)),
            ]),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('$top', style: T.number(pal.text, size: 20, w: FontWeight.w700)),
            Text('km_per_hour'.tr(), style: T.label(pal.textDim, size: 10.5)),
            const SizedBox(height: 4),
            Text('≈ ${rangeKm.toStringAsFixed(1)} ${'km'.tr()}', style: T.label(pal.textDim, size: 10.5)),
          ]),
        ]),
      ),
    );
  }
}

/// A half-dial of hex ticks from 5 to 22 km/h; drag around it.
class _LimitDial extends StatelessWidget {
  const _LimitDial({required this.value, required this.onChanged});
  final int value;
  final ValueChanged<int> onChanged;

  static const min = ScooterCommand.minSpeedLimit;
  static const max = ScooterCommand.maxSpeedLimit;

  void _fromPosition(Offset p, Size size) {
    final c = Offset(size.width / 2, size.height * 0.92);
    final v = p - c;
    var a = math.atan2(v.dy, v.dx); // -pi..0 on the upper half
    if (a > 0) a = a > math.pi / 2 ? -math.pi : 0;
    final t = ((a + math.pi) / math.pi).clamp(0.0, 1.0);
    final n = (min + t * (max - min)).round();
    if (n != value) {
      HapticFeedback.selectionClick();
      onChanged(n);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return LayoutBuilder(builder: (context, box) {
      final size = Size(box.maxWidth, box.maxWidth * 0.58);
      return GestureDetector(
        onPanDown: (d) => _fromPosition(d.localPosition, size),
        onPanUpdate: (d) => _fromPosition(d.localPosition, size),
        child: SizedBox.fromSize(
          size: size,
          child: SpringValue(
            value: value.toDouble(),
            spring: EmoSprings.snappy,
            builder: (_, v, _) => Stack(children: [
              Positioned.fill(child: CustomPaint(painter: _DialPainter(v, pal))),
              Align(
                alignment: const Alignment(0, 0.72),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  RollingText('$value', style: T.display(pal.text, size: 54)),
                  Text('km_per_hour'.tr(), style: T.label(pal.textDim)),
                ]),
              ),
            ]),
          ),
        ),
      );
    });
  }
}

class _DialPainter extends CustomPainter {
  _DialPainter(this.v, this.pal);
  final double v;
  final Palette pal;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height * 0.92);
    final R = math.min(size.width / 2 - 18, size.height * 0.86);
    const n = _LimitDial.max - _LimitDial.min;
    for (var i = 0; i <= n; i++) {
      final t = i / n;
      final a = math.pi + t * math.pi;
      final p = c + Offset.fromDirection(a, R);
      final on = (_LimitDial.min + i) <= v + 0.01;
      final big = (_LimitDial.min + i) % 5 == 0;
      final col = Color.lerp(pal.ion, pal.volt, t)!;
      canvas.drawPath(hexPath(p, big ? 9 : 6.5, rotation: a, corner: 1.5),
          Paint()..color = on ? col : pal.line);
      if (big) {
        final tp = TextPainter(
            text: TextSpan(text: '${_LimitDial.min + i}', style: T.tag(pal.textDim, size: 10)),
            textDirection: TextDirection.ltr)
          ..layout();
        tp.paint(canvas, c + Offset.fromDirection(a, R - 26) - Offset(tp.width / 2, tp.height / 2));
      }
    }
    // needle
    final t = ((v - _LimitDial.min) / n).clamp(0.0, 1.0);
    final a = math.pi + t * math.pi;
    canvas.drawLine(c + Offset.fromDirection(a, R * 0.52), c + Offset.fromDirection(a, R - 16),
        Paint()
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = pal.voltInk);
  }

  @override
  bool shouldRepaint(_DialPainter old) => old.v != v;
}
