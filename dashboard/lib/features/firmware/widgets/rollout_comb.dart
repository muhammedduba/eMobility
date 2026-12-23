import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/widgets/hex.dart';

/// A rollout as a honeycomb: one cell per scooter that fills with charge as
/// the update flashes, turns mint when done and coral when it failed.
class RolloutComb extends StatefulWidget {
  const RolloutComb({super.key, required this.progress, required this.serials});

  /// scooterId -> 0..100, or -1 when failed.
  final Map<int, double> progress;
  final Map<int, String> serials;

  @override
  State<RolloutComb> createState() => _RolloutCombState();
}

class _RolloutCombState extends State<RolloutComb> with SingleTickerProviderStateMixin {
  late final AnimationController _shimmer = AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();
  int? _hover;

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final ids = widget.progress.keys.toList()..sort();
    return LayoutBuilder(builder: (context, box) {
      const r = 22.0;
      final w = r * 1.5, h = r * math.sqrt(3);
      final cols = math.max(1, ((box.maxWidth - r) / w).floor());
      final rows = (ids.length / cols).ceil();
      Offset centre(int i) {
        final col = i % cols, row = i ~/ cols;
        return Offset(r + col * w, h / 2 + row * h + (col.isOdd ? h / 2 : 0));
      }

      final height = rows * h + h / 2 + 22;
      return SizedBox(
        height: height,
        child: MouseRegion(
          onHover: (e) {
            int? best;
            for (var i = 0; i < ids.length; i++) {
              if ((centre(i) - e.localPosition).distance < r * 0.9) best = i;
            }
            setState(() => _hover = best);
          },
          onExit: (_) => setState(() => _hover = null),
          child: AnimatedBuilder(
            animation: _shimmer,
            builder: (_, _) => CustomPaint(
              size: Size(box.maxWidth, height),
              painter: _CombPainter(
                [for (final id in ids) widget.progress[id]!],
                [for (var i = 0; i < ids.length; i++) centre(i)],
                r,
                pal,
                _shimmer.value,
                _hover,
                _hover == null ? null : '${widget.serials[ids[_hover!]] ?? '#${ids[_hover!]}'} · ${widget.progress[ids[_hover!]]! < 0 ? '—' : '${widget.progress[ids[_hover!]]!.round()}%'}',
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _CombPainter extends CustomPainter {
  _CombPainter(this.values, this.centres, this.r, this.pal, this.shimmer, this.hover, this.label);
  final List<double> values;
  final List<Offset> centres;
  final double r;
  final Palette pal;
  final double shimmer;
  final int? hover;
  final String? label;

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < values.length; i++) {
      final v = values[i];
      final c = centres[i];
      final rr = r * (hover == i ? 0.98 : 0.88);
      final hex = hexPath(c, rr, corner: 3);
      canvas.drawPath(hex, Paint()..color = pal.surface2);
      final failed = v < 0;
      final done = v >= 100;
      final col = failed ? pal.coral : (done ? pal.mint : pal.volt);
      final fill = failed ? 1.0 : (v / 100).clamp(0.0, 1.0);
      canvas.save();
      canvas.clipPath(hex);
      canvas.drawRect(Rect.fromLTRB(c.dx - rr, c.dy + rr - 2 * rr * fill, c.dx + rr, c.dy + rr), Paint()..color = col.withValues(alpha: failed || done ? 0.75 : 0.6));
      if (!failed && !done && v > 0) {
        // a bright band sweeping up through the cells being flashed
        final y = c.dy + rr - 2 * rr * ((shimmer + i * 0.07) % 1.0);
        canvas.drawRect(Rect.fromLTRB(c.dx - rr, y - 2, c.dx + rr, y + 2), Paint()..color = pal.text.withValues(alpha: 0.25));
      }
      canvas.restore();
      canvas.drawPath(hex, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = pal.line);
      if (done || failed) {
        final icon = failed ? Icons.close_rounded : Icons.check_rounded;
        final tp = TextPainter(
            text: TextSpan(text: String.fromCharCode(icon.codePoint), style: TextStyle(fontFamily: icon.fontFamily, fontSize: 16, color: pal.bg)),
            textDirection: TextDirection.ltr)
          ..layout();
        tp.paint(canvas, c - Offset(tp.width / 2, tp.height / 2));
      }
    }
    if (label != null) {
      final tp = TextPainter(text: TextSpan(text: label, style: T.number(pal.text, size: 12)), textDirection: TextDirection.ltr)..layout();
      tp.paint(canvas, Offset(0, size.height - tp.height));
    }
  }

  @override
  bool shouldRepaint(_CombPainter old) => true;
}
