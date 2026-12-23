import 'dart:convert';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:emob_core/emob_core.dart' show LatLngD;
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../core/data/live/fleet_live.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/widgets/dash_kit.dart';
import '../../../core/widgets/emob_map.dart';
import '../../../core/widgets/hex.dart';
import '../../../core/widgets/kit.dart';
import '../../../core/widgets/live_pins.dart';
import '../../../core/widgets/route_glyph.dart';

/// A small map that keeps the scooter in the middle.
class FollowMap extends StatefulWidget {
  const FollowMap({super.key, required this.live, required this.trails, this.zones = const []});
  final LiveScooter? live;
  final Map<int, List<LatLngD>> trails;
  final List<Map<String, dynamic>> zones;

  @override
  State<FollowMap> createState() => _FollowMapState();
}

class _FollowMapState extends State<FollowMap> {
  final _map = MapController();

  @override
  void didUpdateWidget(FollowMap old) {
    super.didUpdateWidget(old);
    final s = widget.live;
    if (s != null) {
      try {
        _map.move(LatLng(s.pos.lat, s.pos.lng), _map.camera.zoom);
      } catch (_) {
        // the map is not laid out yet
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.live;
    final center = s == null ? const LatLng(33.5128, 36.2885) : LatLng(s.pos.lat, s.pos.lng);
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: SizedBox(
        height: 260,
        child: Stack(children: [
          EmobMap(
            center: center,
            zoom: 16,
            controller: _map,
            zones: widget.zones,
            layers: [
              LivePinsLayer(scooters: [?s], trails: widget.trails, selected: s?.id),
            ],
          ),
          IgnorePointer(
            child: Container(
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(22), border: Border.all(color: context.pal.line)),
            ),
          ),
        ]),
      ),
    );
  }
}

/// Set what the scooter is for: renting, workshop, charging, parked.
class StatusPicker extends StatelessWidget {
  const StatusPicker({super.key, required this.status, required this.onPick, required this.riding});
  final String status;
  final ValueChanged<String> onPick;
  final bool riding;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final items = [
      ('available', Icons.check_circle_rounded, pal.ion),
      ('maintenance', Icons.build_rounded, pal.copper),
      ('charging', Icons.battery_charging_full_rounded, pal.mint),
      ('offline', Icons.power_off_rounded, pal.textDim),
      ('retired', Icons.inventory_2_rounded, pal.textFaint),
    ];
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SectionLabel('set_status'.tr()),
        if (riding)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text('status_locked_ride'.tr(), style: T.body(pal.copper, size: 12.5)),
          ),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final (k, icon, c) in items)
            ChoiceChip(
              selected: status == k,
              onSelected: riding ? null : (_) => onPick(k),
              avatar: Icon(icon, size: 16, color: status == k ? pal.onVolt : c),
              label: Text('status_$k'.tr()),
              labelStyle: T.label(status == k ? pal.onVolt : pal.text, size: 12.5),
              selectedColor: pal.volt,
              backgroundColor: pal.surface2,
              side: BorderSide(color: status == k ? pal.volt : pal.line),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              showCheckmark: false,
            ),
        ]),
      ]),
    );
  }
}

/// Tools that only make sense against the simulator: break or fix a part,
/// drain or fill the battery.
class SimulatorTools extends StatefulWidget {
  const SimulatorTools({super.key, required this.codes, required this.errorCode, required this.battery, required this.onFault, required this.onBattery});
  final List<Map<String, dynamic>> codes;
  final int errorCode;
  final int battery;
  final ValueChanged<int> onFault;
  final ValueChanged<int> onBattery;

  @override
  State<SimulatorTools> createState() => _SimulatorToolsState();
}

class _SimulatorToolsState extends State<SimulatorTools> {
  int? _code;
  double? _battery;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final code = _code ?? (widget.codes.isEmpty ? 14 : (widget.codes.first['code'] as num).toInt());
    final current = widget.codes.where((c) => c['code'] == widget.errorCode).firstOrNull;
    return Panel(
      border: pal.copper.withValues(alpha: 0.4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SectionLabel('simulator'.tr(), trailing: Tag('sim_only'.tr(), color: pal.copper, icon: Icons.science_rounded)),
        if (widget.errorCode != 0)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: pal.coral.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14)),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(Icons.error_rounded, color: pal.coral, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text('E${widget.errorCode} · ${current?['message'] ?? ''}', style: T.body(pal.text, size: 12.5)),
              ),
            ]),
          ),
        if (widget.codes.isNotEmpty)
          PickField<int>(
            label: 'fault_code'.tr(),
            value: code,
            items: [
              for (final c in widget.codes)
                ((c['code'] as num).toInt(), 'E${c['code']} · ${'area_${c['area']}'.tr()}${c['critical'] == true ? ' ⚠' : ''}'),
            ],
            onChanged: (v) => setState(() => _code = v),
          ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(child: GhostButton(label: 'inject_fault'.tr(), icon: Icons.bug_report_rounded, color: pal.coral, onTap: () => widget.onFault(code))),
          const SizedBox(width: 8),
          Expanded(child: GhostButton(label: 'clear_fault'.tr(), icon: Icons.healing_rounded, color: pal.mint, onTap: widget.errorCode == 0 ? null : () => widget.onFault(0))),
        ]),
        const SizedBox(height: 16),
        Row(children: [
          Text('set_battery'.tr(), style: T.label(pal.textDim)),
          const Spacer(),
          Text('${(_battery ?? widget.battery.toDouble()).round()}%', style: T.number(pal.text, size: 13, w: FontWeight.w700)),
        ]),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: pal.battery((_battery ?? widget.battery.toDouble()).round()),
            inactiveTrackColor: pal.line,
            thumbColor: pal.text,
            trackHeight: 6,
          ),
          child: Slider(
            min: 0,
            max: 100,
            value: (_battery ?? widget.battery.toDouble()).clamp(0, 100),
            onChanged: (v) => setState(() => _battery = v),
            onChangeEnd: (v) {
              widget.onBattery(v.round());
              setState(() => _battery = null);
            },
          ),
        ),
      ]),
    );
  }
}

/// The sticker the rider app scans, ready to print.
class QrSticker extends StatelessWidget {
  const QrSticker({super.key, required this.qr});
  final Map<String, dynamic> qr;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final payload = jsonEncode(qr);
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SectionLabel('qr_sticker'.tr(),
            trailing: IconButton(
              tooltip: 'copy_payload'.tr(),
              visualDensity: VisualDensity.compact,
              onPressed: () {
                Clipboard.setData(ClipboardData(text: payload));
                showMessage(context, message: 'copied'.tr());
              },
              icon: Icon(Icons.copy_rounded, size: 18, color: pal.textDim),
            )),
        Center(
          child: Container(
            width: 230,
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.15), blurRadius: 20, offset: const Offset(0, 8))],
            ),
            child: Column(children: [
              Row(children: [
                Image.asset('assets/images/logoHexabitz.png', height: 20),
                const SizedBox(width: 6),
                Text('Hexabitz', style: T.heading(const Color(0xFF111417), size: 13)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(color: const Color(0xFFD4FF3A), borderRadius: BorderRadius.circular(6)),
                  child: Text('SCAN', style: T.tag(const Color(0xFF111417), size: 9)),
                ),
              ]),
              const SizedBox(height: 12),
              QrImageView(
                data: payload,
                size: 180,
                backgroundColor: Colors.white,
                eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.square, color: Color(0xFF111417)),
                dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.circle, color: Color(0xFF111417)),
              ),
              const SizedBox(height: 10),
              Text(qr['serialNumber'] as String? ?? '', style: T.number(const Color(0xFF111417), size: 15, w: FontWeight.w700)),
              Text(qr['orginization'] as String? ?? '', style: T.label(const Color(0xFF5B646D), size: 11)),
            ]),
          ),
        ),
        const SizedBox(height: 10),
        Text('qr_hint'.tr(), style: T.label(pal.textFaint, size: 11.5), textAlign: TextAlign.center),
      ]),
    );
  }
}

/// A ride in a list: its route drawn small, who rode, how far and how long.
class RideRow extends StatelessWidget {
  const RideRow({super.key, required this.ride, required this.onTap, this.showScooter = false});
  final Map<String, dynamic> ride;
  final VoidCallback onTap;
  final bool showScooter;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final active = ride['active'] == true;
    final at = DateTime.tryParse(ride['startedAt'] as String? ?? '')?.toLocal();
    final preview = ((ride['preview'] as List?) ?? const []).map((p) => [((p as List)[0] as num).toDouble(), (p[1] as num).toDouble()]).toList();
    final mins = (((ride['durationS'] as num?) ?? 0) / 60).round();
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(children: [
          Container(
            width: 46,
            height: 46,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: pal.surface2.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(12)),
            child: preview.length > 1 ? RouteGlyph(points: preview, stroke: 1.8, color: active ? pal.volt : pal.ion) : Icon(Icons.route_rounded, size: 18, color: pal.textFaint),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(showScooter ? (ride['serialNumber'] as String? ?? '') : (ride['riderName'] as String? ?? ''), style: T.heading(pal.text, size: 13.5)),
              Text(at == null ? '' : DateFormat('d MMM · HH:mm', context.locale.toString()).format(at), style: T.label(pal.textFaint, size: 11.5)),
            ]),
          ),
          if (active)
            StatusPill(label: 'riding_now'.tr(), color: pal.volt)
          else
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('km_value'.tr(args: [(((ride['distanceM'] as num?) ?? 0) / 1000).toStringAsFixed(2)]), style: T.number(pal.text, size: 13)),
              Text('min_value'.tr(args: ['$mins']), style: T.number(pal.textFaint, size: 11)),
            ]),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, color: pal.textFaint),
        ]),
      ),
    );
  }
}

/// A key/value line for info panels.
class InfoLine extends StatelessWidget {
  const InfoLine(this.label, this.value, {super.key, this.mono = true});
  final String label;
  final String value;
  final bool mono;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Expanded(child: Text(label, style: T.label(pal.textDim, size: 12.5))),
        Flexible(
          child: Text(value, style: mono ? T.number(pal.text, size: 12.5) : T.body(pal.text, size: 13), textAlign: TextAlign.end, overflow: TextOverflow.ellipsis),
        ),
      ]),
    );
  }
}

/// Hex avatar with the scooter's state colour, used in page headers.
class ScooterAvatar extends StatelessWidget {
  const ScooterAvatar({super.key, required this.live, this.size = 64});
  final LiveScooter? live;
  final double size;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final c = live == null ? pal.textFaint : scooterColor(pal, live!);
    return HexBadge(icon: Icons.electric_scooter_rounded, color: c, size: size);
  }
}
