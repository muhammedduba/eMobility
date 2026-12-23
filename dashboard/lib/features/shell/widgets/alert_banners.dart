import 'dart:async';
import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/data/live/fleet_live.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/press.dart';
import '../../../core/widgets/hex.dart';

/// Warnings and critical alerts drop in at the top corner as they happen,
/// stack up to three, and leave on their own after a while.
class AlertBanners extends StatefulWidget {
  const AlertBanners({super.key, required this.onOpen});
  final void Function(int? scooterId) onOpen;

  @override
  State<AlertBanners> createState() => _AlertBannersState();
}

class _AlertBannersState extends State<AlertBanners> {
  final List<(int, Map<String, dynamic>)> _items = [];
  StreamSubscription? _sub;
  final List<Timer> _timers = [];
  int _n = 0;

  @override
  void initState() {
    super.initState();
    _sub = context.read<FleetLive>().eventStream.listen((e) {
      if (e['type'] != 'alert' || e['severity'] == 'info') return;
      final id = _n++;
      setState(() {
        _items.insert(0, (id, e));
        if (_items.length > 3) _items.removeLast();
      });
      _timers.add(Timer(const Duration(seconds: 7), () {
        if (mounted) setState(() => _items.removeWhere((i) => i.$1 == id));
      }));
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PositionedDirectional(
      top: 78,
      end: 18,
      child: SizedBox(
        width: 340,
        child: Column(children: [
          for (final (id, a) in _items)
            _Banner(
              key: ValueKey(id),
              alert: a,
              onOpen: () {
                setState(() => _items.removeWhere((i) => i.$1 == id));
                widget.onOpen((a['scooterId'] as num?)?.toInt());
              },
              onClose: () => setState(() => _items.removeWhere((i) => i.$1 == id)),
            ),
        ]),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({super.key, required this.alert, required this.onOpen, required this.onClose});
  final Map<String, dynamic> alert;
  final VoidCallback onOpen;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final critical = alert['severity'] == 'critical';
    final c = critical ? pal.coral : pal.copper;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 620),
      curve: Curves.elasticOut,
      builder: (context, t, child) => Transform.translate(
        offset: Offset(0, -30 * (1 - t)),
        child: Opacity(opacity: t.clamp(0, 1), child: child),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Pressable(
          onTap: onOpen,
          haptic: false,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
                decoration: BoxDecoration(
                  color: pal.glass,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: c.withValues(alpha: 0.6)),
                  boxShadow: [BoxShadow(color: c.withValues(alpha: 0.25), blurRadius: 24, spreadRadius: -6)],
                ),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  HexBadge(icon: critical ? Icons.warning_rounded : Icons.info_rounded, color: c, size: 34),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('alert_${alert['type']}'.tr(), style: T.heading(pal.text, size: 14)),
                      const SizedBox(height: 2),
                      Text(alert['message'] as String? ?? '', style: T.body(pal.textDim, size: 12.5), maxLines: 2, overflow: TextOverflow.ellipsis),
                    ]),
                  ),
                  IconButton(
                    onPressed: onClose,
                    visualDensity: VisualDensity.compact,
                    icon: Icon(Icons.close_rounded, size: 18, color: pal.textDim),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
