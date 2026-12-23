import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/live/fleet_live.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/springs.dart';
import '../../../core/widgets/dash_kit.dart';
import '../../../core/widgets/hex.dart';
import '../models/section.dart';

/// What the palette hands back.
sealed class PaletteHit {}

class SectionHit extends PaletteHit {
  SectionHit(this.section);
  final Section section;
}

class ScooterHit extends PaletteHit {
  ScooterHit(this.id);
  final int id;
}

/// Ctrl/⌘ + K: jump to any section or scooter by typing.
Future<PaletteHit?> showCommandPalette(BuildContext context) {
  return showGeneralDialog<PaletteHit>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'close',
    barrierColor: Colors.black.withValues(alpha: 0.35),
    transitionDuration: const Duration(milliseconds: 320),
    transitionBuilder: (ctx, a, _, child) {
      final t = EmoSprings.outSoft.transform(a.value);
      return BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 10 * t, sigmaY: 10 * t),
        child: Opacity(
          opacity: a.value,
          child: Transform.translate(offset: Offset(0, -24 * (1 - t)), child: child),
        ),
      );
    },
    pageBuilder: (ctx, _, _) => const _Palette(),
  );
}

class _Palette extends StatefulWidget {
  const _Palette();

  @override
  State<_Palette> createState() => _PaletteState();
}

class _PaletteState extends State<_Palette> {
  String _q = '';
  int _sel = 0;

  List<(PaletteHit, IconData, String, String)> _results(FleetLive live) {
    final q = _q.trim().toLowerCase();
    final out = <(PaletteHit, IconData, String, String)>[];
    for (final s in Section.values) {
      final l = s.label.tr();
      if (q.isEmpty || l.toLowerCase().contains(q) || s.name.contains(q)) {
        out.add((SectionHit(s), s.icon, l, 'go_to'.tr()));
      }
    }
    if (q.isNotEmpty) {
      final list = live.scooters.values.toList()..sort((a, b) => a.serial.compareTo(b.serial));
      for (final s in list) {
        if (s.serial.toLowerCase().contains(q) || s.nickname.toLowerCase().contains(q) || (s.rider ?? '').toLowerCase().contains(q)) {
          out.add((ScooterHit(s.id), Icons.electric_scooter_rounded, s.serial,
              [if (s.nickname.isNotEmpty) s.nickname, '${s.battery}%', 'status_${s.status}'.tr()].join(' · ')));
        }
      }
    }
    return out.take(12).toList();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final live = context.watch<FleetLive>();
    final res = _results(live);
    final sel = res.isEmpty ? 0 : _sel.clamp(0, res.length - 1);
    return Align(
      alignment: const Alignment(0, -0.55),
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 560,
          constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width - 32),
          decoration: BoxDecoration(
            color: pal.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: pal.line),
            boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 50, offset: const Offset(0, 24))],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
              child: CallbackShortcuts(
                bindings: {
                  const SingleActivator(LogicalKeyboardKey.arrowDown): () => setState(() => _sel = sel + 1),
                  const SingleActivator(LogicalKeyboardKey.arrowUp): () => setState(() => _sel = (sel - 1).clamp(0, 99)),
                },
                child: TextField(
                  autofocus: true,
                  style: T.body(pal.text, size: 17),
                  onChanged: (v) => setState(() {
                    _q = v;
                    _sel = 0;
                  }),
                  onSubmitted: (_) {
                    if (res.isNotEmpty) Navigator.pop(context, res[sel].$1);
                  },
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: 'palette_hint'.tr(),
                    hintStyle: T.body(pal.textFaint, size: 17),
                    prefixIcon: Icon(Icons.search_rounded, color: pal.voltInk),
                  ),
                ),
              ),
            ),
            Divider(height: 1, color: pal.line),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 420),
              child: res.isEmpty
                  ? Padding(padding: const EdgeInsets.all(28), child: Text('nothing_here'.tr(), style: T.body(pal.textDim)))
                  : ListView(shrinkWrap: true, padding: const EdgeInsets.all(8), children: [
                      for (var i = 0; i < res.length; i++)
                        MouseRegion(
                          onEnter: (_) => setState(() => _sel = i),
                          child: GestureDetector(
                            onTap: () => Navigator.pop(context, res[i].$1),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 140),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              decoration: BoxDecoration(
                                color: i == sel ? pal.volt.withValues(alpha: pal.isDark ? 0.12 : 0.25) : Colors.transparent,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Row(children: [
                                HexBadge(icon: res[i].$2, color: i == sel ? pal.voltInk : pal.textDim, size: 32),
                                const SizedBox(width: 12),
                                Expanded(child: Text(res[i].$3, style: T.heading(pal.text, size: 14.5))),
                                Text(res[i].$4, style: T.label(pal.textFaint)),
                              ]),
                            ),
                          ),
                        ),
                    ]),
            ),
            Divider(height: 1, color: pal.line),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              child: Row(children: [
                const _Key(Icons.keyboard_arrow_up_rounded),
                const SizedBox(width: 3),
                const _Key(Icons.keyboard_arrow_down_rounded),
                const SizedBox(width: 6),
                Text('palette_move'.tr(), style: T.label(pal.textFaint)),
                const SizedBox(width: 14),
                const _Key(Icons.keyboard_return_rounded),
                const SizedBox(width: 6),
                Text('palette_open'.tr(), style: T.label(pal.textFaint)),
                const Spacer(),
                Tag('Esc', color: pal.textFaint),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key(this.icon);
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: pal.ion.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(6)),
      child: Icon(icon, size: 14, color: pal.ion),
    );
  }
}
