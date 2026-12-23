import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:emob_core/emob_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/provider/ble_provider.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/springs.dart';
import '../../../core/widgets/kit.dart';

/// Live state of the scooter: lean and pitch drawn as a scooter on a
/// horizon, temperatures as charge columns, and the electrical readings.
class RideStatusView extends StatelessWidget {
  const RideStatusView({super.key});

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final f = context.watch<BleProvider>().frame ?? ScooterFrame();
    return AppPage(
      title: 'ride_status'.tr(),
      subtitle: 'ride_status_subtitle'.tr(),
      children: [
        const SizedBox(height: 12),
        Panel(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
          child: Column(children: [
            Row(children: [
              Expanded(child: Text('scooter_angle'.tr(), style: T.heading(pal.text))),
              Text('${'roll'.tr()} ${f.roll.toStringAsFixed(1)}°   ${'pitch'.tr()} ${f.pitch.toStringAsFixed(1)}°',
                  style: T.number(pal.textDim, size: 12)),
            ]),
            const SizedBox(height: 8),
            SizedBox(
              height: 170,
              child: Row(children: [
                Expanded(
                  child: SpringValue(
                    value: f.roll,
                    builder: (_, v, _) => CustomPaint(painter: _FrontTilt(v, pal), child: const SizedBox.expand()),
                  ),
                ),
                Container(width: 1, color: pal.line, margin: const EdgeInsets.symmetric(vertical: 10)),
                Expanded(
                  child: SpringValue(
                    value: f.pitch,
                    builder: (_, v, _) => CustomPaint(painter: _SideTilt(v, f.currentSpeed, pal), child: const SizedBox.expand()),
                  ),
                ),
              ]),
            ),
            Row(children: [
              Expanded(child: Center(child: Text('front_view'.tr(), style: T.tag(pal.textFaint)))),
              Expanded(child: Center(child: Text('side_view'.tr(), style: T.tag(pal.textFaint)))),
            ]),
          ]),
        ),
        SectionLabel('temperatures'.tr()),
        Panel(
          child: SizedBox(
            height: 180,
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              _Thermo(label: 'body_temp'.tr(), value: f.bodyTemp),
              _Thermo(label: 'mos_temp'.tr(), value: f.mosTemp),
              _Thermo(label: 'battery_s1'.tr(), value: f.batteryTempS1),
              _Thermo(label: 'battery_s2'.tr(), value: f.batteryTempS2),
            ]),
          ),
        ),
        SectionLabel('electrical'.tr()),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.9,
          children: [
            StatTile(label: 'driver_volt'.tr(), value: f.driverVolt.toStringAsFixed(1), unit: 'V', icon: Icons.electric_bolt_rounded),
            StatTile(label: 'motor_current'.tr(), value: f.motorCurrent.toStringAsFixed(1), unit: 'A', icon: Icons.cyclone_rounded),
            StatTile(label: 'power'.tr(), value: '${f.scooterPower}', unit: 'W', icon: Icons.power_rounded, color: f.scooterPower < 0 ? pal.mint : null),
            StatTile(label: 'brake'.tr(), value: f.isBraking ? 'on'.tr() : 'off'.tr(), icon: Icons.front_hand_outlined, color: f.isBraking ? pal.coral : null),
            StatTile(label: 'current_speed'.tr(), value: f.currentSpeed.toStringAsFixed(1), unit: 'km_per_hour'.tr(), icon: Icons.speed_rounded),
            StatTile(label: 'full_speed'.tr(), value: f.fullSpeed.toStringAsFixed(0), unit: 'km_per_hour'.tr(), icon: Icons.keyboard_double_arrow_up_rounded),
          ],
        ),
        SectionLabel('odometer'.tr()),
        Panel(
          child: Column(children: [
            _Row('total_distance'.tr(), '${(f.totalRideMileage / 1000).toStringAsFixed(1)} ${'km'.tr()}'),
            _Row('total_ride_time'.tr(), '${(f.totalRideTime / 3600).toStringAsFixed(1)} h'),
            _Row('total_powered'.tr(), '${(f.totalRunTime / 3600).toStringAsFixed(1)} h'),
            _Row('since_power_on'.tr(), '${(f.runTime / 60).toStringAsFixed(0)} ${'minute'.tr()}', last: true),
          ]),
        ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.k, this.v, {this.last = false});
  final String k;
  final String v;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(border: last ? null : Border(bottom: BorderSide(color: pal.line))),
      child: Row(children: [
        Expanded(child: Text(k, style: T.body(pal.textDim))),
        Text(v, style: T.number(pal.text, size: 15)),
      ]),
    );
  }
}

class _Thermo extends StatelessWidget {
  const _Thermo({required this.label, required this.value});
  final String label;
  final double value;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final t = ((value - 15) / 60).clamp(0.0, 1.0);
    final color = Color.lerp(Color.lerp(pal.ion, pal.volt, (t * 2).clamp(0, 1))!, pal.coral, ((t - 0.5) * 2).clamp(0, 1))!;
    return Expanded(
      child: Column(children: [
        Text(value.toStringAsFixed(0), style: T.number(pal.text, size: 18, w: FontWeight.w700)),
        Text('°C', style: T.label(pal.textDim, size: 10.5)),
        const SizedBox(height: 8),
        Expanded(
          child: SpringValue(
            value: t,
            builder: (_, v, _) => CustomPaint(painter: _ColumnPainter(v.clamp(0, 1), color, pal), child: const SizedBox(width: 26)),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: T.label(pal.textDim, size: 11), textAlign: TextAlign.center, maxLines: 2),
      ]),
    );
  }
}

class _ColumnPainter extends CustomPainter {
  _ColumnPainter(this.t, this.color, this.pal);
  final double t;
  final Color color;
  final Palette pal;

  @override
  void paint(Canvas canvas, Size size) {
    // a stack of small segments, like a charge meter
    const n = 12;
    final h = size.height / n;
    for (var i = 0; i < n; i++) {
      final y = size.height - (i + 1) * h;
      final on = (t * n - i).clamp(0.0, 1.0);
      final r = RRect.fromRectAndRadius(Rect.fromLTWH(0, y + 1.5, size.width, h - 3), const Radius.circular(3));
      canvas.drawRRect(r, Paint()..color = on > 0 ? color.withValues(alpha: 0.25 + 0.75 * on) : pal.surface2);
    }
  }

  @override
  bool shouldRepaint(_ColumnPainter old) => old.t != t || old.color != color;
}

/// Rider's view from the front: handlebar and stem leaning by roll.
class _FrontTilt extends CustomPainter {
  _FrontTilt(this.roll, this.pal);
  final double roll;
  final Palette pal;

  @override
  void paint(Canvas canvas, Size size) {
    final ground = Offset(size.width / 2, size.height * 0.86);
    final line = Paint()
      ..color = pal.line
      ..strokeWidth = 1;
    canvas.drawLine(Offset(10, ground.dy), Offset(size.width - 10, ground.dy), line);
    // arc of possible lean
    final arcR = size.height * 0.72;
    canvas.drawArc(Rect.fromCircle(center: ground, radius: arcR), -math.pi * 0.85, math.pi * 0.7, false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = pal.line);
    canvas.save();
    canvas.translate(ground.dx, ground.dy);
    canvas.rotate(roll * math.pi / 180);
    final stem = Paint()
      ..color = pal.text
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final h = size.height * 0.66;
    canvas.drawLine(Offset.zero, Offset(0, -h), stem);
    canvas.drawLine(Offset(-h * 0.36, -h), Offset(h * 0.36, -h), stem);
    // wheel
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(0, -6), width: 12, height: 22), const Radius.circular(6)),
        Paint()..color = pal.voltInk);
    // headlight
    canvas.drawCircle(Offset(0, -h * 0.82), 5, Paint()..color = pal.volt);
    canvas.restore();
    final a = c(ground, arcR, roll);
    canvas.drawCircle(a, 4, Paint()..color = pal.copper);
  }

  Offset c(Offset g, double r, double rollDeg) =>
      g + Offset.fromDirection(-math.pi / 2 + rollDeg * math.pi / 180, r);

  @override
  bool shouldRepaint(_FrontTilt old) => old.roll != roll;
}

/// Side silhouette tipping with pitch, the road scrolling under it.
class _SideTilt extends CustomPainter {
  _SideTilt(this.pitch, this.speed, this.pal);
  final double pitch;
  final double speed;
  final Palette pal;

  @override
  void paint(Canvas canvas, Size size) {
    final ground = Offset(size.width / 2, size.height * 0.82);
    canvas.save();
    canvas.translate(ground.dx, ground.dy);
    canvas.rotate(-pitch * math.pi / 180 * 2);
    final w = size.width * 0.62;
    final road = Paint()
      ..color = pal.line
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(-size.width * 0.48, 10), Offset(size.width * 0.48, 10), road);
    final wheel = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = pal.text;
    canvas.drawCircle(Offset(-w / 2, 0), 10, wheel);
    canvas.drawCircle(Offset(w / 2, 0), 10, wheel);
    final body = Paint()
      ..color = pal.text
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(-w / 2, -4), Offset(w / 2 - 14, -4), body);
    canvas.drawLine(Offset(w / 2 - 8, -4), Offset(w / 2 - 22, -size.height * 0.6), body);
    canvas.drawLine(Offset(w / 2 - 22, -size.height * 0.6), Offset(w / 2 - 40, -size.height * 0.6), body);
    // deck glow by speed
    canvas.drawLine(Offset(-w / 2 + 8, -9), Offset(w / 2 - 22, -9),
        Paint()
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = pal.volt.withValues(alpha: 0.3 + (speed / 25).clamp(0, 0.7)));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SideTilt old) => old.pitch != pitch || old.speed != speed;
}
