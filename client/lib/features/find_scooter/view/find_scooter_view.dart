import 'dart:async';
import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/provider/ble_provider.dart';
import '../../../core/design/palette.dart';
import '../../../core/widgets/hex.dart';
import '../../../core/widgets/kit.dart';

/// Hex radar with the scooter as a blip; Ring makes it beep and blink, and
/// the radar answers with sound rings when the scooter confirms.
class FindScooterView extends StatefulWidget {
  const FindScooterView({super.key});

  @override
  State<FindScooterView> createState() => _FindScooterViewState();
}

class _FindScooterViewState extends State<FindScooterView> with TickerProviderStateMixin {
  late final AnimationController _sweep = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
  late final AnimationController _ring = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  StreamSubscription? _sub;
  int _ringsLeft = 0;
  int _rssi = -62;
  Timer? _rssiTimer;

  @override
  void initState() {
    super.initState();
    final ble = context.read<BleProvider>();
    _sub = ble.events.listen((e) {
      if (e['name'] == 'ring') _startRings((e['seconds'] as num?)?.toInt() ?? 6);
    });
    final rnd = math.Random();
    _rssiTimer = Timer.periodic(const Duration(milliseconds: 900), (_) {
      if (mounted) setState(() => _rssi = (-58 - rnd.nextInt(14)));
    });
  }

  void _startRings(int seconds) {
    _ringsLeft = seconds;
    HapticFeedback.heavyImpact();
    _loop();
  }

  Future<void> _loop() async {
    while (_ringsLeft > 0 && mounted) {
      await _ring.forward(from: 0);
      _ringsLeft--;
      if (_ringsLeft > 0) HapticFeedback.lightImpact();
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    _rssiTimer?.cancel();
    _sweep.dispose();
    _ring.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final ble = context.watch<BleProvider>();
    final strength = ((_rssi + 100) / 60).clamp(0.0, 1.0);
    final approxM = math.pow(10, (-59 - _rssi) / 20).toDouble();
    return AppPage(
      title: 'find_scooter'.tr(),
      subtitle: 'find_scooter_subtitle'.tr(),
      bottom: VoltButton(
        label: 'ring_scooter'.tr(),
        icon: Icons.notifications_active_rounded,
        onTap: ble.isReady ? ble.ring : null,
      ),
      children: [
        const SizedBox(height: 12),
        AspectRatio(
          aspectRatio: 1,
          child: AnimatedBuilder(
            animation: Listenable.merge([_sweep, _ring]),
            builder: (_, _) => CustomPaint(painter: _RadarPainter(_sweep.value, _ring.value, _ringsLeft > 0, strength, pal)),
          ),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: StatTile(label: 'signal'.tr(), value: '$_rssi', unit: 'dBm', icon: Icons.network_cell_rounded)),
          const SizedBox(width: 10),
          Expanded(child: StatTile(label: 'about'.tr(), value: approxM.toStringAsFixed(1), unit: 'm', icon: Icons.near_me_outlined)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: GhostButton(
              label: 'flash_lights'.tr(),
              icon: Icons.flashlight_on_outlined,
              onTap: ble.isReady
                  ? () async {
                      for (var i = 0; i < 4; i++) {
                        await ble.toggleLight();
                        await Future.delayed(const Duration(milliseconds: 350));
                      }
                    }
                  : null,
            ),
          ),
        ]),
      ],
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter(this.sweep, this.ring, this.ringing, this.strength, this.pal);
  final double sweep;
  final double ring;
  final bool ringing;
  final double strength;
  final Palette pal;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final R = size.width / 2 - 8;
    for (var k = 1; k <= 4; k++) {
      canvas.drawPath(hexPath(c, R * k / 4, rotation: math.pi / 6, corner: 8), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = pal.line);
    }
    // sweep wedge
    final a = sweep * 2 * math.pi;
    canvas.drawArc(Rect.fromCircle(center: c, radius: R), a - 0.9, 0.9, true,
        Paint()
          ..shader = SweepGradient(
            startAngle: a - 0.9,
            endAngle: a,
            colors: [pal.volt.withValues(alpha: 0), pal.volt.withValues(alpha: 0.28)],
          ).createShader(Rect.fromCircle(center: c, radius: R)));
    // blip: the closer, the nearer the centre
    final blipA = -math.pi / 3;
    final blip = c + Offset.fromDirection(blipA, R * (1 - strength) * 0.9 + 18);
    final since = ((a - (blipA + 2 * math.pi)) % (2 * math.pi)) / (2 * math.pi);
    final glow = (1 - since).clamp(0.0, 1.0);
    canvas.drawCircle(blip, 10 + 6 * glow, Paint()..color = pal.volt.withValues(alpha: 0.25 * glow));
    canvas.drawPath(hexPath(blip, 8, rotation: math.pi / 6, corner: 2), Paint()..color = pal.volt);
    // sound rings when ringing
    if (ringing) {
      for (var k = 0; k < 3; k++) {
        final t = (ring + k / 3) % 1;
        canvas.drawPath(hexPath(blip, 12 + t * 70, rotation: math.pi / 6, corner: 6), Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = pal.ion.withValues(alpha: 0.8 * (1 - t)));
      }
    }
    canvas.drawCircle(c, 6, Paint()..color = pal.text);
  }

  @override
  bool shouldRepaint(_RadarPainter old) => true;
}
