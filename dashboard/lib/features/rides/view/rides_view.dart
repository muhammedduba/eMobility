import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/data/load/load_cubit.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/widgets/dash_kit.dart';
import '../../../core/widgets/kit.dart';
import '../../../core/widgets/route_glyph.dart';
import '../../resources/routes_manager.dart';
import '../bloc/rides_cubit.dart';
import '../repositories/rides_services.dart';

class RidesView extends StatelessWidget {
  const RidesView({super.key, this.initialFilter});
  final String? initialFilter;

  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => RidesCubit()..load(), child: _Body(initialFilter: initialFilter));
}

class _Body extends StatefulWidget {
  const _Body({this.initialFilter});
  final String? initialFilter;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  late String _filter = widget.initialFilter ?? 'all';
  String _q = '';

  @override
  Widget build(BuildContext context) {
    return LoadBuilder<RidesCubit>(builder: (context, c, state) {
      final pal = context.pal;
      final all = c.rides;
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final list = all.where((r) {
        final active = r['active'] == true;
        final at = DateTime.tryParse(r['startedAt'] as String? ?? '')?.toLocal();
        final ok = switch (_filter) {
          'active' => active,
          'today' => at != null && at.isAfter(today),
          'faults' => ((r['faults'] as List?) ?? const []).isNotEmpty,
          'operator' => r['endedBy'] == 'operator',
          _ => true,
        };
        if (!ok) return false;
        final q = _q.trim().toLowerCase();
        return q.isEmpty || [r['riderName'], r['serialNumber'], r['username'], '${r['id']}'].any((v) => (v as String? ?? '').toLowerCase().contains(q));
      }).toList();
      final ended = list.where((r) => r['active'] != true);
      final dist = ended.fold<double>(0, (a, r) => a + ((r['distanceM'] as num?) ?? 0)) / 1000;
      final money = ended.fold<double>(0, (a, r) => a + ((r['cost'] as num?) ?? 0));
      final avgMin = ended.isEmpty ? 0 : ended.fold<int>(0, (a, r) => a + ((r['durationS'] as num?)?.toInt() ?? 0)) / ended.length / 60;
      final cur = all.isEmpty ? 'USD' : all.first['currency'] as String? ?? 'USD';
      final active = all.where((r) => r['active'] == true).length;
      return DashPage(
        title: 'nav_rides'.tr(),
        subtitle: 'rides_sub'.tr(args: ['${all.length}', '$active']),
        children: [
          AutoGrid(minWidth: 200, children: [
            KpiTile(label: 'shown_rides'.tr(), value: '${list.length}', icon: Icons.route_rounded, color: pal.ion),
            KpiTile(label: 'distance'.tr(), value: dist.toStringAsFixed(1), unit: 'km', icon: Icons.straighten_rounded, color: pal.voltInk),
            KpiTile(label: 'revenue'.tr(), value: money.toStringAsFixed(2), unit: cur, icon: Icons.payments_rounded, color: pal.copper),
            KpiTile(label: 'avg_duration'.tr(), value: avgMin.toStringAsFixed(1), unit: 'min', icon: Icons.timer_rounded, color: pal.mint),
          ]),
          const SizedBox(height: 18),
          Wrap(spacing: 12, runSpacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
            SearchBox(onChanged: (v) => setState(() => _q = v), hint: 'search_rides'.tr()),
            FilterChipBar(
              options: [
                ('all', 'f_all'.tr()),
                ('active', '${'f_active'.tr()} $active'),
                ('today', 'f_today'.tr()),
                ('faults', 'f_with_faults'.tr()),
                ('operator', 'f_ended_by_operator'.tr()),
              ],
              value: _filter,
              onChanged: (v) => setState(() => _filter = v),
            ),
          ]),
          const SizedBox(height: 16),
          LiteTable(
            columns: ['route'.tr(), 'rider'.tr(), 'scooter'.tr(), 'started'.tr(), 'duration'.tr(), 'distance'.tr(), 'cost'.tr(), ''],
            flex: const [2, 4, 3, 3, 2, 2, 2, 3],
            onTap: (i) => DashNav.ride(context, (list[i]['id'] as num).toInt()),
            rows: [
              for (final r in list.take(200))
                () {
                  final at = DateTime.tryParse(r['startedAt'] as String? ?? '')?.toLocal();
                  final pv = ((r['preview'] as List?) ?? const []).map((p) => [((p as List)[0] as num).toDouble(), (p[1] as num).toDouble()]).toList();
                  final isActive = r['active'] == true;
                  final faults = ((r['faults'] as List?) ?? const []).length;
                  return <Widget>[
                    SizedBox(width: 40, height: 30, child: pv.length > 1 ? RouteGlyph(points: pv, stroke: 1.6, color: isActive ? pal.volt : pal.ion) : const SizedBox()),
                    Text(r['riderName'] as String? ?? '', style: T.body(pal.text, size: 13), overflow: TextOverflow.ellipsis),
                    Text(r['serialNumber'] as String? ?? '', style: T.number(pal.text, size: 12.5)),
                    Text(at == null ? '' : DateFormat('d MMM HH:mm', context.locale.toString()).format(at), style: T.number(pal.textDim, size: 12)),
                    Text('${(((r['durationS'] as num?) ?? 0) / 60).toStringAsFixed(0)}′', style: T.number(pal.text, size: 12.5)),
                    Text((((r['distanceM'] as num?) ?? 0) / 1000).toStringAsFixed(2), style: T.number(pal.text, size: 12.5)),
                    Text(isActive ? '—' : ((r['cost'] as num?) ?? 0).toStringAsFixed(2), style: T.number(pal.text, size: 12.5)),
                    Wrap(spacing: 4, children: [
                      if (isActive) StatusPill(label: 'riding_now'.tr(), color: pal.volt),
                      if (faults > 0) Tag('E×$faults', color: pal.coral),
                      if (r['endedBy'] == 'operator') Tag('by_operator'.tr(), color: pal.copper),
                      if (isActive)
                        IconButton(
                          tooltip: 'end_ride'.tr(),
                          visualDensity: VisualDensity.compact,
                          onPressed: () async {
                            final ok = await confirmDialog(context,
                                title: 'end_ride_q'.tr(), body: 'end_ride_body'.tr(args: [r['riderName'] as String? ?? '']), confirm: 'end_ride'.tr());
                            if (ok && context.mounted) await c.act(context, RidesServices.end((r['id'] as num).toInt()), done: 'ride_ended'.tr());
                          },
                          icon: Icon(Icons.stop_circle_rounded, color: pal.coral, size: 20),
                        ),
                    ]),
                  ];
                }(),
            ],
          ),
          if (list.length > 200)
            Padding(padding: const EdgeInsets.all(14), child: Text('showing_first'.tr(args: ['200', '${list.length}']), style: T.label(pal.textFaint))),
        ],
      );
    });
  }
}
