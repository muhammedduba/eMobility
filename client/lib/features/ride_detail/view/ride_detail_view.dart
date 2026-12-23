import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:emob_core/emob_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/press.dart';
import '../../../core/widgets/emob_map.dart';
import '../../../core/widgets/kit.dart';
import '../bloc/ride_detail_cubit.dart';

/// One past ride: the route on the map coloured by speed, a replay that
/// drives a marker along it, and the speed profile.
class RideDetailView extends StatelessWidget {
  const RideDetailView({super.key, required this.rideId});
  final int rideId;

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => RideDetailCubit(rideId)..load(),
        child: BlocBuilder<RideDetailCubit, RideDetailState>(builder: (context, s) {
          if (s.ride != null) return _Detail(ride: s.ride!);
          return AppPage(title: 'ride'.tr(), children: [
            if (s.error != null)
              MessageView(
                icon: Icons.cloud_off_rounded,
                title: 'couldnt_load'.tr(),
                body: s.error,
                actionLabel: 'try_again_now'.tr(),
                onAction: () => context.read<RideDetailCubit>().load(),
              )
            else ...const [SizedBox(height: 120), Center(child: HexSpinner(size: 48))],
          ]);
        }),
      );
}

class _Detail extends StatefulWidget {
  const _Detail({required this.ride});
  final Map<String, dynamic> ride;

  @override
  State<_Detail> createState() => _DetailState();
}

class _DetailState extends State<_Detail> with SingleTickerProviderStateMixin {
  late final List<TrackPoint> track = ((widget.ride['track'] as List?) ?? const [])
      .map((e) => TrackPoint.fromJson(e as List))
      .toList();
  late final AnimationController _replay = AnimationController(
      vsync: this, duration: Duration(milliseconds: (track.length * 90).clamp(3000, 20000)));
  final _map = MapController();

  @override
  void dispose() {
    _replay.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final r = widget.ride;
    final start = DateTime.parse(r['startedAt'] as String).toLocal();
    final pts = [for (final p in track) (LatLngD(p.lat, p.lng), p.speed)];
    final centre = pts.isEmpty ? CityGraph.center : pts[pts.length ~/ 2].$1;
    final maxSpeed = track.isEmpty ? 1.0 : track.map((e) => e.speed).reduce(math.max);

    return AppPage(
      title: DateFormat.MMMMEEEEd(context.locale.languageCode).add_Hm().format(start),
      subtitle: '${r['scooterNickname'] ?? ''} · ${r['serialNumber'] ?? ''}',
      children: [
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: SizedBox(
            height: 280,
            child: AnimatedBuilder(
              animation: _replay,
              builder: (_, _) {
                final i = track.isEmpty ? 0 : (_replay.value * (track.length - 1)).round();
                final at = track.isEmpty ? null : track[i];
                return Stack(children: [
                  EmobMap(
                    controller: _map,
                    center: ll(centre),
                    zoom: 14.5,
                    polylines: speedPolylines(pts, pal),
                    markers: [
                      if (pts.isNotEmpty)
                        Marker(point: ll(pts.first.$1), width: 16, height: 16, child: _Dot(color: pal.ion)),
                      if (pts.isNotEmpty)
                        Marker(point: ll(pts.last.$1), width: 16, height: 16, child: _Dot(color: pal.copper)),
                      if (at != null && _replay.value > 0)
                        Marker(
                          point: ll(LatLngD(at.lat, at.lng)),
                          width: 46,
                          height: 46,
                          child: ScooterPin(
                              heading: i + 1 < track.length
                                  ? Geo.bearing(LatLngD(at.lat, at.lng), LatLngD(track[i + 1].lat, track[i + 1].lng))
                                  : 0,
                              size: 46),
                        ),
                    ],
                  ),
                  if (at != null && _replay.value > 0)
                    Positioned(
                      top: 12,
                      left: 12,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(color: pal.glass, borderRadius: BorderRadius.circular(14)),
                        child: Text('${at.speed.toStringAsFixed(0)} ${'km_per_hour'.tr()} · ${(at.t / 60).toStringAsFixed(1)} ${'minute'.tr()}',
                            style: T.number(pal.text, size: 13)),
                      ),
                    ),
                ]);
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        Panel(
          padding: const EdgeInsets.fromLTRB(10, 10, 16, 10),
          child: Row(children: [
            Pressable(
              onTap: () {
                if (_replay.isAnimating) {
                  _replay.stop();
                } else {
                  _replay.forward(from: _replay.value >= 1 ? 0 : _replay.value);
                }
                setState(() {});
              },
              child: Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(color: pal.volt, borderRadius: BorderRadius.circular(15)),
                child: Icon(_replay.isAnimating ? Icons.pause_rounded : Icons.play_arrow_rounded, color: pal.onVolt),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 64,
                child: AnimatedBuilder(
                  animation: _replay,
                  builder: (_, _) => GestureDetector(
                    onHorizontalDragUpdate: (d) {
                      final box = context.findRenderObject() as RenderBox?;
                      if (box == null) return;
                      _replay.value = (_replay.value + d.delta.dx / (box.size.width - 100)).clamp(0, 1);
                    },
                    child: CustomPaint(painter: _ProfilePainter(track, maxSpeed, _replay.value, pal)),
                  ),
                ),
              ),
            ),
          ]),
        ),
        SectionLabel('summary'.tr()),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.9,
          children: [
            StatTile(label: 'distance'.tr(), value: ((r['distanceM'] as num) / 1000).toStringAsFixed(2), unit: 'km'.tr(), icon: Icons.route_rounded),
            StatTile(label: 'time'.tr(), value: '${((r['durationS'] as num) / 60).round()}', unit: 'minute'.tr(), icon: Icons.timer_outlined),
            StatTile(label: 'max_speed'.tr(), value: (r['maxSpeed'] as num).toStringAsFixed(1), unit: 'km_per_hour'.tr(), icon: Icons.speed_rounded),
            StatTile(label: 'avg_speed'.tr(), value: (r['avgSpeed'] as num).toStringAsFixed(1), unit: 'km_per_hour'.tr(), icon: Icons.av_timer_rounded),
            StatTile(label: 'battery_used'.tr(), value: '${(r['startBattery'] as num) - (r['endBattery'] as num)}', unit: '%', icon: Icons.battery_4_bar_rounded),
            StatTile(label: 'energy'.tr(), value: (r['energyWh'] as num).toStringAsFixed(1), unit: 'Wh', icon: Icons.bolt_rounded),
            StatTile(label: 'co2_saved'.tr(), value: (r['co2SavedG'] as num).toStringAsFixed(0), unit: 'g', icon: Icons.eco_outlined, color: pal.mint),
            StatTile(label: 'cost'.tr(), value: (r['cost'] as num).toStringAsFixed(2), unit: r['currency'] as String? ?? '', icon: Icons.receipt_long_rounded, color: pal.voltInk),
          ],
        ),
        if ((r['faults'] as List?)?.isNotEmpty ?? false) ...[
          const SizedBox(height: 10),
          Panel(
            color: pal.coral.withValues(alpha: 0.1),
            border: pal.coral.withValues(alpha: 0.5),
            child: Row(children: [
              Icon(Icons.warning_amber_rounded, color: pal.coral),
              const SizedBox(width: 10),
              Expanded(child: Text('faults_during_ride'.tr(args: [(r['faults'] as List).join(', ')]), style: T.body(pal.text, size: 13.5))),
            ]),
          ),
        ],
      ],
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color});
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
      decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: context.pal.bg, width: 3)));
}

class _ProfilePainter extends CustomPainter {
  _ProfilePainter(this.track, this.maxSpeed, this.progress, this.pal);
  final List<TrackPoint> track;
  final double maxSpeed;
  final double progress;
  final Palette pal;

  @override
  void paint(Canvas canvas, Size size) {
    if (track.length < 2) return;
    final path = Path();
    for (var i = 0; i < track.length; i++) {
      final x = i / (track.length - 1) * size.width;
      final y = size.height - 4 - (track[i].speed / math.max(maxSpeed, 1)) * (size.height - 10);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    final area = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(area, Paint()
      ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [pal.volt.withValues(alpha: 0.35), pal.volt.withValues(alpha: 0)]).createShader(Offset.zero & size));
    canvas.drawPath(path, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = pal.voltInk);
    final x = progress * size.width;
    canvas.drawLine(Offset(x, 0), Offset(x, size.height), Paint()
      ..color = pal.text
      ..strokeWidth = 1.2);
  }

  @override
  bool shouldRepaint(_ProfilePainter old) => old.progress != progress;
}
