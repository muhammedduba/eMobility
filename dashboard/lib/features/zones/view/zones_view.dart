import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:emob_core/emob_core.dart' show ZoneType;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';

import '../../../core/data/live/fleet_live.dart';
import '../../../core/data/load/load_cubit.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/press.dart';
import '../../../core/widgets/dash_kit.dart';
import '../../../core/widgets/emob_map.dart';
import '../../../core/widgets/fleet_map.dart';
import '../../../core/widgets/hex.dart';
import '../../../core/widgets/kit.dart';
import '../../../core/widgets/live_pins.dart';
import '../bloc/zones_cubit.dart';
import '../repositories/zones_services.dart';

class ZonesView extends StatelessWidget {
  const ZonesView({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => ZonesCubit()..load(), child: const _Body());
}

class _Draft {
  _Draft({this.id, this.name = '', this.type = ZoneType.slow, this.speedCap = 10, List<LatLng>? points}) : points = points ?? [];
  int? id;
  String name;
  String type;
  double speedCap;
  final List<LatLng> points;
}

class _Body extends StatefulWidget {
  const _Body();

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  final _map = MapController();
  int? _sel;
  _Draft? _draft;
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _focus(Map<String, dynamic> z) {
    final pts = [for (final p in (z['points'] as List)) LatLng((p[0] as num).toDouble(), (p[1] as num).toDouble())];
    if (pts.isEmpty) return;
    try {
      _map.fitCamera(CameraFit.bounds(bounds: LatLngBounds.fromPoints(pts), padding: const EdgeInsets.all(60)));
    } catch (_) {}
  }

  void _startDraft([Map<String, dynamic>? z]) {
    setState(() {
      _draft = z == null
          ? _Draft()
          : _Draft(
              id: (z['id'] as num).toInt(),
              name: z['name'] as String? ?? '',
              type: z['type'] as String? ?? ZoneType.slow,
              speedCap: ((z['speedCap'] as num?) ?? 10).toDouble(),
              points: [for (final p in (z['points'] as List)) LatLng((p[0] as num).toDouble(), (p[1] as num).toDouble())],
            );
      _name.text = _draft!.name;
    });
  }

  Future<void> _save(ZonesCubit c) async {
    final d = _draft!;
    if (d.points.length < 3) {
      showMessage(context, message: 'zone_need_points'.tr(), isError: true);
      return;
    }
    final body = {
      if (d.id != null) 'id': d.id,
      'name': _name.text.trim().isEmpty ? 'zone_untitled'.tr() : _name.text.trim(),
      'type': d.type,
      'speedCap': d.type == ZoneType.slow ? d.speedCap : 0,
      'points': [for (final p in d.points) [p.latitude, p.longitude]],
      'active': true,
    };
    final r = await c.act(context, d.id == null ? ZonesServices.add(body) : ZonesServices.update(body), done: 'zone_saved'.tr());
    if (r != null && mounted) setState(() => _draft = null);
  }

  @override
  Widget build(BuildContext context) {
    return LoadBuilder<ZonesCubit>(builder: (context, c, state) {
      final pal = context.pal;
      final live = context.watch<FleetLive>();
      final zones = c.zones;
      final d = _draft;
      final wide = MediaQuery.sizeOf(context).width >= 1100;
      final shown = [
        for (final z in zones)
          if (d?.id != z['id']) z,
      ];
      final map = ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          height: wide ? MediaQuery.sizeOf(context).height - 190 : 460,
          child: Stack(children: [
            EmobMap(
              center: damascus,
              zoom: 13.6,
              controller: _map,
              zones: shown,
              onTap: d == null ? null : (p) => setState(() => d.points.add(p)),
              polylines: [
                if (_sel != null && d == null)
                  for (final z in zones.where((z) => z['id'] == _sel))
                    Polyline(
                      points: [
                        for (final p in (z['points'] as List)) LatLng((p[0] as num).toDouble(), (p[1] as num).toDouble()),
                        LatLng(((z['points'] as List).first[0] as num).toDouble(), ((z['points'] as List).first[1] as num).toDouble()),
                      ],
                      color: pal.volt,
                      strokeWidth: 4,
                    ),
              ],
              layers: [
                LivePinsLayer(scooters: live.scooters.values.toList(), trails: const {}, dim: (_) => d != null),
                if (d != null) ...[
                  PolygonLayer(polygons: [
                    if (d.points.length >= 3)
                      Polygon(
                        points: d.points,
                        color: EmobMap.zoneColor(pal, d.type).withValues(alpha: 0.22),
                        borderColor: EmobMap.zoneColor(pal, d.type),
                        borderStrokeWidth: 2.5,
                      ),
                  ]),
                  PolylineLayer(polylines: [
                    if (d.points.length >= 2 && d.points.length < 3)
                      Polyline(points: d.points, color: EmobMap.zoneColor(pal, d.type), strokeWidth: 2.5, pattern: StrokePattern.dashed(segments: const [8, 6])),
                  ]),
                  MarkerLayer(markers: [
                    for (var i = 0; i < d.points.length; i++)
                      Marker(
                        point: d.points[i],
                        width: 26,
                        height: 26,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0, end: 1),
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.elasticOut,
                          builder: (_, s, child) => Transform.scale(scale: s, child: child),
                          child: GestureDetector(
                            onTap: () => setState(() => d.points.removeAt(i)),
                            child: Container(
                              decoration: ShapeDecoration(
                                color: i == 0 ? pal.volt : pal.bg,
                                shape: HexBorder(pointy: true, corner: 3, side: BorderSide(color: EmobMap.zoneColor(pal, d.type), width: 2.5)),
                              ),
                              alignment: Alignment.center,
                              child: Text('${i + 1}', style: T.number(i == 0 ? pal.onVolt : pal.text, size: 9.5, w: FontWeight.w700)),
                            ),
                          ),
                        ),
                      ),
                  ]),
                ],
              ],
            ),
            IgnorePointer(child: Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), border: Border.all(color: pal.line)))),
            if (d != null)
              PositionedDirectional(
                top: 14,
                start: 14,
                end: 14,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                    decoration: BoxDecoration(color: pal.glass, borderRadius: BorderRadius.circular(14), border: Border.all(color: pal.volt.withValues(alpha: 0.6))),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(Icons.touch_app_rounded, size: 16, color: pal.voltInk),
                      const SizedBox(width: 8),
                      Text('zone_draw_hint'.tr(args: ['${d.points.length}']), style: T.label(pal.text, size: 12.5)),
                    ]),
                  ),
                ),
              ),
          ]),
        ),
      );

      final side = d != null ? _editor(context, c, d) : _list(context, c, zones);
      return DashPage(
        title: 'nav_zones'.tr(),
        subtitle: 'zones_sub'.tr(args: ['${zones.length}']),
        actions: [
          if (d == null)
            VoltButton(label: 'draw_zone'.tr(), icon: Icons.draw_rounded, expand: false, onTap: () => _startDraft()),
        ],
        children: [
          wide
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SizedBox(width: 360, child: AnimatedSwitcher(duration: const Duration(milliseconds: 300), child: KeyedSubtree(key: ValueKey(d == null), child: side))),
                  const SizedBox(width: 14),
                  Expanded(child: Panel(padding: const EdgeInsets.all(6), child: map)),
                ])
              : Column(children: [Panel(padding: const EdgeInsets.all(6), child: map), const SizedBox(height: 14), side]),
        ],
      );
    });
  }

  Widget _list(BuildContext context, ZonesCubit c, List<Map<String, dynamic>> zones) {
    final pal = context.pal;
    return Column(children: [
      for (final z in zones)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: HoverPanel(
            glow: EmobMap.zoneColor(pal, z['type'] as String),
            padding: const EdgeInsets.all(14),
            onTap: () {
              setState(() => _sel = (z['id'] as num).toInt());
              _focus(z);
            },
            child: Row(children: [
              HexBadge(icon: _icon(z['type'] as String), color: EmobMap.zoneColor(pal, z['type'] as String), size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(z['name'] as String? ?? '', style: T.heading(z['active'] == false ? pal.textFaint : pal.text, size: 14)),
                  const SizedBox(height: 2),
                  Text(
                    [
                      'zone_${z['type']}'.tr(),
                      if (z['type'] == ZoneType.slow) '${((z['speedCap'] as num?) ?? 0).round()} km/h',
                      'points_value'.tr(args: ['${(z['points'] as List).length}']),
                    ].join(' · '),
                    style: T.label(pal.textDim, size: 11.5),
                  ),
                ]),
              ),
              Switch(
                value: z['active'] != false,
                activeThumbColor: pal.onVolt,
                activeTrackColor: pal.volt,
                onChanged: (v) => c.act(context, ZonesServices.update({...z, 'active': v})),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert_rounded, color: pal.textDim, size: 20),
                color: pal.surface,
                onSelected: (k) async {
                  if (k == 'edit') _startDraft(z);
                  if (k == 'delete') {
                    final ok = await confirmDialog(context, title: 'delete_zone_q'.tr(), body: z['name'] as String? ?? '', confirm: 'delete'.tr());
                    if (ok && context.mounted) await c.act(context, ZonesServices.delete((z['id'] as num).toInt()), done: 'deleted'.tr());
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'edit', child: Text('edit_shape'.tr(), style: T.body(pal.text))),
                  PopupMenuItem(value: 'delete', child: Text('delete'.tr(), style: T.body(pal.coral))),
                ],
              ),
            ]),
          ),
        ),
    ]);
  }

  IconData _icon(String type) => switch (type) {
        ZoneType.serviceArea => Icons.public_rounded,
        ZoneType.slow => Icons.slow_motion_video_rounded,
        ZoneType.noParking => Icons.local_parking_rounded,
        _ => Icons.do_not_disturb_on_rounded,
      };

  Widget _editor(BuildContext context, ZonesCubit c, _Draft d) {
    final pal = context.pal;
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(d.id == null ? 'new_zone'.tr() : 'edit_zone'.tr(), style: T.title(pal.text, size: 20)),
        const SizedBox(height: 14),
        TextField(
          controller: _name,
          style: T.body(pal.text),
          decoration: InputDecoration(
            labelText: 'zone_name'.tr(),
            filled: true,
            fillColor: pal.surface2.withValues(alpha: 0.5),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 14),
        Text('zone_type'.tr(), style: T.label(pal.textDim)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final t in ZoneType.all)
            Pressable(
              onTap: () => setState(() => d.type = t),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  color: d.type == t ? EmobMap.zoneColor(pal, t).withValues(alpha: 0.22) : pal.surface2.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: d.type == t ? EmobMap.zoneColor(pal, t) : pal.line),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(_icon(t), size: 16, color: EmobMap.zoneColor(pal, t)),
                  const SizedBox(width: 6),
                  Text('zone_$t'.tr(), style: T.label(pal.text, size: 12.5)),
                ]),
              ),
            ),
        ]),
        const SizedBox(height: 10),
        Text('zone_${d.type}_hint'.tr(), style: T.label(pal.textFaint, size: 11.5)),
        AnimatedSize(
          duration: const Duration(milliseconds: 260),
          child: d.type == ZoneType.slow
              ? Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Text('speed_cap'.tr(), style: T.label(pal.textDim)),
                      const Spacer(),
                      Text('${d.speedCap.round()} km/h', style: T.number(pal.copper, size: 13, w: FontWeight.w700)),
                    ]),
                    Slider(
                      min: 5,
                      max: 20,
                      divisions: 15,
                      value: d.speedCap.clamp(5, 20),
                      activeColor: pal.copper,
                      onChanged: (v) => setState(() => d.speedCap = v),
                    ),
                  ]),
                )
              : const SizedBox(width: double.infinity),
        ),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: GhostButton(label: 'undo_point'.tr(), icon: Icons.undo_rounded, onTap: d.points.isEmpty ? null : () => setState(() => d.points.removeLast()))),
          const SizedBox(width: 8),
          Expanded(child: GhostButton(label: 'clear'.tr(), icon: Icons.layers_clear_rounded, onTap: d.points.isEmpty ? null : () => setState(d.points.clear))),
        ]),
        const SizedBox(height: 10),
        VoltButton(label: 'save_zone'.tr(), icon: Icons.check_rounded, busy: c.state.busy, onTap: () => _save(c)),
        const SizedBox(height: 8),
        TextButton(onPressed: () => setState(() => _draft = null), child: Text('cancel'.tr(), style: T.label(pal.textDim, size: 13))),
      ]),
    );
  }
}
