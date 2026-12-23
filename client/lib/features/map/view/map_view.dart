import 'dart:async';
import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:emob_core/emob_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_preferences.dart';
import '../../../core/app/app_settings.dart';
import '../../../core/app/di.dart';
import '../../../core/app/ride_trail.dart';
import '../../../core/data/provider/ble_provider.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/rise_in.dart';
import '../../../core/widgets/emob_map.dart';
import '../../../core/widgets/kit.dart';
import '../bloc/map_cubit.dart';

/// Live map: the scooter with its heading, this ride's trail coloured by
/// speed, the operator's zones, other scooters around and the last parking
/// spot.
class MapView extends StatelessWidget {
  const MapView({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => MapCubit()..load(), child: const _MapBody());
}

class _MapBody extends StatefulWidget {
  const _MapBody();

  @override
  State<_MapBody> createState() => _MapBodyState();
}

class _MapBodyState extends State<_MapBody> with SingleTickerProviderStateMixin {
  final _map = MapController();
  bool _follow = true;
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1800))..repeat();
  StreamSubscription? _sub;

  @override
  void initState() {
    super.initState();
    final ble = context.read<BleProvider>();
    _sub = ble.frames.listen((_) {
      final g = ble.gps;
      if (_follow && g != null) {
        try {
          _map.move(ll(g), _map.camera.zoom);
        } catch (_) {}
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final ble = context.watch<BleProvider>();
    final data = context.watch<MapCubit>().state;
    final parked = instance<AppPreferences>().lastParked;
    final gps = ble.gps;
    final centre = gps != null ? ll(gps) : ll(CityGraph.center);
    final top = MediaQuery.paddingOf(context).top;
    final zone = gps == null
        ? null
        : data.zones.where((z) => z['type'] != ZoneType.serviceArea).where((z) => Geo.inPolygon(gps,
            [for (final p in (z['points'] as List)) [(p[0] as num).toDouble(), (p[1] as num).toDouble()]])).firstOrNull;

    return Scaffold(
      backgroundColor: pal.bg,
      body: Stack(children: [
        Positioned.fill(
          child: Listener(
            onPointerDown: (_) => setState(() => _follow = false),
            child: AnimatedBuilder(
              animation: _pulse,
              builder: (_, _) => EmobMap(
                controller: _map,
                center: centre,
                zoom: 16,
                zones: data.zones,
                polylines: speedPolylines(RideTrail.points, pal),
                markers: [
                  for (final s in data.scooters)
                    if ((s['id'] as num).toInt() != AppSettings.scooterId)
                      Marker(
                        point: LatLng((s['lat'] as num).toDouble(), (s['lng'] as num).toDouble()),
                        width: 22,
                        height: 22,
                        child: Opacity(opacity: 0.65, child: ScooterPin(heading: 0, color: pal.ion, size: 22)),
                      ),
                  if (parked != null && parked.length >= 2)
                    Marker(
                      point: LatLng(double.parse(parked[0]), double.parse(parked[1])),
                      width: 34,
                      height: 34,
                      child: Icon(Icons.local_parking_rounded, color: pal.copper, size: 26),
                    ),
                  if (gps != null)
                    Marker(point: ll(gps), width: 58, height: 58, child: ScooterPin(heading: ble.heading, pulse: _pulse.value, size: 58)),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          top: top + 10,
          left: 16,
          right: 16,
          child: Row(children: [
            HexIconButton(
              icon: Directionality.of(context) == ui.TextDirection.rtl ? Icons.arrow_forward_rounded : Icons.arrow_back_rounded,
              onTap: () => Navigator.of(context).maybePop(),
            ),
            const Spacer(),
            HexIconButton(
              icon: _follow ? Icons.my_location_rounded : Icons.location_searching_rounded,
              color: _follow ? pal.voltInk : null,
              tooltip: 'follow_scooter'.tr(),
              onTap: () {
                setState(() => _follow = true);
                if (gps != null) _map.move(ll(gps), 16.5);
              },
            ),
          ]),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: MediaQuery.paddingOf(context).bottom + 16,
          child: RiseIn(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: pal.glass,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: pal.line),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Row(children: [
                      Expanded(
                        child: Text(zone?['name'] as String? ?? 'in_service_area'.tr(), style: T.heading(pal.text)),
                      ),
                      Text('${(ble.frame?.currentSpeed ?? 0).toStringAsFixed(0)} ${'km_per_hour'.tr()}',
                          style: T.number(pal.text, size: 15, w: FontWeight.w700)),
                    ]),
                    const SizedBox(height: 4),
                    Text(
                      gps == null
                          ? 'waiting_for_gps'.tr()
                          : '${gps.lat.toStringAsFixed(5)}, ${gps.lng.toStringAsFixed(5)} · ${'trail_points'.tr(args: ['${RideTrail.points.length}'])}',
                      style: T.label(pal.textDim),
                    ),
                    if (data.error != null) ...[
                      const SizedBox(height: 6),
                      Text(data.error!, style: T.label(pal.coral)),
                    ],
                    const SizedBox(height: 12),
                    Wrap(spacing: 12, runSpacing: 6, children: [
                      _Legend(color: pal.ion, label: 'legend_slow'.tr()),
                      _Legend(color: pal.volt, label: 'legend_cruise'.tr()),
                      _Legend(color: pal.copper, label: 'legend_fast'.tr()),
                      _Legend(color: pal.coral, label: 'legend_restricted'.tr(), square: true),
                    ]),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.color, required this.label, this.square = false});
  final Color color;
  final String label;
  final bool square;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Container(
          width: square ? 10 : 16,
          height: square ? 10 : 4,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
      const SizedBox(width: 6),
      Text(label, style: T.label(pal.textDim, size: 11)),
    ]);
  }
}
