import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:emob_core/emob_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/app/app_preferences.dart';
import '../../../core/app/app_settings.dart';
import '../../../core/app/di.dart';
import '../../../core/data/provider/ble_provider.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/springs.dart';
import '../../../core/widgets/hex.dart';
import '../../../core/widgets/kit.dart';
import '../../resources/routes_manager.dart';

/// The BLE handshake, step by step: packets visibly travel between the
/// phone and the scooter along a circuit trace while each step checks off.
class PairingView extends StatefulWidget {
  const PairingView({super.key});

  @override
  State<PairingView> createState() => _PairingViewState();
}

class _PairingViewState extends State<PairingView> with TickerProviderStateMixin {
  late final AnimationController _flow =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();
  late final AnimationController _done =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  bool _started = false;

  static const _steps = [
    LinkPhase.scanning,
    LinkPhase.found,
    LinkPhase.connecting,
    LinkPhase.services,
    LinkPhase.notify,
    LinkPhase.activating,
    LinkPhase.ready,
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _connect());
    }
  }

  Future<void> _connect() async {
    final ble = context.read<BleProvider>();
    final id = (AppSettings.mac?.isNotEmpty ?? false) ? AppSettings.mac! : (AppSettings.serialNumber ?? '');
    final ok = await ble.connectToDevice(id);
    if (!mounted) return;
    if (ok) {
      await instance<AppPreferences>().setLastScooter();
      await _done.forward();
      await Future.delayed(const Duration(milliseconds: 250));
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(Routes.mainRoute, (_) => false);
    }
  }

  @override
  void dispose() {
    _flow.dispose();
    _done.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final ble = context.watch<BleProvider>();
    final failed = ble.phase == LinkPhase.failed || ble.phase == LinkPhase.lost;
    final current = _steps.indexOf(ble.phase);
    return AppPage(
      title: 'pairing_title'.tr(),
      subtitle: AppSettings.serialNumber ?? '',
      onBack: () {
        ble.disconnectFromDevice();
        Navigator.of(context).pushNamedAndRemoveUntil(Routes.qrViewRoute, (_) => false);
      },
      children: [
        const SizedBox(height: 10),
        SizedBox(
          height: 230,
          child: AnimatedBuilder(
            animation: Listenable.merge([_flow, _done]),
            builder: (_, _) => CustomPaint(
              painter: _HandshakePainter(
                flow: _flow.value,
                step: failed ? -1 : current,
                done: EmoSprings.outSoft.transform(_done.value),
                pal: pal,
                simulated: ble.isSimulated,
              ),
            ),
          ),
        ),
        if (failed)
          MessageView(
            icon: Icons.bluetooth_disabled_rounded,
            title: 'pairing_failed'.tr(),
            body: _friendly(ble.error),
            actionLabel: 'try_again_now'.tr(),
            onAction: _connect,
            secondaryLabel: 'change_connection'.tr(),
            onSecondary: () => Navigator.of(context).pushNamed(Routes.connectionRoute),
          )
        else
          Panel(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
            child: Column(children: [
              for (var i = 0; i < _steps.length; i++)
                _StepRow(
                  label: 'link_${_steps[i].name}'.tr(),
                  detail: _detail(_steps[i], ble),
                  state: i < current ? 2 : (i == current ? 1 : 0),
                  last: i == _steps.length - 1,
                ),
            ]),
          ),
        if (!failed && ble.isSimulated) ...[
          const SizedBox(height: 14),
          Row(children: [
            Icon(Icons.memory_rounded, size: 16, color: pal.textDim),
            const SizedBox(width: 8),
            Expanded(child: Text('simulated_hardware_note'.tr(), style: T.body(pal.textDim, size: 12.5))),
          ]),
        ],
      ],
    );
  }

  String _friendly(String? e) {
    if (e == null) return 'pairing_failed_body'.tr();
    if (e.contains('SocketException') || e.contains('WebSocket') || e.contains('Timeout')) {
      return 'pairing_no_server'.tr();
    }
    return e.replaceAll('Bad state: ', '');
  }

  String _detail(LinkPhase p, BleProvider ble) => switch (p) {
        LinkPhase.found => AppSettings.mac ?? '',
        LinkPhase.services => ScooterGatt.service.substring(0, 8),
        LinkPhase.notify => '${FrameCodec.frameLength} B',
        LinkPhase.activating => '0x${BleProvider.writeActivate.toRadixString(16)}',
        LinkPhase.ready => ble.framesReceived > 0 ? '${ble.framesReceived} fr' : '',
        _ => '',
      };
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.label, required this.detail, required this.state, required this.last});
  final String label;
  final String detail;
  final int state; // 0 waiting, 1 running, 2 done
  final bool last;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final color = state == 2 ? pal.mint : (state == 1 ? pal.voltInk : pal.textFaint);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(children: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
          child: state == 2
              ? Icon(Icons.check_circle_rounded, key: const ValueKey(2), color: pal.mint, size: 20)
              : state == 1
                  ? HexSpinner(key: const ValueKey(1), size: 20, color: pal.voltInk)
                  : Icon(Icons.radio_button_unchecked_rounded, key: const ValueKey(0), color: pal.line, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(child: AnimatedDefaultTextStyle(
          duration: const Duration(milliseconds: 250),
          style: T.body(state == 0 ? pal.textDim : pal.text, w: state == 1 ? FontWeight.w600 : FontWeight.w400),
          child: Text(label),
        )),
        if (state > 0 && detail.isNotEmpty) Text(detail, style: T.tag(color, size: 10.5)),
      ]),
    );
  }
}

class _HandshakePainter extends CustomPainter {
  _HandshakePainter({required this.flow, required this.step, required this.done, required this.pal, required this.simulated});
  final double flow;
  final int step;
  final double done;
  final Palette pal;
  final bool simulated;

  @override
  void paint(Canvas canvas, Size size) {
    final a = Offset(size.width * 0.2, size.height * 0.5);
    final b = Offset(size.width * 0.8, size.height * 0.5);
    final r = 44.0;
    // trace with two jogs
    final mid1 = Offset(size.width * 0.38, a.dy);
    final mid2 = Offset(size.width * 0.45, a.dy - 26);
    final mid3 = Offset(size.width * 0.55, a.dy - 26);
    final mid4 = Offset(size.width * 0.62, a.dy);
    final trace = Path()
      ..moveTo(a.dx + r, a.dy)
      ..lineTo(mid1.dx, mid1.dy)
      ..lineTo(mid2.dx, mid2.dy)
      ..lineTo(mid3.dx, mid3.dy)
      ..lineTo(mid4.dx, mid4.dy)
      ..lineTo(b.dx - r, b.dy);
    final failed = step < 0;
    final linked = step >= 2 || done > 0;
    final traceColor = failed ? pal.coral : (linked ? pal.volt : pal.line);
    canvas.drawPath(
        trace,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = traceColor.withValues(alpha: linked ? 0.8 : 0.6));

    // radio rings while scanning
    if (step >= 0 && step <= 1) {
      for (var k = 0; k < 3; k++) {
        final t = (flow + k / 3) % 1;
        canvas.drawPath(
            hexPath(a, r + 10 + t * 60, rotation: math.pi / 6, corner: 10),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.4
              ..color = pal.ion.withValues(alpha: 0.5 * (1 - t)));
      }
    }

    // packets
    if (!failed && step >= 2) {
      final m = trace.computeMetrics().first;
      final count = step >= 5 ? 5 : 3;
      for (var k = 0; k < count; k++) {
        var t = (flow + k / count) % 1;
        // requests go right, frames come back left
        final back = k.isOdd && step >= 4;
        if (back) t = 1 - t;
        final pos = m.getTangentForOffset(m.length * t)!.position;
        final c = back ? pal.ion : pal.volt;
        canvas.drawCircle(pos, 9, Paint()
          ..color = c.withValues(alpha: 0.22)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
        canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromCenter(center: pos, width: back ? 12 : 7, height: 5), const Radius.circular(2)),
            Paint()..color = c);
      }
    }

    void node(Offset c, IconData icon, bool active, String label) {
      final fill = active ? pal.volt : pal.surface;
      final path = hexPath(c, r * (1 + 0.08 * done), rotation: math.pi / 6, corner: 12);
      if (active) {
        canvas.drawPath(path, Paint()
          ..color = pal.volt.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20));
      }
      canvas.drawPath(path, Paint()..color = fill);
      canvas.drawPath(path, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = active ? pal.volt : pal.line);
      final tp = TextPainter(
        text: TextSpan(
            text: String.fromCharCode(icon.codePoint),
            style: TextStyle(fontFamily: icon.fontFamily, package: icon.fontPackage, fontSize: 34, color: active ? pal.onVolt : pal.text)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
      final lp = TextPainter(
          text: TextSpan(text: label, style: T.tag(pal.textDim, size: 10)), textDirection: TextDirection.ltr)
        ..layout();
      lp.paint(canvas, c + Offset(-lp.width / 2, r + 14));
    }

    node(a, Icons.smartphone_rounded, step >= 0, 'PHONE');
    node(b, Icons.electric_scooter_rounded, step >= 4 || done > 0, simulated ? 'SIM · S1' : 'HXB · S1');

    if (done > 0) {
      final c = Offset(size.width / 2, a.dy - 26);
      canvas.drawCircle(c, 30 * done, Paint()..color = pal.mint.withValues(alpha: 0.9 * (1 - done * 0.3)));
      final check = Path()
        ..moveTo(c.dx - 10 * done, c.dy)
        ..lineTo(c.dx - 3 * done, c.dy + 8 * done)
        ..lineTo(c.dx + 12 * done, c.dy - 9 * done);
      canvas.drawPath(check, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = pal.bg);
    }
  }

  @override
  bool shouldRepaint(_HandshakePainter old) => true;
}
