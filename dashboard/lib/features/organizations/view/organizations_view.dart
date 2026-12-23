import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/data/load/load_cubit.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/press.dart';
import '../../../core/widgets/dash_kit.dart';
import '../../../core/widgets/fields.dart';
import '../../../core/widgets/hex.dart';
import '../../../core/widgets/kit.dart';
import '../bloc/organizations_cubit.dart';
import '../repositories/organizations_services.dart';

class OrganizationsView extends StatelessWidget {
  const OrganizationsView({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => OrganizationsCubit()..load(), child: const _Body());
}

const _swatches = ['#D4FF3A', '#5CE1E6', '#FF9D5C', '#4BE3A1', '#FF5A6E', '#B79CFF', '#FFD166'];

Color _hex(String s) => Color(int.parse('FF${s.replaceAll('#', '')}', radix: 16));

class _Body extends StatelessWidget {
  const _Body();

  Future<void> _form(BuildContext context, OrganizationsCubit c, [Map<String, dynamic>? org]) async {
    final name = TextEditingController(text: org?['name'] as String? ?? '');
    final city = TextEditingController(text: org?['city'] as String? ?? '');
    var color = org?['colorHex'] as String? ?? _swatches.first;
    final key = GlobalKey<FormState>();
    final body = await showDashDialog<Map<String, dynamic>>(context, title: org == null ? 'add_org'.tr() : 'edit_org'.tr(), body: (ctx) {
      final pal = ctx.pal;
      return StatefulBuilder(
        builder: (ctx, set) => Form(
          key: key,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            ChargeField(controller: name, label: 'org_name'.tr(), icon: Icons.apartment_rounded, validator: (v) => (v ?? '').trim().isEmpty ? 'required'.tr() : null),
            const SizedBox(height: 12),
            ChargeField(controller: city, label: 'city'.tr(), icon: Icons.location_city_rounded),
            const SizedBox(height: 16),
            Text('brand_color'.tr(), style: T.label(pal.textDim)),
            const SizedBox(height: 8),
            Wrap(spacing: 10, children: [
              for (final s in _swatches)
                Pressable(
                  onTap: () => set(() => color = s),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: 38,
                    height: 38,
                    decoration: ShapeDecoration(
                      color: _hex(s),
                      shape: HexBorder(pointy: true, corner: 5, side: BorderSide(color: color == s ? pal.text : Colors.transparent, width: 2.5)),
                    ),
                  ),
                ),
            ]),
            const SizedBox(height: 22),
            VoltButton(
              label: org == null ? 'add'.tr() : 'save'.tr(),
              onTap: () {
                if (!(key.currentState?.validate() ?? false)) return;
                Navigator.pop(ctx, {if (org != null) 'id': org['id'], 'name': name.text.trim(), 'city': city.text.trim(), 'colorHex': color});
              },
            ),
          ]),
        ),
      );
    });
    if (body != null && context.mounted) {
      await c.act(context, org == null ? OrganizationsServices.add(body) : OrganizationsServices.update(body), done: 'saved'.tr());
    }
  }

  @override
  Widget build(BuildContext context) {
    return LoadBuilder<OrganizationsCubit>(builder: (context, c, state) {
      final pal = context.pal;
      return DashPage(
        title: 'nav_orgs'.tr(),
        subtitle: 'orgs_sub'.tr(args: ['${c.orgs.length}']),
        actions: [VoltButton(label: 'add_org'.tr(), icon: Icons.add_business_rounded, expand: false, onTap: () => _form(context, c))],
        children: [
          AutoGrid(minWidth: 300, children: [
            for (final o in c.orgs)
              HoverPanel(
                glow: _hex(o['colorHex'] as String? ?? '#D4FF3A'),
                onTap: () => _form(context, c, o),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      width: 52,
                      height: 52,
                      alignment: Alignment.center,
                      decoration: ShapeDecoration(color: _hex(o['colorHex'] as String? ?? '#D4FF3A'), shape: const HexBorder(pointy: true, corner: 7)),
                      child: Text((o['name'] as String? ?? '?').characters.first.toUpperCase(), style: T.title(const Color(0xFF111417), size: 22)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(o['name'] as String? ?? '', style: T.heading(pal.text, size: 16)),
                        Text((o['city'] as String? ?? '').isEmpty ? '—' : o['city'] as String, style: T.label(pal.textDim)),
                      ]),
                    ),
                    IconButton(
                      tooltip: 'delete'.tr(),
                      onPressed: () async {
                        final ok = await confirmDialog(context, title: 'delete_org_q'.tr(), body: 'delete_org_body'.tr(), confirm: 'delete'.tr());
                        if (ok && context.mounted) await c.act(context, OrganizationsServices.delete((o['id'] as num).toInt()), done: 'deleted'.tr());
                      },
                      icon: Icon(Icons.delete_outline_rounded, color: pal.textFaint, size: 20),
                    ),
                  ]),
                  const SizedBox(height: 18),
                  Row(children: [
                    Expanded(child: StatTile(label: 'scooters'.tr(), value: '${o['scooters'] ?? 0}', icon: Icons.electric_scooter_rounded, compact: true)),
                    const SizedBox(width: 10),
                    Expanded(child: StatTile(label: 'staff'.tr(), value: '${o['staff'] ?? 0}', icon: Icons.badge_rounded, compact: true)),
                  ]),
                ]),
              ),
          ]),
        ],
      );
    });
  }
}
