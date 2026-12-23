import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:emob_core/emob_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/app/app_settings.dart';
import '../../../core/data/network/services/api/api_urls.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/press.dart';
import '../../../core/motion/rise_in.dart';
import '../../../core/widgets/hex.dart';
import '../../../core/widgets/kit.dart';
import '../../resources/routes_manager.dart';
import '../bloc/qr_bloc.dart';

class QrScanView extends StatelessWidget {
  const QrScanView({super.key});

  /// Tests and the web preview run without a camera.
  static bool cameraEnabled = !kIsWeb;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => QRBloc()..add(LoadNearby()),
        child: const _QrScanBody(),
      );
}

class _QrScanBody extends StatefulWidget {
  const _QrScanBody();

  @override
  State<_QrScanBody> createState() => _QrScanBodyState();
}

class _QrScanBodyState extends State<_QrScanBody> with TickerProviderStateMixin {
  late final AnimationController _sweep =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat();
  late final AnimationController _lock =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
  late final AnimationController _shake =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
  MobileScannerController? _camera;
  bool _cameraOn = QrScanView.cameraEnabled;
  bool _busy = false;
  List<Map<String, dynamic>> _nearby = const [];
  bool _nearbyFailed = false;

  @override
  void initState() {
    super.initState();
    if (_cameraOn) _startCamera();
  }

  void _startCamera() {
    _camera = MobileScannerController(
        detectionSpeed: DetectionSpeed.noDuplicates, formats: const [BarcodeFormat.qrCode]);
  }

  @override
  void dispose() {
    _sweep.dispose();
    _lock.dispose();
    _shake.dispose();
    _camera?.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_busy) return;
    final raw = capture.barcodes.firstOrNull?.rawValue;
    if (raw == null) return;
    final qr = _parse(raw);
    if (qr == null) {
      _fail('invalid_qr'.tr());
      return;
    }
    _submit(qr);
  }

  ScooterQr? _parse(String raw) {
    try {
      final j = jsonDecode(raw);
      if (j is Map<String, dynamic>) {
        final q = ScooterQr.fromJson(j);
        if (q.serialNumber.isNotEmpty) return q;
      }
    } catch (_) {}
    final s = raw.trim().toUpperCase();
    if (RegExp(r'^HXB-[A-Z0-9]+-\d{3,}$').hasMatch(s)) {
      return ScooterQr(url: '', organization: '', mac: s, serialNumber: s);
    }
    return null;
  }

  void _submit(ScooterQr qr) {
    // a sticker printed by the mock server carries its address
    if (AppSettings.mode != ConnectionMode.demo && qr.url.startsWith('http')) {
      ApiUrls.server = qr.url;
    }
    setState(() => _busy = true);
    HapticFeedback.mediumImpact();
    _lock.forward(from: 0);
    context.read<QRBloc>().add(ScanQr(qr));
  }

  void _fail(String msg) {
    setState(() => _busy = false);
    _lock.reverse();
    _shake.forward(from: 0);
    showMessage(context, message: msg, isError: true);
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final size = MediaQuery.sizeOf(context);
    final top = MediaQuery.paddingOf(context).top;
    final windowR = math.min(size.width * 0.36, 150.0);
    final windowC = Offset(size.width / 2, top + 90 + windowR);

    return BlocListener<QRBloc, QRState>(
      listener: (context, state) {
        if (state is QRNearby) {
          setState(() {
            _nearby = state.scooters;
            _nearbyFailed = state.error != null;
          });
        } else if (state is QRLoaded) {
          final next = AppSettings.isSignedIn ? Routes.pairingRoute : Routes.signInRoute;
          Navigator.of(context).pushNamed(next, arguments: {'serialNumber': state.qr.serialNumber}).then((_) {
            if (mounted) {
              setState(() => _busy = false);
              _lock.reverse();
            }
          });
        } else if (state is QRLoadError) {
          _fail(state.error.msg);
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(children: [
          Positioned.fill(
            child: _cameraOn && _camera != null
                ? MobileScanner(
                    controller: _camera,
                    onDetect: _onDetect,
                    errorBuilder: (c, e) => _CameraOff(pal: pal, error: true),
                  )
                : _CameraOff(pal: pal),
          ),
          Positioned.fill(
            child: AnimatedBuilder(
              animation: Listenable.merge([_sweep, _lock, _shake]),
              builder: (_, _) => CustomPaint(
                painter: _WindowPainter(
                  centre: windowC + Offset(math.sin(_shake.value * math.pi * 6) * 10 * (1 - _shake.value), 0),
                  r: windowR * (1 - 0.08 * Curves.easeOutBack.transform(_lock.value)),
                  sweep: _sweep.value,
                  lock: _lock.value,
                  pal: pal,
                ),
              ),
            ),
          ),
          // top bar
          Positioned(
            top: top + 10,
            left: 16,
            right: 16,
            child: Row(children: [
              HexIconButton(
                  icon: Icons.person_outline_rounded,
                  tooltip: 'preferences'.tr(),
                  onTap: () => Navigator.of(context).pushNamed(Routes.preferencesRoute)),
              const SizedBox(width: 10),
              Pressable(
                onTap: () => Navigator.of(context)
                    .pushNamed(Routes.connectionRoute)
                    .then((_) => context.mounted ? context.read<QRBloc>().add(LoadNearby()) : null),
                child: StatusPill(
                    label: 'mode_${AppSettings.mode.name}'.tr(),
                    color: AppSettings.mode == ConnectionMode.ble ? pal.ion : pal.volt),
              ),
              const Spacer(),
              if (_camera != null)
                HexIconButton(
                  icon: Icons.flashlight_on_outlined,
                  tooltip: 'torch'.tr(),
                  onTap: () => _camera?.toggleTorch(),
                )
              else
                HexIconButton(
                  icon: Icons.photo_camera_outlined,
                  tooltip: 'use_camera'.tr(),
                  onTap: () => setState(() {
                    _startCamera();
                    _cameraOn = true;
                  }),
                ),
            ]),
          ),
          Positioned(
            top: windowC.dy + windowR + 26,
            left: 32,
            right: 32,
            child: RiseIn(
              child: Column(children: [
                Text(_busy ? 'checking_scooter'.tr() : 'scan_to_enable_text'.tr(),
                    style: T.heading(Colors.white, size: 19), textAlign: TextAlign.center),
                const SizedBox(height: 6),
                Text('scan_hint'.tr(),
                    style: T.body(Colors.white.withValues(alpha: 0.7), size: 13.5), textAlign: TextAlign.center),
              ]),
            ),
          ),
          // nearby stickers
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _NearbyTray(
              scooters: _nearby,
              failed: _nearbyFailed,
              busy: _busy,
              onPick: (s) => _submit(ScooterQr.fromJson((s['qr'] as Map).cast<String, dynamic>())),
              onRetry: () => context.read<QRBloc>().add(LoadNearby()),
            ),
          ),
        ]),
      ),
    );
  }
}

class _CameraOff extends StatelessWidget {
  const _CameraOff({required this.pal, this.error = false});
  final Palette pal;
  final bool error;

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.45),
            radius: 1.1,
            colors: [const Color(0xFF1E2A33), Colors.black.withValues(alpha: 0.95)],
          ),
        ),
      ),
      Opacity(opacity: 0.5, child: Theme(data: Theme.of(context), child: const CircuitBackdrop())),
    ]);
  }
}

class _WindowPainter extends CustomPainter {
  _WindowPainter({required this.centre, required this.r, required this.sweep, required this.lock, required this.pal});
  final Offset centre;
  final double r;
  final double sweep;
  final double lock;
  final Palette pal;

  @override
  void paint(Canvas canvas, Size size) {
    final hole = hexPath(centre, r, rotation: math.pi / 6, corner: 26);
    final dim = Path.combine(PathOperation.difference, Path()..addRect(Offset.zero & size), hole);
    canvas.drawPath(dim, Paint()..color = Colors.black.withValues(alpha: 0.58));

    final color = Color.lerp(pal.volt, pal.mint, lock)!;
    // outline with gaps, like corner brackets
    final m = hole.computeMetrics().first;
    final seg = m.length / 6;
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round
      ..color = color;
    for (var i = 0; i < 6; i++) {
      final mid = seg * i;
      final half = seg * (0.18 + 0.32 * lock);
      canvas.drawPath(m.extractPath((mid - half) % m.length, (mid - half) % m.length + half * 2), stroke);
    }
    canvas.drawPath(
        hole,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withValues(alpha: 0.18));

    // sweeping charge line
    canvas.save();
    canvas.clipPath(hole);
    final y = centre.dy - r + 2 * r * Curves.easeInOutSine.transform((sweep * 2) > 1 ? 2 - sweep * 2 : sweep * 2);
    final rect = Rect.fromLTWH(centre.dx - r, y - 40, r * 2, 40);
    canvas.drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.linear(rect.topCenter, rect.bottomCenter,
              [color.withValues(alpha: 0), color.withValues(alpha: 0.28 * (1 - lock))]));
    canvas.drawLine(Offset(centre.dx - r, y), Offset(centre.dx + r, y),
        Paint()
          ..color = color.withValues(alpha: 0.9 * (1 - lock))
          ..strokeWidth = 2);
    if (lock > 0) {
      canvas.drawPath(hole, Paint()..color = pal.mint.withValues(alpha: 0.18 * lock));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WindowPainter old) => true;
}

class _NearbyTray extends StatelessWidget {
  const _NearbyTray(
      {required this.scooters, required this.failed, required this.busy, required this.onPick, required this.onRetry});
  final List<Map<String, dynamic>> scooters;
  final bool failed;
  final bool busy;
  final void Function(Map<String, dynamic>) onPick;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final bottom = MediaQuery.paddingOf(context).bottom;
    final available = scooters.where((s) => s['status'] == ScooterStatus.available).toList();
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          padding: EdgeInsets.fromLTRB(0, 18, 0, bottom + 18),
          decoration: BoxDecoration(color: pal.glass, border: Border(top: BorderSide(color: pal.line))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Row(children: [
                Expanded(child: Text('nearby_stickers'.tr(), style: T.heading(pal.text))),
                Text(failed ? '' : '${available.length}', style: T.number(pal.textDim, size: 13)),
              ]),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              child: Text('nearby_hint'.tr(), style: T.body(pal.textDim, size: 13)),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 112,
              child: failed
                  ? Center(
                      child: GhostButton(label: 'cant_reach_server'.tr(), icon: Icons.refresh_rounded, onTap: onRetry))
                  : available.isEmpty
                      ? const Center(child: HexSpinner(size: 30))
                      : ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          itemCount: available.length,
                          separatorBuilder: (_, _) => const SizedBox(width: 10),
                          itemBuilder: (_, i) => RiseIn(
                            index: i,
                            child: _StickerCard(s: available[i], enabled: !busy, onTap: () => onPick(available[i])),
                          ),
                        ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _StickerCard extends StatelessWidget {
  const _StickerCard({required this.s, required this.onTap, required this.enabled});
  final Map<String, dynamic> s;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final battery = (s['battery'] as num?)?.toInt() ?? 0;
    return Pressable(
      onTap: onTap,
      enabled: enabled,
      child: Container(
        width: 150,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: pal.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: pal.line),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            HexBadge(icon: Icons.qr_code_2_rounded, color: pal.voltInk, size: 30),
            const Spacer(),
            Icon(Icons.bolt_rounded, size: 14, color: pal.battery(battery)),
            Text('$battery%', style: T.number(pal.text, size: 12.5)),
          ]),
          const Spacer(),
          Text(s['nickname'] as String? ?? '', style: T.heading(pal.text, size: 15)),
          const SizedBox(height: 2),
          Text(s['serialNumber'] as String? ?? '', style: T.tag(pal.textDim, size: 10)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: battery / 100,
              minHeight: 3,
              backgroundColor: pal.line,
              color: pal.battery(battery),
            ),
          ),
        ]),
      ),
    );
  }
}
