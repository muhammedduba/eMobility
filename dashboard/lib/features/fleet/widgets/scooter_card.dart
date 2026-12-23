import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../core/data/live/fleet_live.dart';
import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/widgets/dash_kit.dart';
import '../../../core/widgets/hex.dart';
import '../../../core/widgets/live_pins.dart';

/// One scooter in the fleet grid. The hex lights up while it is ridden and
/// its rim shows the battery left.
class ScooterCard extends StatelessWidget {
  const ScooterCard({super.key, required this.info, required this.live, required this.onTap});
  final Map<String, dynamic> info;
  final LiveScooter? live;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final s = live;
    final c = s == null ? pal.textFaint : scooterColor(pal, s);
    final status = s?.status ?? info['status'] as String? ?? '';
    final battery = s?.battery ?? (info['battery'] as num?)?.toInt() ?? 0;
    return HoverPanel(
      onTap: onTap,
      glow: c,
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          SizedBox(
            width: 50,
            height: 50,
            child: CustomPaint(
              painter: _RimPainter(battery / 100, c, pal),
              child: Center(child: Icon(Icons.electric_scooter_rounded, size: 20, color: c)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(info['serialNumber'] as String? ?? '', style: T.number(pal.text, size: 14, w: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(
                (info['nickname'] as String? ?? '').isEmpty ? (info['model'] as String? ?? '') : info['nickname'] as String,
                style: T.label(pal.textDim, size: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ]),
          ),
          Tag('status_$status'.tr(), color: c),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          BatteryBar(pct: battery, width: 70),
          const Spacer(),
          if (s != null && s.speed > 0.5)
            Text('${s.speed.toStringAsFixed(1)} km/h', style: T.number(pal.text, size: 12.5))
          else
            Icon(s?.locked ?? true ? Icons.lock_rounded : Icons.lock_open_rounded, size: 15, color: pal.textFaint),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Icon(Icons.memory_rounded, size: 13, color: pal.textFaint),
          const SizedBox(width: 4),
          Text(s?.firmware ?? info['firmware'] as String? ?? '', style: T.number(pal.textFaint, size: 11)),
          const SizedBox(width: 10),
          if (s?.updating != null) ...[
            Icon(Icons.downloading_rounded, size: 13, color: pal.ion),
            const SizedBox(width: 4),
            Text('${s!.updating!.round()}%', style: T.number(pal.ion, size: 11)),
          ],
          const Spacer(),
          if (s?.rider != null)
            Flexible(
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.person_rounded, size: 13, color: pal.voltInk),
                const SizedBox(width: 3),
                Flexible(child: Text(s!.rider!, style: T.label(pal.text, size: 11.5), overflow: TextOverflow.ellipsis)),
              ]),
            )
          else if ((s?.errorCode ?? 0) != 0)
            Text('E${s!.errorCode}', style: T.number(pal.coral, size: 11.5, w: FontWeight.w700))
          else
            Text(info['organization'] as String? ?? '', style: T.label(pal.textFaint, size: 11), overflow: TextOverflow.ellipsis),
        ]),
      ]),
    );
  }
}

class _RimPainter extends CustomPainter {
  _RimPainter(this.fill, this.color, this.pal);
  final double fill;
  final Color color;
  final Palette pal;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 2;
    final hex = hexPath(c, r, rotation: 0.5236, corner: 5);
    canvas.drawPath(hex, Paint()..color = color.withValues(alpha: 0.12));
    canvas.drawPath(hex, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = pal.line);
    final m = hex.computeMetrics().first;
    canvas.drawPath(
        m.extractPath(0, m.length * fill.clamp(0, 1)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round
          ..color = pal.battery((fill * 100).round()));
  }

  @override
  bool shouldRepaint(_RimPainter old) => old.fill != fill || old.color != color || old.pal != pal;
}
