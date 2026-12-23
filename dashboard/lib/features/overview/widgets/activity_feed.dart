import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/live/fleet_live.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/widgets/hex.dart';

/// What just happened in the fleet, newest on top; new lines slide down in.
class ActivityFeed extends StatelessWidget {
  const ActivityFeed({super.key, this.onScooter, this.max = 14});
  final ValueChanged<int>? onScooter;
  final int max;

  static (IconData, Color, String) describe(BuildContext context, Map<String, dynamic> e, FleetLive live) {
    final pal = context.pal;
    final sid = (e['scooterId'] as num?)?.toInt();
    final serial = sid == null ? '' : (live.scooters[sid]?.serial ?? '#$sid');
    switch (e['type']) {
      case 'rideStarted':
        return (Icons.play_arrow_rounded, pal.volt, 'ev_ride_started'.tr(args: [e['rider'] as String? ?? '', serial]));
      case 'rideEnded':
        final km = ((e['distanceM'] as num?) ?? 0) / 1000;
        return (Icons.flag_rounded, pal.ion, 'ev_ride_ended'.tr(args: [serial, km.toStringAsFixed(1)]));
      case 'alert':
        final c = e['severity'] == 'critical' ? pal.coral : (e['severity'] == 'warning' ? pal.copper : pal.ion);
        return (Icons.warning_amber_rounded, c, e['message'] as String? ?? '');
      case 'charged':
        return (Icons.battery_charging_full_rounded, pal.mint, 'ev_charged'.tr(args: [serial]));
      case 'ring':
        return (Icons.notifications_active_rounded, pal.copper, 'ev_ring'.tr(args: [serial]));
      case 'rollout':
        return (Icons.system_update_alt_rounded, pal.ion, e['done'] == true ? 'ev_rollout_done'.tr() : 'ev_rollout'.tr());
      case 'command':
        return (Icons.bolt_rounded, pal.voltInk, 'ev_command'.tr(args: [e['name'] as String? ?? '${e['byte'] ?? ''}', serial]));
      case 'refused':
        return (Icons.block_rounded, pal.copper, 'ev_refused'.tr(args: [serial]));
      case 'restarting' || 'restarted':
        return (Icons.restart_alt_rounded, pal.ion, 'ev_restart'.tr(args: [serial]));
      default:
        return (Icons.circle, pal.textDim, '${e['type']} $serial');
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final live = context.watch<FleetLive>();
    final events = live.events.take(max).toList();
    if (events.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 30),
        child: Center(child: Text('feed_waiting'.tr(), style: T.body(pal.textFaint, size: 13))),
      );
    }
    return Column(children: [
      for (var i = 0; i < events.length; i++)
        _FeedLine(
          key: ValueKey('${events[i]['at']}-${events[i]['type']}-${events[i]['scooterId']}-${events[i]['id']}'),
          event: events[i],
          live: live,
          last: i == events.length - 1,
          onTap: onScooter == null || events[i]['scooterId'] == null ? null : () => onScooter!((events[i]['scooterId'] as num).toInt()),
        ),
    ]);
  }
}

class _FeedLine extends StatelessWidget {
  const _FeedLine({super.key, required this.event, required this.live, required this.last, this.onTap});
  final Map<String, dynamic> event;
  final FleetLive live;
  final bool last;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final (icon, color, text) = ActivityFeed.describe(context, event, live);
    final at = DateTime.tryParse(event['at'] as String? ?? '')?.toLocal();
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 520),
      curve: Curves.easeOutCubic,
      builder: (_, t, child) => Align(
        alignment: Alignment.topCenter,
        heightFactor: t,
        child: Opacity(opacity: t, child: Transform.translate(offset: Offset(0, -10 * (1 - t)), child: child)),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            SizedBox(
              width: 34,
              child: Column(children: [
                const SizedBox(height: 8),
                Container(
                  width: 22,
                  height: 22,
                  decoration: ShapeDecoration(color: color.withValues(alpha: 0.16), shape: const HexBorder(pointy: true, corner: 3)),
                  child: Icon(icon, size: 13, color: color),
                ),
                if (!last) Expanded(child: Container(width: 1, color: pal.line)),
              ]),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 9),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(text, style: T.body(pal.text, size: 13), maxLines: 2, overflow: TextOverflow.ellipsis),
                  if (at != null) Text(DateFormat.Hms().format(at), style: T.number(pal.textFaint, size: 10.5)),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
