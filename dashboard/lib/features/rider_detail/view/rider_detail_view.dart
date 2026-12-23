import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_settings.dart';
import '../../../core/data/load/load_cubit.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/widgets/charts.dart';
import '../../../core/widgets/dash_kit.dart';
import '../../../core/widgets/kit.dart';
import '../../resources/routes_manager.dart';
import '../../riders/repositories/riders_services.dart';
import '../../rides/bloc/rides_cubit.dart';
import '../../scooter_detail/widgets/side_panels.dart';

/// One person: who they are, what they ride, and every ride they took.
class RiderDetailView extends StatelessWidget {
  const RiderDetailView({super.key, required this.user});
  final Map<String, dynamic> user;

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => RidesCubit(userId: (user['id'] as num).toInt())..load(), child: _Body(user: user));
}

class _Body extends StatelessWidget {
  const _Body({required this.user});
  final Map<String, dynamic> user;

  @override
  Widget build(BuildContext context) {
    return LoadBuilder<RidesCubit>(builder: (context, c, state) {
      final pal = context.pal;
      final rides = c.rides;
      final ended = rides.where((r) => r['active'] != true).toList();
      final dist = ended.fold<double>(0, (a, r) => a + ((r['distanceM'] as num?) ?? 0)) / 1000;
      final spent = ended.fold<double>(0, (a, r) => a + ((r['cost'] as num?) ?? 0));
      final co2 = ended.fold<double>(0, (a, r) => a + ((r['co2SavedG'] as num?) ?? 0)) / 1000;
      final name = '${user['firstName'] ?? ''} ${user['lastName'] ?? ''}'.trim();
      final blocked = user['active'] == false;
      // rides per weekday, Monday first
      final week = List<double>.filled(7, 0);
      for (final r in rides) {
        final at = DateTime.tryParse(r['startedAt'] as String? ?? '')?.toLocal();
        if (at != null) week[at.weekday - 1]++;
      }
      final days = [for (var i = 0; i < 7; i++) DateFormat.E(context.locale.toString()).format(DateTime(2024, 1, 1 + i))];
      return DashPage(
        back: true,
        title: name.isEmpty ? (user['username'] as String? ?? '') : name,
        subtitle: ['@${user['username']}', 'role_${user['role']}'.tr(), if ((user['phone'] as String? ?? '').isNotEmpty) user['phone']].join(' · '),
        actions: [
          if (blocked) Tag('blocked'.tr(), color: pal.coral),
          if (user['id'] != AppSettings.user?['userId'])
            GhostButton(
              label: 'delete'.tr(),
              icon: Icons.person_remove_rounded,
              color: pal.coral,
              onTap: () async {
                final ok = await confirmDialog(context, title: 'delete_account_q'.tr(), body: 'delete_account_body'.tr(args: [name]), confirm: 'delete'.tr());
                if (!ok || !context.mounted) return;
                final r = await c.act(context, RidersServices.delete((user['id'] as num).toInt()), done: 'deleted'.tr(), reload: false);
                if (r != null && context.mounted) Navigator.of(context).maybePop();
              },
            ),
        ],
        children: [
          AutoGrid(minWidth: 200, children: [
            KpiTile(label: 'nav_rides'.tr(), value: '${rides.length}', icon: Icons.route_rounded, color: pal.ion),
            KpiTile(label: 'distance'.tr(), value: dist.toStringAsFixed(1), unit: 'km', icon: Icons.straighten_rounded, color: pal.voltInk),
            KpiTile(label: 'spent'.tr(), value: spent.toStringAsFixed(2), unit: rides.isEmpty ? '' : rides.first['currency'] as String? ?? '', icon: Icons.payments_rounded, color: pal.copper),
            KpiTile(label: 'kpi_co2'.tr(), value: co2.toStringAsFixed(2), unit: 'kg', icon: Icons.eco_rounded, color: pal.mint),
          ]),
          const SizedBox(height: 14),
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SectionLabel('rides_by_weekday'.tr()),
              CellBars(values: week, labels: days, height: 150, highlightLast: false),
            ]),
          ),
          const SizedBox(height: 14),
          Panel(
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              SectionLabel('all_rides'.tr()),
              if (rides.isEmpty) Padding(padding: const EdgeInsets.all(12), child: Text('no_rides'.tr(), style: T.body(pal.textFaint, size: 13))),
              for (final r in rides.take(60)) RideRow(ride: r, showScooter: true, onTap: () => DashNav.ride(context, (r['id'] as num).toInt())),
            ]),
          ),
        ],
      );
    });
  }
}
