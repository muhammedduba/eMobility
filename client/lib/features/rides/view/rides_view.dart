import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/press.dart';
import '../../../core/widgets/kit.dart';
import '../../../core/widgets/route_glyph.dart';
import '../../resources/routes_manager.dart';
import '../bloc/rides_bloc.dart';

/// The rider's history: lifetime totals, then every ride as a card with the
/// shape of its route.
class RidesView extends StatelessWidget {
  const RidesView({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => RidesBloc()..add(LoadRides()),
        child: BlocBuilder<RidesBloc, RidesState>(builder: (context, state) {
          final pal = context.pal;
          if (state is RidesError) {
            return AppPage(title: 'my_rides'.tr(), children: [
              MessageView(
                icon: Icons.cloud_off_rounded,
                title: 'couldnt_load'.tr(),
                body: state.error.msg,
                actionLabel: 'try_again_now'.tr(),
                onAction: () => context.read<RidesBloc>().add(LoadRides()),
              ),
            ]);
          }
          if (state is! RidesLoaded) {
            return AppPage(title: 'my_rides'.tr(), children: const [
              SizedBox(height: 120),
              Center(child: HexSpinner(size: 48)),
            ]);
          }
          final s = state.stats;
          final rides = state.rides;
          final groups = <String, List<Map<String, dynamic>>>{};
          for (final r in rides) {
            final d = DateTime.parse(r['startedAt'] as String).toLocal();
            final key = DateFormat.yMMMMEEEEd(context.locale.languageCode).format(d);
            groups.putIfAbsent(key, () => []).add(r);
          }
          return AppPage(
            title: 'my_rides'.tr(),
            subtitle: 'rides_count'.tr(args: ['${s['rides']}']),
            children: [
              const SizedBox(height: 8),
              Panel(
                glow: pal.volt,
                child: Row(children: [
                  _Big(value: ((s['distanceM'] as num) / 1000).toStringAsFixed(1), unit: 'km'.tr(), label: 'distance'.tr()),
                  _Big(value: ((s['durationS'] as num) / 3600).toStringAsFixed(1), unit: 'h', label: 'time'.tr()),
                  _Big(
                      value: ((s['co2SavedG'] as num) / 1000).toStringAsFixed(1),
                      unit: 'kg',
                      label: 'co2_saved'.tr(),
                      color: pal.mint),
                ]),
              ),
              if (rides.isEmpty)
                MessageView(
                  icon: Icons.electric_scooter_outlined,
                  color: pal.voltInk,
                  title: 'no_rides_yet'.tr(),
                  body: 'no_rides_body'.tr(),
                ),
              for (final g in groups.entries) ...[
                SectionLabel(g.key),
                for (final r in g.value)
                  Padding(padding: const EdgeInsets.only(bottom: 10), child: _RideCard(ride: r)),
              ],
            ],
          );
        }),
      );
}

class _Big extends StatelessWidget {
  const _Big({required this.value, required this.unit, required this.label, this.color});
  final String value;
  final String unit;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Expanded(
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(value, style: T.number(color ?? pal.text, size: 24, w: FontWeight.w700)),
          const SizedBox(width: 3),
          Padding(padding: const EdgeInsets.only(bottom: 3), child: Text(unit, style: T.label(pal.textDim))),
        ]),
        const SizedBox(height: 4),
        Text(label, style: T.label(pal.textDim)),
      ]),
    );
  }
}

class _RideCard extends StatelessWidget {
  const _RideCard({required this.ride});
  final Map<String, dynamic> ride;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final start = DateTime.parse(ride['startedAt'] as String).toLocal();
    final pts = ((ride['preview'] as List?) ?? const [])
        .map((p) => [(p[0] as num).toDouble(), (p[1] as num).toDouble()])
        .toList();
    final active = ride['active'] == true;
    return Pressable(
      onTap: () => Navigator.of(context).pushNamed(Routes.rideDetailRoute, arguments: {'id': ride['id']}),
      child: Panel(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(color: pal.surface2, borderRadius: BorderRadius.circular(18)),
            child: RouteGlyph(points: pts, stroke: 2),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(DateFormat.Hm(context.locale.languageCode).format(start), style: T.number(pal.text, size: 15, w: FontWeight.w700)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('${ride['scooterNickname'] ?? ''} · ${ride['serialNumber'] ?? ''}',
                      style: T.label(pal.textDim), maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                if (active) StatusPill(label: 'live'.tr(), color: pal.mint),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                _Mini(Icons.route_rounded, '${((ride['distanceM'] as num) / 1000).toStringAsFixed(2)} ${'km'.tr()}'),
                _Mini(Icons.timer_outlined, '${((ride['durationS'] as num) / 60).round()} ${'minute'.tr()}'),
                _Mini(Icons.receipt_long_rounded, '${(ride['cost'] as num).toStringAsFixed(2)} ${ride['currency']}'),
              ]),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Mini extends StatelessWidget {
  const _Mini(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Expanded(
      child: Row(children: [
        Icon(icon, size: 14, color: pal.textFaint),
        const SizedBox(width: 4),
        Flexible(child: Text(text, style: T.label(pal.text, size: 11.5), maxLines: 1, overflow: TextOverflow.ellipsis)),
      ]),
    );
  }
}
