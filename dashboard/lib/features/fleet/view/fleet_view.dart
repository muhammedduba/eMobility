import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/data/live/fleet_live.dart';
import '../../../core/data/load/load_cubit.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/press.dart';
import '../../../core/widgets/dash_kit.dart';
import '../../../core/widgets/fleet_map.dart';
import '../../../core/widgets/kit.dart';
import '../../../core/widgets/live_pins.dart';
import '../../resources/routes_manager.dart';
import '../bloc/fleet_cubit.dart';
import '../repositories/fleet_services.dart';
import '../widgets/scooter_card.dart';
import '../widgets/scooter_form.dart';

class FleetView extends StatelessWidget {
  const FleetView({super.key, this.initialFilter});
  final String? initialFilter;

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => FleetCubit()..load(), child: _Body(initialFilter: initialFilter));
}

enum _Mode { grid, table, map }

class _Body extends StatefulWidget {
  const _Body({this.initialFilter});
  final String? initialFilter;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  late String _filter = widget.initialFilter ?? 'all';
  String _q = '';
  _Mode _mode = _Mode.grid;

  bool _match(Map<String, dynamic> info, LiveScooter? s) {
    final status = s?.status ?? info['status'] as String? ?? '';
    final ok = switch (_filter) {
      'riding' => s?.rideId != null,
      'available' => status == 'available' && (s?.errorCode ?? 0) == 0,
      'charging' => status == 'charging',
      'maintenance' => status == 'maintenance',
      'offline' => !(s?.online ?? false) || status == 'offline' || status == 'retired',
      'low' => (s?.battery ?? 100) <= 25,
      'fault' => (s?.errorCode ?? 0) != 0,
      _ => true,
    };
    if (!ok) return false;
    final q = _q.trim().toLowerCase();
    if (q.isEmpty) return true;
    return [info['serialNumber'], info['nickname'], info['mac'], info['organization'], s?.rider]
        .any((v) => (v as String? ?? '').toLowerCase().contains(q));
  }

  @override
  Widget build(BuildContext context) {
    return LoadBuilder<FleetCubit>(builder: (context, c, state) {
      final pal = context.pal;
      final live = context.watch<FleetLive>();
      final all = c.scooters..sort((a, b) => (a['serialNumber'] as String).compareTo(b['serialNumber'] as String));
      final list = all.where((i) => _match(i, live.scooters[(i['id'] as num).toInt()])).toList();
      final filters = [
        ('all', '${'f_all'.tr()} ${all.length}'),
        ('riding', 'f_riding'.tr()),
        ('available', 'f_available'.tr()),
        ('charging', 'f_charging'.tr()),
        ('maintenance', 'f_maintenance'.tr()),
        ('offline', 'f_offline'.tr()),
        ('low', 'f_low'.tr()),
        ('fault', 'f_fault'.tr()),
      ];
      final Widget body = switch (_mode) {
        _Mode.grid => AutoGrid(minWidth: 270, children: [
            for (final i in list)
              ScooterCard(
                key: ValueKey(i['id']),
                info: i,
                live: live.scooters[(i['id'] as num).toInt()],
                onTap: () => DashNav.scooter(context, (i['id'] as num).toInt()),
              ),
          ]),
        _Mode.table => LiteTable(
            columns: ['serial_number'.tr(), 'status'.tr(), 'battery'.tr(), 'speed'.tr(), 'rider'.tr(), 'firmware'.tr(), 'organization'.tr()],
            flex: const [3, 2, 3, 2, 3, 2, 3],
            onTap: (r) => DashNav.scooter(context, (list[r]['id'] as num).toInt()),
            rows: [
              for (final i in list)
                () {
                  final s = live.scooters[(i['id'] as num).toInt()];
                  final col = s == null ? pal.textFaint : scooterColor(pal, s);
                  return [
                    Text(i['serialNumber'] as String, style: T.number(pal.text, size: 13, w: FontWeight.w700)),
                    Tag('status_${s?.status ?? i['status']}'.tr(), color: col),
                    BatteryBar(pct: s?.battery ?? 0, width: 56),
                    Text((s?.speed ?? 0).toStringAsFixed(1), style: T.number(pal.text, size: 13)),
                    Text(s?.rider ?? '—', style: T.body(pal.textDim, size: 13), overflow: TextOverflow.ellipsis),
                    Text(s?.firmware ?? i['firmware'] as String? ?? '', style: T.number(pal.textDim, size: 12)),
                    Text(i['organization'] as String? ?? '', style: T.body(pal.textDim, size: 13), overflow: TextOverflow.ellipsis),
                  ];
                }(),
            ],
          ),
        _Mode.map => Panel(
            padding: const EdgeInsets.all(6),
            child: FleetMap(
              zones: c.zones,
              height: MediaQuery.sizeOf(context).height - 300,
              onOpen: (id) => DashNav.scooter(context, id),
              dim: (s) {
                final info = all.where((i) => i['id'] == s.id).firstOrNull;
                return info == null || !_match(info, s);
              },
            ),
          ),
      };
      return DashPage(
        title: 'nav_fleet'.tr(),
        subtitle: 'fleet_sub'.tr(args: ['${list.length}', '${all.length}']),
        actions: [
          _ModeToggle(mode: _mode, onChanged: (m) => setState(() => _mode = m)),
          VoltButton(
            label: 'add_scooter'.tr(),
            icon: Icons.add_rounded,
            expand: false,
            onTap: () async {
              final body = await showScooterForm(context, orgs: c.orgs);
              if (body != null && context.mounted) await c.act(context, FleetServices.add(body), done: 'scooter_added'.tr());
            },
          ),
        ],
        children: [
          Wrap(spacing: 12, runSpacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
            SearchBox(onChanged: (v) => setState(() => _q = v), hint: 'search_scooters'.tr()),
            FilterChipBar(options: filters, value: _filter, onChanged: (v) => setState(() => _filter = v)),
          ]),
          const SizedBox(height: 18),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            switchInCurve: Curves.easeOutCubic,
            transitionBuilder: (child, a) => FadeTransition(
              opacity: a,
              child: ScaleTransition(scale: Tween(begin: 0.98, end: 1.0).animate(a), child: child),
            ),
            child: KeyedSubtree(
              key: ValueKey('$_mode-$_filter'),
              child: list.isEmpty && _mode != _Mode.map
                  ? Padding(
                      padding: const EdgeInsets.all(40),
                      child: Center(child: Text('nothing_here'.tr(), style: T.body(pal.textDim))),
                    )
                  : body,
            ),
          ),
        ],
      );
    });
  }
}

class _ModeToggle extends StatelessWidget {
  const _ModeToggle({required this.mode, required this.onChanged});
  final _Mode mode;
  final ValueChanged<_Mode> onChanged;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    const icons = {_Mode.grid: Icons.grid_view_rounded, _Mode.table: Icons.table_rows_rounded, _Mode.map: Icons.map_rounded};
    return Container(
      height: 54,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: pal.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: pal.line)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        for (final m in _Mode.values)
          Pressable(
            onTap: () => onChanged(m),
            haptic: false,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              width: 46,
              decoration: BoxDecoration(color: m == mode ? pal.volt : Colors.transparent, borderRadius: BorderRadius.circular(14)),
              child: Icon(icons[m], size: 19, color: m == mode ? pal.onVolt : pal.textDim),
            ),
          ),
      ]),
    );
  }
}
