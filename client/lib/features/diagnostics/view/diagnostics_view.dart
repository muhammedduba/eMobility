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
import '../../../core/widgets/hex.dart';
import '../../../core/widgets/kit.dart';

/// A health scan over the scooter's systems built from the live frame, the
/// fault code explained, a controller restart, and the raw 220-byte frame
/// with every field tagged.
class DiagnosticsView extends StatefulWidget {
  const DiagnosticsView({super.key});

  @override
  State<DiagnosticsView> createState() => _DiagnosticsViewState();
}

enum _Health { ok, warn, fault }

class _DiagnosticsViewState extends State<DiagnosticsView> with SingleTickerProviderStateMixin {
  late final AnimationController _scan =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));
  bool _scanned = false;
  int? _field;

  static const _systems = ['battery', 'motor', 'controller', 'controls', 'display'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _run());
  }

  Future<void> _run() async {
    context.read<BleProvider>().requestFrame();
    setState(() => _scanned = false);
    await _scan.forward(from: 0);
    if (mounted) {
      HapticFeedback.mediumImpact();
      setState(() => _scanned = true);
    }
  }

  @override
  void dispose() {
    _scan.dispose();
    super.dispose();
  }

  Map<String, (_Health, String)> _assess(ScooterFrame f) {
    final out = <String, (_Health, String)>{};
    for (final s in _systems) {
      out[s] = (_Health.ok, 'diag_ok_$s'.tr());
    }
    if (f.errorCode != 0) {
      final area = ScooterErrors.area(f.errorCode);
      out[area] = (_Health.fault, 'error_${f.errorCode}'.tr());
    }
    final v = f.cellVolts;
    final spread = v.reduce(math.max) - v.reduce(math.min);
    if (out['battery']!.$1 == _Health.ok) {
      if (spread > 0.035) {
        out['battery'] = (_Health.warn, 'diag_cell_spread'.tr(args: [(spread * 1000).toStringAsFixed(0)]));
      } else if (f.batteryPercentage < 15) {
        out['battery'] = (_Health.warn, 'diag_low_battery'.tr());
      } else if (f.batteryHealth < 80) {
        out['battery'] = (_Health.warn, 'diag_worn_pack'.tr(args: ['${f.batteryHealth}']));
      }
    }
    if (out['controller']!.$1 == _Health.ok && f.mosTemp > 55) {
      out['controller'] = (_Health.warn, 'diag_hot'.tr(args: [f.mosTemp.toStringAsFixed(0)]));
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final ble = context.watch<BleProvider>();
    final f = ble.frame ?? ScooterFrame();
    final results = _assess(f);
    final faults = results.values.where((e) => e.$1 == _Health.fault).length;
    final warns = results.values.where((e) => e.$1 == _Health.warn).length;
    final bytes = FrameCodec.encode(f);

    return AppPage(
      title: 'diagnostics'.tr(),
      subtitle: 'diagnostics_subtitle'.tr(),
      actions: [HexIconButton(icon: Icons.refresh_rounded, tooltip: 'scan_again'.tr(), onTap: _run)],
      children: [
        const SizedBox(height: 8),
        Panel(
          child: Column(children: [
            SizedBox(
              height: 200,
              child: AnimatedBuilder(
                animation: _scan,
                builder: (_, _) => CustomPaint(
                  painter: _ScanPainter(_scan.value, _scanned ? results : null, pal),
                  size: const Size(double.infinity, 200),
                ),
              ),
            ),
            const SizedBox(height: 8),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Text(
                key: ValueKey('$_scanned$faults$warns'),
                !_scanned
                    ? 'scanning_systems'.tr()
                    : faults > 0
                        ? 'diag_summary_fault'.tr(args: ['$faults'])
                        : warns > 0
                            ? 'diag_summary_warn'.tr(args: ['$warns'])
                            : 'diag_summary_ok'.tr(),
                style: T.heading(faults > 0 ? pal.coral : (warns > 0 ? pal.copper : pal.mint)),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        for (final s in _systems)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _SystemRow(name: 'system_$s'.tr(), result: _scanned ? results[s]! : null),
          ),
        if (f.errorCode != 0) ...[
          const SizedBox(height: 6),
          VoltButton(
            label: 'restart_controller'.tr(),
            icon: Icons.restart_alt_rounded,
            onTap: () async {
              final ok = await confirmSheet(context,
                  title: 'restart_controller'.tr(),
                  body: 'restart_controller_body'.tr(),
                  confirm: 'restart'.tr(),
                  color: pal.copper,
                  icon: Icons.restart_alt_rounded);
              if (ok) {
                await ble.restart();
                if (context.mounted) showMessage(context, message: 'restarting_controller'.tr());
                await Future.delayed(const Duration(seconds: 3));
                if (mounted) _run();
              }
            },
          ),
        ],
        SectionLabel('frame_inspector'.tr(), trailing: Text('${ble.framesReceived} fr · ${(ble.bytesReceived / 1024).toStringAsFixed(1)} KB', style: T.tag(pal.textDim))),
        Panel(
          padding: const EdgeInsets.all(12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _HexGrid(bytes: bytes, selected: _field, onSelect: (i) => setState(() => _field = i)),
            const SizedBox(height: 10),
            AnimatedSize(
              duration: const Duration(milliseconds: 250),
              child: _field == null
                  ? Text('frame_inspector_hint'.tr(), style: T.body(pal.textDim, size: 12.5))
                  : _FieldInfo(index: _field!, frame: f),
            ),
          ]),
        ),
        SectionLabel('command_log'.tr()),
        Panel(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: ble.commandLog.isEmpty
              ? Padding(padding: const EdgeInsets.all(10), child: Text('no_commands_yet'.tr(), style: T.body(pal.textDim, size: 13)))
              : Column(children: [
                  for (final c in ble.commandLog.take(10))
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Row(children: [
                        Text(DateFormat.Hms().format(c.$1), style: T.number(pal.textDim, size: 12)),
                        const SizedBox(width: 12),
                        Text('0x${c.$2.toRadixString(16).padLeft(2, '0').toUpperCase()}', style: T.number(pal.voltInk, size: 12, w: FontWeight.w700)),
                        const SizedBox(width: 12),
                        Expanded(child: Text(ScooterCommand.describe(c.$2), style: T.body(pal.text, size: 13))),
                      ]),
                    ),
                ]),
        ),
      ],
    );
  }
}

class _SystemRow extends StatelessWidget {
  const _SystemRow({required this.name, required this.result});
  final String name;
  final (_Health, String)? result;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final r = result;
    final color = r == null ? pal.textFaint : switch (r.$1) { _Health.ok => pal.mint, _Health.warn => pal.copper, _Health.fault => pal.coral };
    return Panel(
      padding: const EdgeInsets.all(14),
      border: r != null && r.$1 != _Health.ok ? color.withValues(alpha: 0.6) : null,
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        HexBadge(
            icon: r == null
                ? Icons.more_horiz_rounded
                : switch (r.$1) { _Health.ok => Icons.check_rounded, _Health.warn => Icons.priority_high_rounded, _Health.fault => Icons.close_rounded },
            color: color,
            size: 36),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name, style: T.heading(pal.text, size: 15)),
            const SizedBox(height: 3),
            Text(r?.$2 ?? '…', style: T.body(pal.textDim, size: 13)),
          ]),
        ),
      ]),
    );
  }
}

class _ScanPainter extends CustomPainter {
  _ScanPainter(this.t, this.results, this.pal);
  final double t;
  final Map<String, (_Health, String)>? results;
  final Palette pal;

  @override
  void paint(Canvas canvas, Size size) {
    // five system hexes along a scooter-shaped trace
    final pts = [
      Offset(size.width * 0.14, size.height * 0.72), // battery (deck)
      Offset(size.width * 0.36, size.height * 0.82), // motor (wheel)
      Offset(size.width * 0.56, size.height * 0.62), // controller
      Offset(size.width * 0.76, size.height * 0.32), // controls (bar)
      Offset(size.width * 0.9, size.height * 0.16), // display
    ];
    final names = _DiagnosticsViewState._systems;
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (final p in pts.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = pal.line);
    final m = path.computeMetrics().first;
    if (results == null) {
      final lit = m.extractPath(0, m.length * t);
      canvas.drawPath(lit, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..color = pal.ion);
      final head = m.getTangentForOffset(m.length * t)?.position;
      if (head != null) {
        canvas.drawCircle(head, 12, Paint()
          ..color = pal.ion.withValues(alpha: 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8));
      }
    }
    for (var i = 0; i < pts.length; i++) {
      final reached = results != null || t * (pts.length - 1) >= i - 0.02;
      final res = results?[names[i]]?.$1;
      final color = res == null
          ? (reached ? pal.ion : pal.line)
          : switch (res) { _Health.ok => pal.mint, _Health.warn => pal.copper, _Health.fault => pal.coral };
      final hp = hexPath(pts[i], 20, rotation: math.pi / 6, corner: 4);
      canvas.drawPath(hp, Paint()..color = pal.surface2);
      canvas.drawPath(hp, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = color);
      if (res == _Health.fault) {
        canvas.drawPath(hp, Paint()
          ..color = pal.coral.withValues(alpha: 0.3)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
      }
      if (reached) canvas.drawCircle(pts[i], 4, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_ScanPainter old) => true;
}

/// The frame as a byte grid: tag bytes in ion, value bytes in the colour of
/// their field; tap a field to see what it is.
class _HexGrid extends StatelessWidget {
  const _HexGrid({required this.bytes, required this.selected, required this.onSelect});
  final List<int> bytes;
  final int? selected;
  final ValueChanged<int> onSelect;

  static int fieldOf(int offset) {
    final offs = FrameCodec.tagOffsets;
    for (var i = offs.length - 1; i >= 0; i--) {
      if (offset >= offs[i]) return i;
    }
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final payloadEnd = FrameCodec.tagOffsets.last + 2;
    return Wrap(spacing: 3, runSpacing: 3, children: [
      for (var i = 0; i < bytes.length; i++)
        Builder(builder: (context) {
          final f = i < payloadEnd ? fieldOf(i) : -1;
          final isTag = FrameCodec.tagOffsets.contains(i);
          final sel = f == selected && f >= 0;
          final base = f < 0 ? pal.textFaint : (f.isEven ? pal.volt : pal.copper);
          return Pressable(
            scale: 0.85,
            haptic: false,
            onTap: f < 0 ? null : () => onSelect(f),
            child: Container(
              width: 22,
              height: 18,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: sel ? base : (isTag ? pal.ion.withValues(alpha: 0.18) : base.withValues(alpha: f < 0 ? 0.05 : 0.1)),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(bytes[i].toRadixString(16).padLeft(2, '0'),
                  style: T.number(sel ? pal.onVolt : (isTag ? pal.ion : pal.text), size: 9.5)),
            ),
          );
        }),
    ]);
  }
}

class _FieldInfo extends StatelessWidget {
  const _FieldInfo({required this.index, required this.frame});
  final int index;
  final ScooterFrame frame;

  static const _names = [
    'errorCode', 'batteryPercentage', 'actualMileage', 'predictedMileage', 'currentSpeed', 'totalRideMileage',
    'totalRunTime', 'totalRideTime', 'bodyTemp', 'mosTemp', 'driverVolt', 'motorCurrent', 'avgSpeed', 'lockState',
    'speedLimit', 'fullSpeed', 'scooterPower', 'rideMileage', 'roll', 'pitch', 'rideTime', 'runTime',
    'batteryCapacity', 'totalBatteryCapacity', 'batteryDesignVoltage', 'batteryCycleTimes', 'batteryChargeTimes',
    'batteryChargeCapacity', 'overDischargeTimes', 'overflowingTimes', 'remainingCapacity',
    'remainingCapacityPercentage', 'batteryCurrent', 'batteryVolt', 'batteryTempS1', 'batteryTempS2',
    'capacityCoulomb', 'capacityVoltage', 'batteryHealth', 'cell1', 'cell2', 'cell3', 'cell4', 'cell5', 'cell6',
    'cell7', 'cell8', 'cell9', 'cell10', 'brake', 'mode', 'calculatedDrainCapacity', 'light',
  ];

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final name = _names[index];
    final j = frame.toJson();
    final value = name.startsWith('cell') ? frame.cellVolts[int.parse(name.substring(4)) - 1] : j[name];
    final off = FrameCodec.tagOffsets[index];
    final tag = FrameCodec.encode(frame)[off];
    return Row(children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(color: pal.ion.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(6)),
        child: Text('tag $tag @ $off', style: T.tag(pal.ion)),
      ),
      const SizedBox(width: 10),
      Expanded(child: Text(name, style: T.number(pal.text, size: 13))),
      Text(value is double ? value.toStringAsFixed(3) : '$value', style: T.number(pal.voltInk, size: 14, w: FontWeight.w700)),
    ]);
  }
}
