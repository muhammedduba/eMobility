import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/data/live/fleet_live.dart';
import '../../../core/data/load/load_cubit.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/widgets/dash_kit.dart';
import '../../../core/widgets/hex.dart';
import '../../../core/widgets/kit.dart';
import '../../resources/routes_manager.dart';
import '../bloc/alerts_cubit.dart';
import '../repositories/alerts_services.dart';

class AlertsView extends StatelessWidget {
  const AlertsView({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocProvider(create: (_) => AlertsCubit(context.read<FleetLive>())..load(), child: const _Body());
}

class _Body extends StatefulWidget {
  const _Body();

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  String _filter = 'unread';

  static IconData icon(String type) => switch (type) {
        'fault' => Icons.car_crash_rounded,
        'lowBattery' => Icons.battery_alert_rounded,
        'overheat' => Icons.local_fire_department_rounded,
        'geofence' => Icons.fence_rounded,
        'offline' => Icons.power_off_rounded,
        'noParking' => Icons.local_parking_rounded,
        'firmware' => Icons.system_update_alt_rounded,
        _ => Icons.notifications_rounded,
      };

  @override
  Widget build(BuildContext context) {
    return LoadBuilder<AlertsCubit>(builder: (context, c, state) {
      final pal = context.pal;
      final all = c.alerts;
      final list = all.where((a) => switch (_filter) {
            'unread' => a['read'] != true,
            'critical' => a['severity'] == 'critical',
            'warning' => a['severity'] == 'warning',
            'info' => a['severity'] == 'info',
            _ => true,
          }).toList();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final groups = <String, List<Map<String, dynamic>>>{};
      for (final a in list) {
        final at = DateTime.tryParse(a['createdAt'] as String? ?? '')?.toLocal() ?? now;
        final key = at.isAfter(today) ? 'today'.tr() : (at.isAfter(today.subtract(const Duration(days: 1))) ? 'yesterday'.tr() : 'earlier'.tr());
        groups.putIfAbsent(key, () => []).add(a);
      }
      final unread = all.where((a) => a['read'] != true).length;
      return DashPage(
        title: 'nav_alerts'.tr(),
        subtitle: 'alerts_sub'.tr(args: ['$unread', '${all.length}']),
        actions: [
          GhostButton(
            label: 'mark_all_read'.tr(),
            icon: Icons.done_all_rounded,
            onTap: unread == 0 ? null : () => c.act(context, AlertsServices.markAllRead(), done: 'all_read'.tr()),
          ),
        ],
        children: [
          FilterChipBar(
            options: [
              ('unread', '${'f_unread'.tr()} $unread'),
              ('all', 'f_all'.tr()),
              ('critical', 'sev_critical'.tr()),
              ('warning', 'sev_warning'.tr()),
              ('info', 'sev_info'.tr()),
            ],
            value: _filter,
            onChanged: (v) => setState(() => _filter = v),
          ),
          const SizedBox(height: 10),
          if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.all(40),
              child: Column(children: [
                HexBadge(icon: Icons.verified_rounded, color: pal.mint, size: 70),
                const SizedBox(height: 14),
                Text('all_quiet'.tr(), style: T.title(pal.text, size: 20)),
                const SizedBox(height: 6),
                Text('all_quiet_body'.tr(), style: T.body(pal.textDim)),
              ]),
            ),
          for (final g in groups.entries) ...[
            SectionLabel(g.key, trailing: Text('${g.value.length}', style: T.number(pal.textFaint, size: 12))),
            for (final a in g.value) _AlertRow(
              key: ValueKey(a['id']),
              alert: a,
              icon: icon(a['type'] as String? ?? ''),
              onOpen: a['scooterId'] == null ? null : () => DashNav.scooter(context, (a['scooterId'] as num).toInt()),
              onRead: a['read'] == true ? null : () => c.act(context, AlertsServices.markRead((a['id'] as num).toInt())),
              onDelete: () => c.act(context, AlertsServices.delete((a['id'] as num).toInt())),
            ),
          ],
        ],
      );
    });
  }
}

class _AlertRow extends StatelessWidget {
  const _AlertRow({super.key, required this.alert, required this.icon, this.onOpen, this.onRead, required this.onDelete});
  final Map<String, dynamic> alert;
  final IconData icon;
  final VoidCallback? onOpen;
  final VoidCallback? onRead;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final sev = alert['severity'] as String? ?? 'info';
    final c = switch (sev) { 'critical' => pal.coral, 'warning' => pal.copper, _ => pal.ion };
    final read = alert['read'] == true;
    final at = DateTime.tryParse(alert['createdAt'] as String? ?? '')?.toLocal();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Dismissible(
        key: ValueKey('d${alert['id']}'),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: AlignmentDirectional.centerEnd,
          padding: const EdgeInsetsDirectional.only(end: 24),
          decoration: BoxDecoration(color: pal.coral.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(20)),
          child: Icon(Icons.delete_rounded, color: pal.coral),
        ),
        onDismissed: (_) => onDelete(),
        child: HoverPanel(
          glow: c,
          radius: 20,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          onTap: onOpen,
          child: Row(children: [
            AnimatedOpacity(
              duration: const Duration(milliseconds: 300),
              opacity: read ? 0.45 : 1,
              child: HexBadge(icon: icon, color: c, size: 40),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Text('alert_${alert['type']}'.tr(), style: T.heading(read ? pal.textDim : pal.text, size: 14)),
                  const SizedBox(width: 8),
                  Tag('sev_$sev'.tr(), color: c),
                  if (alert['code'] != null) ...[const SizedBox(width: 6), Tag('E${alert['code']}', color: pal.coral)],
                ]),
                const SizedBox(height: 3),
                Text(alert['message'] as String? ?? '', style: T.body(pal.textDim, size: 13)),
              ]),
            ),
            if (at != null) Text(DateFormat('HH:mm', context.locale.toString()).format(at), style: T.number(pal.textFaint, size: 12)),
            const SizedBox(width: 6),
            if (onRead != null)
              IconButton(
                tooltip: 'mark_read'.tr(),
                onPressed: onRead,
                icon: Icon(Icons.mark_email_read_rounded, size: 19, color: pal.voltInk),
              ),
            IconButton(tooltip: 'delete'.tr(), onPressed: onDelete, icon: Icon(Icons.close_rounded, size: 18, color: pal.textFaint)),
          ]),
        ),
      ),
    );
  }
}
