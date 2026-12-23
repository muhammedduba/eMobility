import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/data/load/load_cubit.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/rolling_number.dart';
import '../../../core/widgets/charts.dart';
import '../../../core/widgets/dash_kit.dart';
import '../../../core/widgets/kit.dart';
import '../../resources/routes_manager.dart';
import '../../rides/repositories/rides_services.dart';
import '../../scooter_detail/widgets/side_panels.dart';
import '../bloc/ride_detail_cubit.dart';
import '../widgets/replay_map.dart';

class RideDetailView extends StatelessWidget {
  const RideDetailView({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => RideDetailCubit(id)..load(), child: const _Body());
}

class _Body extends StatefulWidget {
  const _Body();

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> with SingleTickerProviderStateMixin {
  late final AnimationController _play = AnimationController(vsync: this, duration: const Duration(seconds: 20), value: 1);
  int _rate = 1;

  @override
  void dispose() {
    _play.dispose();
    super.dispose();
  }

  void _toggle(double rideSeconds) {
    if (_play.isAnimating) {
      _play.stop();
    } else {
      // a ride replays in about 20 s at 1×, faster at 4× and 16×
      final base = (rideSeconds / 30).clamp(8, 40);
      _play.duration = Duration(milliseconds: (base * 1000 / _rate).round());
      if (_play.value >= 1) _play.value = 0;
      _play.forward();
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return LoadBuilder<RideDetailCubit>(builder: (context, c, state) {
      final pal = context.pal;
      final r = c.ride;
      final track = c.track;
      final active = r['active'] == true;
      final at = DateTime.tryParse(r['startedAt'] as String? ?? '')?.toLocal();
      final end = DateTime.tryParse(r['endedAt'] as String? ?? '')?.toLocal();
      final secs = ((r['durationS'] as num?) ?? 0).toDouble();
      final faults = ((r['faults'] as List?) ?? const []).map((e) => (e as num).toInt()).toList();
      final wide = MediaQuery.sizeOf(context).width >= 1180;
      return AnimatedBuilder(
        animation: _play,
        builder: (context, _) {
          final t = _play.value;
          final (_, _, idx) = _ReplayAt.at(track, t);
          final p = track.isEmpty ? null : track[idx];
          final elapsed = track.isEmpty ? 0 : ((track.last[0] - track.first[0]) * t).round();
          final mapPanel = Panel(
            padding: const EdgeInsets.all(6),
            child: Column(children: [
              ReplayMap(track: track, t: t, height: wide ? 470 : 360),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 4),
                child: Row(children: [
                  HexIconButton(
                    icon: _play.isAnimating ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: pal.voltInk,
                    tooltip: 'replay'.tr(),
                    onTap: track.length < 2 ? null : () => _toggle(secs),
                  ),
                  Expanded(
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(activeTrackColor: pal.volt, inactiveTrackColor: pal.line, thumbColor: pal.volt, trackHeight: 4),
                      child: Slider(value: t, onChanged: (v) {
                        _play.stop();
                        _play.value = v;
                        setState(() {});
                      }),
                    ),
                  ),
                  for (final k in [1, 4, 16])
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 4),
                      child: ChoiceChip(
                        label: Text('$k×'),
                        selected: _rate == k,
                        showCheckmark: false,
                        labelStyle: T.number(_rate == k ? pal.onVolt : pal.textDim, size: 11.5),
                        selectedColor: pal.volt,
                        backgroundColor: pal.surface2,
                        side: BorderSide(color: pal.line),
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => setState(() => _rate = k),
                      ),
                    ),
                ]),
              ),
            ]),
          );
          final readout = Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SectionLabel('at_this_moment'.tr()),
              Row(children: [
                Expanded(child: _Read(label: 'elapsed'.tr(), value: '${(elapsed ~/ 60).toString().padLeft(2, '0')}:${(elapsed % 60).toString().padLeft(2, '0')}')),
                Expanded(child: _Read(label: 'speed'.tr(), value: (p?[3] ?? 0).toStringAsFixed(1), unit: 'km/h')),
                Expanded(child: _Read(label: 'battery'.tr(), value: '${(p?[4] ?? 0).round()}', unit: '%')),
              ]),
              const SizedBox(height: 14),
              Text('speed_profile'.tr(), style: T.label(pal.textDim)),
              const SizedBox(height: 6),
              Sparkline(values: [for (final q in track) q[3]], cursor: t, height: 90),
              const SizedBox(height: 12),
              Text('battery_profile'.tr(), style: T.label(pal.textDim)),
              const SizedBox(height: 6),
              Sparkline(values: [for (final q in track) q[4]], cursor: t, height: 60, color: pal.mint, minZero: false),
            ]),
          );
          final facts = Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SectionLabel('ride_facts'.tr()),
              InfoLine('rider'.tr(), r['riderName'] as String? ?? '', mono: false),
              InfoLine('scooter'.tr(), r['serialNumber'] as String? ?? ''),
              InfoLine('started'.tr(), at == null ? '' : DateFormat('d MMM y · HH:mm:ss', context.locale.toString()).format(at)),
              InfoLine('ended'.tr(), end == null ? '—' : DateFormat('HH:mm:ss', context.locale.toString()).format(end)),
              InfoLine('duration'.tr(), 'min_value'.tr(args: [(secs / 60).toStringAsFixed(1)])),
              InfoLine('distance'.tr(), 'km_value'.tr(args: [(((r['distanceM'] as num?) ?? 0) / 1000).toStringAsFixed(2)])),
              InfoLine('avg_speed'.tr(), '${((r['avgSpeed'] as num?) ?? 0).toStringAsFixed(1)} km/h'),
              InfoLine('max_speed'.tr(), '${((r['maxSpeed'] as num?) ?? 0).toStringAsFixed(1)} km/h'),
              InfoLine('energy'.tr(), '${((r['energyWh'] as num?) ?? 0).toStringAsFixed(1)} Wh'),
              InfoLine('battery_used'.tr(), '${r['startBattery']}% → ${r['endBattery']}%'),
              InfoLine('co2_saved'.tr(), '${((r['co2SavedG'] as num?) ?? 0).toStringAsFixed(0)} g'),
              InfoLine('cost'.tr(), active ? '—' : '${((r['cost'] as num?) ?? 0).toStringAsFixed(2)} ${r['currency'] ?? ''}'),
              if ((r['endedBy'] as String? ?? '').isNotEmpty) InfoLine('ended_by'.tr(), 'ended_by_${r['endedBy']}'.tr(), mono: false),
              if (faults.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(spacing: 6, runSpacing: 6, children: [for (final f in faults) Tag('E$f', color: pal.coral, icon: Icons.error_rounded)]),
              ],
            ]),
          );
          return DashPage(
            back: true,
            title: 'ride_title'.tr(args: ['${r['id'] ?? ''}']),
            subtitle: [r['riderName'] ?? '', r['serialNumber'] ?? ''].join(' · '),
            actions: [
              if (active) StatusPill(label: 'riding_now'.tr(), color: pal.volt),
              GhostButton(
                label: 'open_scooter'.tr(),
                icon: Icons.electric_scooter_rounded,
                onTap: () => DashNav.scooter(context, (r['scooterId'] as num).toInt()),
              ),
              if (active)
                VoltButton(
                  label: 'end_ride'.tr(),
                  icon: Icons.stop_circle_rounded,
                  expand: false,
                  color: pal.coral,
                  textColor: Colors.white,
                  onTap: () async {
                    final ok = await confirmDialog(context, title: 'end_ride_q'.tr(), body: 'end_ride_body'.tr(args: [r['riderName'] as String? ?? '']), confirm: 'end_ride'.tr());
                    if (ok && context.mounted) await c.act(context, RidesServices.end((r['id'] as num).toInt()), done: 'ride_ended'.tr());
                  },
                ),
            ],
            children: [
              wide
                  ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(flex: 3, child: Column(children: [mapPanel, const SizedBox(height: 14), readout])),
                      const SizedBox(width: 14),
                      Expanded(flex: 2, child: facts),
                    ])
                  : Column(children: [mapPanel, const SizedBox(height: 14), readout, const SizedBox(height: 14), facts]),
            ],
          );
        },
      );
    });
  }
}

class _ReplayAt {
  static (Object, double, int) at(List<List<double>> track, double t) {
    if (track.length < 2) return (0, 0, 0);
    final total = track.last[0] - track.first[0];
    final target = track.first[0] + total * t.clamp(0, 1);
    var i = 0;
    while (i < track.length - 1 && track[i + 1][0] <= target) {
      i++;
    }
    return (0, 0, i);
  }
}

class _Read extends StatelessWidget {
  const _Read({required this.label, required this.value, this.unit = ''});
  final String label;
  final String value;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: T.label(pal.textDim, size: 11.5)),
      const SizedBox(height: 4),
      Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        RollingText(value, style: T.number(pal.text, size: 24, w: FontWeight.w700)),
        const SizedBox(width: 4),
        Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(unit, style: T.label(pal.textFaint))),
      ]),
    ]);
  }
}
