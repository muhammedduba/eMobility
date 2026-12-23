import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../data/live/fleet_live.dart';
import '../design/palette.dart';
import '../design/type.dart';
import 'dash_kit.dart';
import 'emob_map.dart';
import 'hex.dart';
import 'kit.dart';
import 'live_pins.dart';

const damascus = LatLng(33.5128, 36.2885);

/// The live fleet on a map, with a legend and a card for the picked scooter.
class FleetMap extends StatefulWidget {
  const FleetMap({super.key, this.zones = const [], required this.onOpen, this.height = 460, this.dim, this.zoom = 13.4});
  final List<Map<String, dynamic>> zones;
  final ValueChanged<int> onOpen;
  final double height;
  final double zoom;
  final bool Function(LiveScooter)? dim;

  @override
  State<FleetMap> createState() => _FleetMapState();
}

class _FleetMapState extends State<FleetMap> {
  final _map = MapController();
  int? _sel;
  bool _follow = false;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final live = context.watch<FleetLive>();
    final list = live.scooters.values.toList();
    final sel = _sel == null ? null : live.scooters[_sel];
    if (sel != null && _follow) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _map.move(LatLng(sel.pos.lat, sel.pos.lng), _map.camera.zoom);
      });
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: SizedBox(
        height: widget.height,
        child: Stack(children: [
          Positioned.fill(
            child: EmobMap(
              center: damascus,
              zoom: widget.zoom,
              controller: _map,
              zones: widget.zones,
              onTap: (_) => setState(() {
                _sel = null;
                _follow = false;
              }),
              layers: [
                LivePinsLayer(
                  scooters: list,
                  trails: live.trails,
                  selected: _sel,
                  dim: widget.dim,
                  onTap: (id) => setState(() => _sel = id),
                ),
              ],
            ),
          ),
          // soft inner edge so the map sits in the panel
          IgnorePointer(
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: pal.line),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [pal.bg.withValues(alpha: 0.35), Colors.transparent, Colors.transparent, pal.bg.withValues(alpha: 0.45)],
                  stops: const [0, 0.18, 0.75, 1],
                ),
              ),
            ),
          ),
          PositionedDirectional(top: 14, start: 14, child: _Legend(live: live)),
          PositionedDirectional(
            top: 14,
            end: 14,
            child: Column(children: [
              HexIconButton(icon: Icons.add_rounded, size: 38, onTap: () => _map.move(_map.camera.center, _map.camera.zoom + 1)),
              const SizedBox(height: 6),
              HexIconButton(icon: Icons.remove_rounded, size: 38, onTap: () => _map.move(_map.camera.center, _map.camera.zoom - 1)),
              const SizedBox(height: 6),
              HexIconButton(icon: Icons.center_focus_strong_rounded, size: 38, onTap: () => _map.move(damascus, widget.zoom)),
            ]),
          ),
          AnimatedPositionedDirectional(
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutBack,
            start: 14,
            end: 14,
            bottom: sel == null ? -140 : 14,
            child: sel == null
                ? const SizedBox(height: 100)
                : _PickCard(
                    s: sel,
                    follow: _follow,
                    onFollow: () => setState(() => _follow = !_follow),
                    onOpen: () => widget.onOpen(sel.id),
                    onClose: () => setState(() {
                      _sel = null;
                      _follow = false;
                    }),
                  ),
          ),
        ]),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.live});
  final FleetLive live;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final items = [
      ('legend_riding', pal.volt, live.count((s) => s.rideId != null)),
      ('legend_free', pal.ion, live.count((s) => s.online && s.rideId == null && s.status == 'available' && s.errorCode == 0)),
      ('legend_charging', pal.mint, live.count((s) => s.status == 'charging')),
      ('legend_service', pal.copper, live.count((s) => s.status == 'maintenance')),
      ('legend_fault', pal.coral, live.count((s) => s.errorCode != 0)),
    ];
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(color: pal.glass, borderRadius: BorderRadius.circular(16), border: Border.all(color: pal.line)),
          child: Wrap(spacing: 12, runSpacing: 6, children: [
            for (final (k, c, n) in items)
              Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 9, height: 9, decoration: ShapeDecoration(color: c, shape: const HexBorder(corner: 0, pointy: true))),
                const SizedBox(width: 5),
                Text(k.tr(), style: T.label(pal.textDim, size: 11.5)),
                const SizedBox(width: 4),
                Text('$n', style: T.number(pal.text, size: 11.5, w: FontWeight.w700)),
              ]),
          ]),
        ),
      ),
    );
  }
}

class _PickCard extends StatelessWidget {
  const _PickCard({required this.s, required this.onOpen, required this.onClose, required this.follow, required this.onFollow});
  final LiveScooter s;
  final VoidCallback onOpen;
  final VoidCallback onClose;
  final bool follow;
  final VoidCallback onFollow;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final c = scooterColor(pal, s);
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: pal.glass, borderRadius: BorderRadius.circular(20), border: Border.all(color: c.withValues(alpha: 0.6))),
          child: Row(children: [
            HexBadge(icon: Icons.electric_scooter_rounded, color: c, size: 46),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Row(children: [
                  Text(s.serial, style: T.number(pal.text, size: 14, w: FontWeight.w700)),
                  if (s.nickname.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Flexible(child: Text(s.nickname, style: T.label(pal.textDim), overflow: TextOverflow.ellipsis)),
                  ],
                ]),
                const SizedBox(height: 6),
                Wrap(spacing: 10, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                  BatteryBar(pct: s.battery, width: 54),
                  Text('${s.speed.toStringAsFixed(1)} km/h', style: T.number(pal.textDim, size: 12)),
                  if (s.rider != null) Tag(s.rider!, color: pal.volt, icon: Icons.person_rounded),
                  if (s.errorCode != 0) Tag('E${s.errorCode}', color: pal.coral, icon: Icons.error_rounded),
                ]),
              ]),
            ),
            HexIconButton(icon: follow ? Icons.gps_fixed_rounded : Icons.gps_not_fixed_rounded, size: 40, color: follow ? pal.voltInk : null, tooltip: 'follow'.tr(), onTap: onFollow),
            const SizedBox(width: 6),
            HexIconButton(icon: Icons.open_in_full_rounded, size: 40, tooltip: 'open'.tr(), onTap: onOpen),
            const SizedBox(width: 6),
            HexIconButton(icon: Icons.close_rounded, size: 40, onTap: onClose),
          ]),
        ),
      ),
    );
  }
}
