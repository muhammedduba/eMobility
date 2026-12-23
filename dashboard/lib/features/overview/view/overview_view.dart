import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_settings.dart';
import '../../../core/data/live/fleet_live.dart';
import '../../../core/data/load/load_cubit.dart';
import '../../../core/design/palette.dart';
import '../../../core/widgets/charts.dart';
import '../../../core/widgets/dash_kit.dart';
import '../../../core/widgets/fleet_map.dart';
import '../../../core/widgets/kit.dart';
import '../../resources/routes_manager.dart';
import '../../shell/models/section.dart';
import '../../shell/widgets/shell_scope.dart';
import '../bloc/overview_cubit.dart';
import '../widgets/activity_feed.dart';

class OverviewView extends StatelessWidget {
  const OverviewView({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => OverviewCubit()..load(), child: const _Body());
}

class _Body extends StatelessWidget {
  const _Body();

  String _greeting() {
    final h = DateTime.now().hour;
    return h < 12 ? 'good_morning' : (h < 18 ? 'good_afternoon' : 'good_evening');
  }

  @override
  Widget build(BuildContext context) {
    return LoadBuilder<OverviewCubit>(builder: (context, c, state) {
      final pal = context.pal;
      final o = c.overview;
      final live = context.watch<FleetLive>();
      final go = ShellScope.of(context).go;
      final cur = o['currency'] as String? ?? 'USD';
      final name = (AppSettings.user?['firstName'] as String?) ?? '';
      final days = ((o['days'] as List?) ?? const []).cast<Map<String, dynamic>>();
      final byStatus = ((o['byStatus'] as Map?) ?? const {}).cast<String, dynamic>();
      final riding = live.count((s) => s.rideId != null);
      final online = live.count((s) => s.online);
      final faults = live.count((s) => s.errorCode != 0);
      final avgBattery = live.scooters.isEmpty ? 0 : live.scooters.values.fold<int>(0, (a, s) => a + s.battery) ~/ live.scooters.length;
      final wide = MediaQuery.sizeOf(context).width >= 1280;

      final kpis = AutoGrid(minWidth: 300, children: [
        KpiTile(
          label: 'kpi_online'.tr(),
          value: '$online',
          unit: '/ ${live.scooters.length}',
          icon: Icons.sensors_rounded,
          color: pal.mint,
          hint: 'kpi_online_hint'.tr(),
          onTap: () => go(Section.fleet),
        ),
        KpiTile(
          label: 'kpi_riding'.tr(),
          value: '$riding',
          icon: Icons.electric_scooter_rounded,
          color: pal.voltInk,
          hint: 'kpi_riding_hint'.tr(),
          onTap: () => go(Section.rides, arg: 'active'),
        ),
        KpiTile(
          label: 'kpi_rides_today'.tr(),
          value: '${o['ridesToday'] ?? 0}',
          icon: Icons.route_rounded,
          color: pal.ion,
          hint: 'km_value'.tr(args: [((o['distanceTodayKm'] as num?) ?? 0).toStringAsFixed(1)]),
          onTap: () => go(Section.rides),
        ),
        KpiTile(
          label: 'kpi_revenue_today'.tr(),
          value: ((o['revenueToday'] as num?) ?? 0).toStringAsFixed(2),
          unit: cur,
          icon: Icons.payments_rounded,
          color: pal.copper,
        ),
        KpiTile(
          label: 'kpi_avg_battery'.tr(),
          value: '$avgBattery',
          unit: '%',
          icon: Icons.battery_5_bar_rounded,
          color: pal.battery(avgBattery),
          hint: 'kpi_low_hint'.tr(args: ['${o['lowBattery'] ?? 0}']),
          onTap: () => go(Section.fleet, arg: 'low'),
        ),
        KpiTile(
          label: 'kpi_faults'.tr(),
          value: '$faults',
          icon: Icons.car_crash_rounded,
          color: faults > 0 ? pal.coral : pal.mint,
          hint: 'kpi_unread_hint'.tr(args: ['${live.unreadAlerts}']),
          onTap: () => go(Section.fleet, arg: 'fault'),
        ),
        KpiTile(
          label: 'kpi_co2'.tr(),
          value: ((o['co2SavedKg'] as num?) ?? 0).toStringAsFixed(1),
          unit: 'kg',
          icon: Icons.eco_rounded,
          color: pal.mint,
          hint: 'kpi_co2_hint'.tr(),
        ),
        KpiTile(
          label: 'kpi_riders'.tr(),
          value: '${o['riders'] ?? 0}',
          icon: Icons.people_alt_rounded,
          color: pal.ion,
          onTap: () => go(Section.riders),
        ),
      ]);

      final map = Panel(
        padding: const EdgeInsets.all(6),
        child: FleetMap(zones: c.zones, height: wide ? 520 : 440, onOpen: (id) => DashNav.scooter(context, id)),
      );
      final feed = Panel(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SectionLabel('live_activity'.tr(), trailing: StatusPill(label: 'live'.tr(), color: pal.mint)),
          SizedBox(
            height: wide ? 452 : null,
            child: wide
                ? SingleChildScrollView(child: ActivityFeed(onScooter: (id) => DashNav.scooter(context, id)))
                : ActivityFeed(max: 8, onScooter: (id) => DashNav.scooter(context, id)),
          ),
        ]),
      );

      final bars = Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SectionLabel('rides_14_days'.tr()),
          CellBars(
            values: [for (final d in days) ((d['rides'] as num?) ?? 0).toDouble()],
            labels: [for (final d in days) DateFormat.d(context.locale.toString()).format(DateTime.parse(d['day'] as String))],
            height: 200,
          ),
        ]),
      );
      final ring = Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SectionLabel('fleet_status'.tr()),
          StatusRing(
            centerLabel: 'scooters'.tr(),
            parts: [
              RingPart('status_available'.tr(), (byStatus['available'] as num?)?.toInt() ?? 0, pal.ion),
              RingPart('status_inUse'.tr(), (byStatus['inUse'] as num?)?.toInt() ?? 0, pal.volt),
              RingPart('status_charging'.tr(), (byStatus['charging'] as num?)?.toInt() ?? 0, pal.mint),
              RingPart('status_maintenance'.tr(), (byStatus['maintenance'] as num?)?.toInt() ?? 0, pal.copper),
              RingPart('status_offline'.tr(), ((byStatus['offline'] as num?)?.toInt() ?? 0) + ((byStatus['retired'] as num?)?.toInt() ?? 0), pal.textFaint),
            ],
          ),
        ]),
      );
      final heat = Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SectionLabel('busy_hours'.tr()),
          HexHeat(values: ((o['hours'] as List?) ?? const []).map((e) => (e as num).toInt()).toList(), unit: 'rides_unit'.tr()),
        ]),
      );
      final bands = Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SectionLabel('battery_bands'.tr()),
          BatteryBands(buckets: ((o['batteryBuckets'] as List?) ?? const []).map((e) => (e as num).toInt()).toList()),
        ]),
      );
      final revenue = Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SectionLabel('revenue_14_days'.tr()),
          CellBars(
            values: [for (final d in days) ((d['revenue'] as num?) ?? 0).toDouble()],
            labels: [for (final d in days) DateFormat.d(context.locale.toString()).format(DateTime.parse(d['day'] as String))],
            color: pal.copper,
            format: (v) => v.toStringAsFixed(1),
            height: 160,
          ),
        ]),
      );

      Widget pair(Widget a, Widget b, {int fa = 3, int fb = 2}) => wide
          ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(flex: fa, child: a),
              const SizedBox(width: 14),
              Expanded(flex: fb, child: b),
            ])
          : Column(children: [a, const SizedBox(height: 14), b]);

      return DashPage(
        title: name.isEmpty ? _greeting().tr(args: ['']).trim() : _greeting().tr(args: [name]),
        subtitle: 'overview_sub'.tr(args: ['$riding', '${live.scooters.length}']),
        actions: [
          GhostButton(label: 'open_fleet'.tr(), icon: Icons.electric_scooter_rounded, onTap: () => go(Section.fleet)),
        ],
        children: [
          kpis,
          const SizedBox(height: 14),
          wide
              ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(flex: 3, child: map),
                  const SizedBox(width: 14),
                  Expanded(flex: 1, child: feed),
                ])
              : Column(children: [map, const SizedBox(height: 14), feed]),
          const SizedBox(height: 14),
          pair(bars, ring),
          const SizedBox(height: 14),
          pair(heat, bands, fa: 1, fb: 1),
          const SizedBox(height: 14),
          revenue,
        ],
      );
    });
  }
}
