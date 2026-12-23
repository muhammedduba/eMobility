import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:emob_core/emob_core.dart' show UserRole;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/app/app_settings.dart';
import '../../../core/data/load/load_cubit.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/widgets/dash_kit.dart';
import '../../../core/widgets/hex.dart';
import '../../../core/widgets/kit.dart';
import '../../resources/routes_manager.dart';
import '../bloc/riders_cubit.dart';
import '../repositories/riders_services.dart';
import '../widgets/user_form.dart';

class RidersView extends StatelessWidget {
  const RidersView({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => RidersCubit()..load(), child: const _Body());
}

class _Body extends StatefulWidget {
  const _Body();

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  String _role = 'all';
  String _q = '';

  @override
  Widget build(BuildContext context) {
    return LoadBuilder<RidersCubit>(builder: (context, c, state) {
      final pal = context.pal;
      final all = c.users;
      final list = all.where((u) {
        final r = (u['role'] as num?)?.toInt() ?? 0;
        final ok = switch (_role) {
          'riders' => r == UserRole.renter,
          'staff' => r != UserRole.renter,
          'riding' => u['activeRideId'] != null,
          'blocked' => u['active'] == false,
          _ => true,
        };
        if (!ok) return false;
        final q = _q.trim().toLowerCase();
        return q.isEmpty || [u['username'], u['firstName'], u['lastName'], u['phone'], u['email']].any((v) => (v as String? ?? '').toLowerCase().contains(q));
      }).toList()
        ..sort((a, b) => ((b['rides'] as num?) ?? 0).compareTo((a['rides'] as num?) ?? 0));
      return DashPage(
        title: 'nav_riders'.tr(),
        subtitle: 'riders_sub'.tr(args: ['${all.where((u) => u['role'] == UserRole.renter).length}', '${all.where((u) => u['role'] != UserRole.renter).length}']),
        actions: [
          VoltButton(
            label: 'add_account'.tr(),
            icon: Icons.person_add_alt_1_rounded,
            expand: false,
            onTap: () async {
              final body = await showUserForm(context, orgs: c.orgs);
              if (body != null && context.mounted) await c.act(context, RidersServices.add(body), done: 'account_added'.tr());
            },
          ),
        ],
        children: [
          Wrap(spacing: 12, runSpacing: 12, crossAxisAlignment: WrapCrossAlignment.center, children: [
            SearchBox(onChanged: (v) => setState(() => _q = v), hint: 'search_people'.tr()),
            FilterChipBar(
              options: [('all', 'f_all'.tr()), ('riders', 'f_riders'.tr()), ('staff', 'f_staff'.tr()), ('riding', 'f_riding'.tr()), ('blocked', 'f_blocked'.tr())],
              value: _role,
              onChanged: (v) => setState(() => _role = v),
            ),
          ]),
          const SizedBox(height: 16),
          LiteTable(
            columns: ['name'.tr(), 'username'.tr(), 'role'.tr(), 'nav_rides'.tr(), 'distance'.tr(), 'phone'.tr(), ''],
            flex: const [4, 3, 2, 1, 2, 3, 3],
            onTap: (i) => DashNav.rider(context, list[i]),
            rows: [
              for (final u in list)
                () {
                  final name = '${u['firstName'] ?? ''} ${u['lastName'] ?? ''}'.trim();
                  final role = (u['role'] as num?)?.toInt() ?? 0;
                  final blocked = u['active'] == false;
                  final roleColor = switch (role) { 1 => pal.coral, 2 => pal.copper, 3 => pal.ion, _ => pal.voltInk };
                  return <Widget>[
                    Row(children: [
                      Container(
                        width: 32,
                        height: 32,
                        alignment: Alignment.center,
                        decoration: ShapeDecoration(color: roleColor.withValues(alpha: 0.16), shape: const HexBorder(pointy: true, corner: 4)),
                        child: Text(name.isEmpty ? '?' : name[0].toUpperCase(), style: T.heading(pal.text, size: 13)),
                      ),
                      const SizedBox(width: 10),
                      Flexible(child: Text(name.isEmpty ? '—' : name, style: T.body(blocked ? pal.textFaint : pal.text, size: 13.5), overflow: TextOverflow.ellipsis)),
                      if (u['virtual'] == true) ...[const SizedBox(width: 6), Tooltip(message: 'virtual_rider'.tr(), child: Icon(Icons.smart_toy_rounded, size: 14, color: pal.textFaint))],
                    ]),
                    Text(u['username'] as String? ?? '', style: T.number(pal.textDim, size: 12.5)),
                    Tag('role_$role'.tr(), color: roleColor),
                    Text('${u['rides'] ?? 0}', style: T.number(pal.text, size: 12.5)),
                    Text((((u['distanceM'] as num?) ?? 0) / 1000).toStringAsFixed(1), style: T.number(pal.text, size: 12.5)),
                    Text(u['phone'] as String? ?? '', style: T.number(pal.textDim, size: 12), overflow: TextOverflow.ellipsis),
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      if (u['activeRideId'] != null) StatusPill(label: 'riding_now'.tr(), color: pal.volt),
                      if (blocked) Tag('blocked'.tr(), color: pal.coral),
                      IconButton(
                        tooltip: 'edit'.tr(),
                        visualDensity: VisualDensity.compact,
                        icon: Icon(Icons.edit_rounded, size: 18, color: pal.textDim),
                        onPressed: () async {
                          final body = await showUserForm(context, user: u, orgs: c.orgs);
                          if (body != null && context.mounted) await c.act(context, RidersServices.update(body), done: 'saved'.tr());
                        },
                      ),
                      IconButton(
                        tooltip: blocked ? 'unblock'.tr() : 'block'.tr(),
                        visualDensity: VisualDensity.compact,
                        icon: Icon(blocked ? Icons.lock_open_rounded : Icons.block_rounded, size: 18, color: blocked ? pal.mint : pal.copper),
                        onPressed: u['id'] == AppSettings.user?['userId']
                            ? null
                            : () => c.act(context, RidersServices.update({'id': u['id'], 'active': blocked}), done: blocked ? 'unblocked'.tr() : 'blocked_done'.tr()),
                      ),
                    ]),
                  ];
                }(),
            ],
          ),
        ],
      );
    });
  }
}
