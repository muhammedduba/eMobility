import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/data/load/load_cubit.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/springs.dart';
import '../../../core/widgets/dash_kit.dart';
import '../../../core/widgets/fields.dart';
import '../../../core/widgets/hex.dart';
import '../../../core/widgets/kit.dart';
import '../bloc/firmware_cubit.dart';
import '../repositories/firmware_services.dart';
import '../widgets/rollout_comb.dart';

class FirmwareView extends StatelessWidget {
  const FirmwareView({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(create: (_) => FirmwareCubit()..load(), child: const _Body());
}

class _Body extends StatelessWidget {
  const _Body();

  Future<void> _newRelease(BuildContext context, FirmwareCubit c) async {
    final version = TextEditingController();
    final notes = TextEditingController();
    final size = TextEditingController(text: '540');
    final key = GlobalKey<FormState>();
    final body = await showDashDialog<Map<String, dynamic>>(context, title: 'new_release'.tr(), body: (ctx) {
      return Form(
        key: key,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ChargeField(
            controller: version,
            label: 'version'.tr(),
            icon: Icons.tag_rounded,
            validator: (v) => RegExp(r'^\d+\.\d+\.\d+$').hasMatch((v ?? '').trim()) ? null : 'version_format'.tr(),
          ),
          const SizedBox(height: 12),
          ChargeField(controller: notes, label: 'release_notes'.tr(), icon: Icons.notes_rounded),
          const SizedBox(height: 12),
          ChargeField(controller: size, label: 'size_kb'.tr(), icon: Icons.sd_storage_rounded, keyboardType: TextInputType.number),
          const SizedBox(height: 22),
          VoltButton(
            label: 'add'.tr(),
            onTap: () {
              if (!(key.currentState?.validate() ?? false)) return;
              Navigator.pop(ctx, {'version': version.text.trim(), 'notes': notes.text.trim(), 'sizeKb': int.tryParse(size.text) ?? 540});
            },
          ),
        ]),
      );
    });
    if (body != null && context.mounted) await c.act(context, FirmwareServices.addRelease(body), done: 'release_added'.tr());
  }

  Future<void> _rollout(BuildContext context, FirmwareCubit c, Map<String, dynamic> rel) async {
    final version = rel['version'] as String;
    final outdated = c.scooters.where((s) => s['firmware'] != version && s['status'] != 'retired').toList();
    final picked = <int>{for (final s in outdated) (s['id'] as num).toInt()};
    final ids = await showDashDialog<List<int>>(context, title: 'rollout_title'.tr(args: [version]), width: 520, body: (ctx) {
      final pal = ctx.pal;
      return StatefulBuilder(builder: (ctx, set) {
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('rollout_body'.tr(), style: T.body(pal.textDim, size: 13.5)),
          const SizedBox(height: 12),
          Row(children: [
            Text('picked_value'.tr(args: ['${picked.length}', '${outdated.length}']), style: T.label(pal.text)),
            const Spacer(),
            TextButton(
              onPressed: () => set(() => picked.length == outdated.length ? picked.clear() : picked.addAll(outdated.map((s) => (s['id'] as num).toInt()))),
              child: Text(picked.length == outdated.length ? 'pick_none'.tr() : 'pick_all'.tr(), style: T.label(pal.voltInk)),
            ),
          ]),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 300),
            child: Material(type: MaterialType.transparency, child: ListView(shrinkWrap: true, children: [
              for (final s in outdated)
                CheckboxListTile(
                  dense: true,
                  value: picked.contains((s['id'] as num).toInt()),
                  activeColor: pal.volt,
                  checkColor: pal.onVolt,
                  onChanged: (v) => set(() => v == true ? picked.add((s['id'] as num).toInt()) : picked.remove((s['id'] as num).toInt())),
                  title: Text(s['serialNumber'] as String, style: T.number(pal.text, size: 13)),
                  subtitle: Text('${s['firmware']} → $version', style: T.number(pal.textDim, size: 11.5)),
                ),
            ])),
          ),
          const SizedBox(height: 16),
          VoltButton(label: 'start_rollout'.tr(), icon: Icons.rocket_launch_rounded, onTap: picked.isEmpty ? null : () => Navigator.pop(ctx, picked.toList())),
        ]);
      });
    });
    if (ids != null && context.mounted) {
      await c.act(context, FirmwareServices.rollout((rel['id'] as num).toInt(), ids), done: 'rollout_started'.tr());
    }
  }

  @override
  Widget build(BuildContext context) {
    return LoadBuilder<FirmwareCubit>(builder: (context, c, state) {
      final pal = context.pal;
      final total = c.scooters.length;
      final releases = [...c.releases]..sort((a, b) => _v(b['version'] as String).compareTo(_v(a['version'] as String)));
      final latest = releases.isEmpty ? null : releases.first['version'] as String;
      final serials = {for (final s in c.scooters) (s['id'] as num).toInt(): s['serialNumber'] as String};
      return DashPage(
        title: 'nav_firmware'.tr(),
        subtitle: 'firmware_sub'.tr(args: [latest ?? '—', '${c.scooters.where((s) => s['firmware'] == latest).length}', '$total']),
        actions: [VoltButton(label: 'new_release'.tr(), icon: Icons.add_rounded, expand: false, onTap: () => _newRelease(context, c))],
        children: [
          AutoGrid(minWidth: 300, children: [
            for (final r in releases)
              HoverPanel(
                glow: r['version'] == latest ? pal.volt : pal.ion,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    HexBadge(icon: Icons.memory_rounded, color: r['version'] == latest ? pal.voltInk : pal.ion, size: 42),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('v${r['version']}', style: T.number(pal.text, size: 18, w: FontWeight.w700)),
                        Text('${r['sizeKb']} KB · ${DateFormat('d MMM y', context.locale.toString()).format(DateTime.parse(r['createdAt'] as String).toLocal())}',
                            style: T.label(pal.textFaint, size: 11.5)),
                      ]),
                    ),
                    if (r['version'] == latest) Tag('latest'.tr(), color: pal.volt),
                  ]),
                  const SizedBox(height: 12),
                  Text((r['notes'] as String? ?? '').isEmpty ? '—' : r['notes'] as String, style: T.body(pal.textDim, size: 13), maxLines: 3, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 14),
                  Row(children: [
                    Text('installed_on'.tr(args: ['${r['installed'] ?? 0}', '$total']), style: T.label(pal.text, size: 12)),
                    const Spacer(),
                  ]),
                  const SizedBox(height: 6),
                  SpringValue(
                    value: total == 0 ? 0 : ((r['installed'] as num?) ?? 0) / total,
                    builder: (_, v, _) => ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(value: v.clamp(0, 1), minHeight: 6, backgroundColor: pal.line, color: r['version'] == latest ? pal.volt : pal.ion),
                    ),
                  ),
                  const SizedBox(height: 14),
                  GhostButton(
                    label: 'roll_out'.tr(),
                    icon: Icons.rocket_launch_rounded,
                    onTap: (r['installed'] ?? 0) >= total ? null : () => _rollout(context, c, r),
                  ),
                ]),
              ),
          ]),
          SectionLabel('rollouts'.tr()),
          if (c.rollouts.isEmpty) Padding(padding: const EdgeInsets.all(12), child: Text('no_rollouts'.tr(), style: T.body(pal.textFaint, size: 13))),
          for (final ro in c.rollouts.take(6))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Panel(
                child: () {
                  final prog = ((ro['progress'] as Map?) ?? const {}).map((k, v) => MapEntry(int.parse('$k'), (v as num).toDouble()));
                  final done = prog.values.where((v) => v >= 100).length;
                  final failed = prog.values.where((v) => v < 0).length;
                  final overall = prog.isEmpty ? 0.0 : prog.values.fold<double>(0, (a, v) => a + (v < 0 ? 100 : v)) / prog.length / 100;
                  return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Text('v${ro['version']}', style: T.number(pal.text, size: 15, w: FontWeight.w700)),
                      const SizedBox(width: 10),
                      if (ro['done'] == true) Tag('rollout_done'.tr(), color: pal.mint, icon: Icons.check_rounded) else StatusPill(label: 'flashing'.tr(), color: pal.volt),
                      const Spacer(),
                      Text('rollout_counts'.tr(args: ['$done', '${prog.length}', '$failed']), style: T.label(pal.textDim)),
                    ]),
                    const SizedBox(height: 10),
                    SpringValue(
                      value: overall,
                      builder: (_, v, _) => ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(value: v.clamp(0, 1), minHeight: 4, backgroundColor: pal.line, color: failed > 0 ? pal.copper : pal.volt),
                      ),
                    ),
                    const SizedBox(height: 14),
                    RolloutComb(progress: prog, serials: serials),
                  ]);
                }(),
              ),
            ),
        ],
      );
    });
  }

  static int _v(String s) {
    final p = s.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    return (p.isNotEmpty ? p[0] : 0) * 10000 + (p.length > 1 ? p[1] : 0) * 100 + (p.length > 2 ? p[2] : 0);
  }
}
