import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../core/data/live/fleet_live.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/press.dart';
import '../../../core/widgets/hex.dart';
import '../../../core/widgets/kit.dart';

/// Remote commands, the same bytes the rider app writes over BLE, sent to the
/// scooter through the server.
class CommandPad extends StatefulWidget {
  const CommandPad({super.key, required this.live, required this.onCommand, required this.busy, required this.log});
  final LiveScooter? live;
  final Future<void> Function(String command, {int? value}) onCommand;
  final bool busy;
  final List<(DateTime, String, bool)> log;

  @override
  State<CommandPad> createState() => _CommandPadState();
}

class _CommandPadState extends State<CommandPad> {
  double? _limit;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final s = widget.live;
    final online = s?.online ?? false;
    final locked = s?.locked ?? true;
    final keys = [
      (locked ? 'unlock' : 'lock', locked ? Icons.lock_open_rounded : Icons.lock_rounded, locked ? 'cmd_unlock' : 'cmd_lock', pal.voltInk, online),
      ('light', s?.light ?? false ? Icons.flashlight_on_rounded : Icons.flashlight_off_rounded, 'cmd_light', pal.ion, online),
      ('ring', Icons.campaign_rounded, 'cmd_ring', pal.copper, online),
      ('restart', Icons.restart_alt_rounded, 'cmd_restart', pal.ion, online),
      (online ? 'powerOff' : 'activate', Icons.power_settings_new_rounded, online ? 'cmd_power_off' : 'cmd_activate', online ? pal.coral : pal.mint, true),
    ];
    final mode = s?.mode ?? 0;
    final limit = _limit ?? (s?.speedLimit ?? 20);
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SectionLabel('remote_control'.tr()),
        Wrap(spacing: 12, runSpacing: 12, children: [
          for (final (cmd, icon, label, color, enabled) in keys)
            _Key(icon: icon, label: label.tr(), color: color, enabled: enabled && !widget.busy, onTap: () => widget.onCommand(cmd)),
        ]),
        const SizedBox(height: 18),
        Text('ride_mode'.tr(), style: T.label(pal.textDim)),
        const SizedBox(height: 8),
        _Modes(
          mode: mode,
          enabled: online,
          onChanged: (m) => widget.onCommand(switch (m) { 1 => 'modeEco', 2 => 'modeSport', _ => 'modeNormal' }),
        ),
        const SizedBox(height: 18),
        Row(children: [
          Text('speed_limit'.tr(), style: T.label(pal.textDim)),
          const Spacer(),
          Text('${limit.round()} km/h', style: T.number(pal.voltInk, size: 13, w: FontWeight.w700)),
        ]),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: pal.volt,
            inactiveTrackColor: pal.line,
            thumbColor: pal.volt,
            overlayColor: pal.volt.withValues(alpha: 0.15),
            trackHeight: 6,
          ),
          child: Slider(
            min: 5,
            max: 22,
            divisions: 17,
            value: limit.clamp(5, 22),
            onChanged: online ? (v) => setState(() => _limit = v) : null,
            onChangeEnd: (v) async {
              await widget.onCommand('speedLimit', value: v.round());
              if (mounted) setState(() => _limit = null);
            },
          ),
        ),
        if (widget.log.isNotEmpty) ...[
          const SizedBox(height: 6),
          for (final (at, what, ok) in widget.log.take(4))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(children: [
                Icon(ok ? Icons.check_circle_rounded : Icons.error_rounded, size: 14, color: ok ? pal.mint : pal.coral),
                const SizedBox(width: 6),
                Text(DateFormat.Hms().format(at), style: T.number(pal.textFaint, size: 11)),
                const SizedBox(width: 8),
                Expanded(child: Text(what, style: T.label(pal.textDim, size: 12), overflow: TextOverflow.ellipsis)),
              ]),
            ),
        ],
      ]),
    );
  }
}

class _Key extends StatefulWidget {
  const _Key({required this.icon, required this.label, required this.color, required this.enabled, required this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final bool enabled;
  final VoidCallback onTap;

  @override
  State<_Key> createState() => _KeyState();
}

class _KeyState extends State<_Key> {
  bool _h = false;
  int _shots = 0;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final c = widget.enabled ? widget.color : pal.textFaint;
    return MouseRegion(
      onEnter: (_) => setState(() => _h = true),
      onExit: (_) => setState(() => _h = false),
      child: Pressable(
        enabled: widget.enabled,
        onTap: () {
          setState(() => _shots++);
          widget.onTap();
        },
        child: SizedBox(
          width: 86,
          child: Column(children: [
            SizedBox(
              width: 62,
              height: 62,
              child: Stack(alignment: Alignment.center, children: [
                // a ring that shoots out on every press, like a signal leaving
                TweenAnimationBuilder<double>(
                  key: ValueKey(_shots),
                  tween: Tween(begin: _shots == 0 ? 1 : 0, end: 1),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOutCubic,
                  builder: (_, t, _) => t >= 1
                      ? const SizedBox()
                      : Transform.scale(
                          scale: 1 + t * 0.6,
                          child: Container(
                            decoration: ShapeDecoration(
                              shape: HexBorder(pointy: true, corner: 9, side: BorderSide(color: c.withValues(alpha: 1 - t), width: 2)),
                            ),
                          ),
                        ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  decoration: ShapeDecoration(
                    color: _h && widget.enabled ? c.withValues(alpha: 0.2) : c.withValues(alpha: 0.1),
                    shape: HexBorder(pointy: true, corner: 9, side: BorderSide(color: c.withValues(alpha: _h ? 0.8 : 0.4))),
                    shadows: [if (_h && widget.enabled) BoxShadow(color: c.withValues(alpha: 0.3), blurRadius: 18)],
                  ),
                  child: Center(child: Icon(widget.icon, color: c, size: 24)),
                ),
              ]),
            ),
            const SizedBox(height: 6),
            Text(widget.label, style: T.label(widget.enabled ? pal.text : pal.textFaint, size: 11.5), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
          ]),
        ),
      ),
    );
  }
}

class _Modes extends StatelessWidget {
  const _Modes({required this.mode, required this.enabled, required this.onChanged});
  final int mode;
  final bool enabled;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final items = [(1, 'mode_eco', Icons.eco_rounded, pal.mint), (0, 'mode_normal', Icons.speed_rounded, pal.ion), (2, 'mode_sport', Icons.local_fire_department_rounded, pal.copper)];
    final idx = items.indexWhere((e) => e.$1 == mode).clamp(0, 2);
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: pal.surface2.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(16)),
      child: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth / 3;
        final rtl = Directionality.of(context) == TextDirection.rtl;
        return Stack(children: [
          AnimatedPositioned(
            duration: const Duration(milliseconds: 460),
            curve: Curves.easeOutBack,
            left: (rtl ? 2 - idx : idx) * w,
            width: w,
            top: 0,
            bottom: 0,
            child: Container(
              decoration: BoxDecoration(
                color: items[idx].$4.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: items[idx].$4.withValues(alpha: 0.7)),
              ),
            ),
          ),
          Row(children: [
            for (final it in items)
              Expanded(
                child: Pressable(
                  enabled: enabled,
                  onTap: () => onChanged(it.$1),
                  child: Center(
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(it.$3, size: 16, color: it.$1 == mode ? it.$4 : pal.textDim),
                      const SizedBox(width: 6),
                      Text(it.$2.tr(), style: T.label(it.$1 == mode ? pal.text : pal.textDim, size: 12.5)),
                    ]),
                  ),
                ),
              ),
          ]),
        ]);
      }),
    );
  }
}
