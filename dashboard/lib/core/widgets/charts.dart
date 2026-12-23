import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../design/palette.dart';
import '../design/type.dart';
import '../motion/springs.dart';
import 'hex.dart';

/// Grows a chart in once, from 0 to 1.
class _Grow extends StatelessWidget {
  const _Grow({required this.builder, this.ms = 1100});
  final Widget Function(double t) builder;
  final int ms;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: ms),
        curve: Curves.linear,
        builder: (_, t, _) => builder(t),
      );
}

// --------------------------------------------------------------- cell bars

/// Bars made of battery cells that fill up one by one, so a day with more
/// rides "charges" higher. Hover shows the value.
class CellBars extends StatefulWidget {
  const CellBars({super.key, required this.values, required this.labels, this.color, this.format, this.height = 180, this.highlightLast = true});
  final List<double> values;
  final List<String> labels;
  final Color? color;
  final String Function(double v)? format;
  final double height;
  final bool highlightLast;

  @override
  State<CellBars> createState() => _CellBarsState();
}

class _CellBarsState extends State<CellBars> {
  int? _hover;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final c = widget.color ?? pal.volt;
    return SizedBox(
      height: widget.height,
      child: LayoutBuilder(builder: (context, box) {
        final n = widget.values.length;
        final slot = box.maxWidth / math.max(1, n);
        return MouseRegion(
          onHover: (e) => setState(() => _hover = (e.localPosition.dx / slot).floor().clamp(0, n - 1)),
          onExit: (_) => setState(() => _hover = null),
          child: _Grow(
            builder: (t) => CustomPaint(
              size: Size(box.maxWidth, widget.height),
              painter: _CellBarsPainter(widget.values, widget.labels, t, c, pal, _hover, widget.format, widget.highlightLast),
            ),
          ),
        );
      }),
    );
  }
}

class _CellBarsPainter extends CustomPainter {
  _CellBarsPainter(this.values, this.labels, this.t, this.color, this.pal, this.hover, this.format, this.highlightLast);
  final List<double> values;
  final List<String> labels;
  final double t;
  final Color color;
  final Palette pal;
  final int? hover;
  final String Function(double v)? format;
  final bool highlightLast;

  @override
  void paint(Canvas canvas, Size size) {
    final n = values.length;
    if (n == 0) return;
    final maxV = values.fold<double>(0, math.max);
    const labelH = 22.0, topPad = 26.0;
    final chartH = size.height - labelH - topPad;
    final slot = size.width / n;
    final barW = math.min(26.0, slot * 0.6);
    const cellH = 7.0, gap = 2.5;
    final cells = (chartH / (cellH + gap)).floor();
    for (var i = 0; i < n; i++) {
      final x = slot * i + slot / 2;
      final lit = maxV == 0 ? 0 : (values[i] / maxV * cells).round();
      // stagger: each bar starts a bit later
      final local = ((t * 1.6) - i / n * 0.6).clamp(0.0, 1.0);
      final shown = (lit * EmoSprings.outSoft.transform(local)).round();
      final isHover = hover == i;
      final isLast = highlightLast && i == n - 1;
      for (var k = 0; k < cells; k++) {
        final y = topPad + chartH - (k + 1) * (cellH + gap) + gap;
        final r = RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(x, y + cellH / 2), width: barW, height: cellH), const Radius.circular(2.5));
        final on = k < shown;
        final col = on
            ? (isHover || isLast ? color : color.withValues(alpha: 0.38 + 0.5 * (k / cells)))
            : pal.line.withValues(alpha: 0.35);
        canvas.drawRRect(r, Paint()..color = col);
      }
      if (isHover || (hover == null && isLast)) {
        final txt = format?.call(values[i]) ?? values[i].toStringAsFixed(0);
        final tp = TextPainter(text: TextSpan(text: txt, style: T.number(pal.text, size: 12, w: FontWeight.w700)), textDirection: TextDirection.ltr)..layout();
        final y = topPad + chartH - shown * (cellH + gap) - tp.height - 6;
        tp.paint(canvas, Offset(x - tp.width / 2, math.max(0, y)));
      }
      if (i < labels.length && (n <= 16 || i % 2 == 0)) {
        final tp = TextPainter(
            text: TextSpan(text: labels[i], style: T.label(isHover ? pal.text : pal.textFaint, size: 10.5)), textDirection: TextDirection.ltr)
          ..layout();
        tp.paint(canvas, Offset(x - tp.width / 2, size.height - labelH + 6));
      }
    }
  }

  @override
  bool shouldRepaint(_CellBarsPainter old) => old.t != t || old.hover != hover || old.values != values || old.pal != pal;
}

// --------------------------------------------------------------- hex heat

/// 24 hours as a honeycomb strip; the busier the hour, the brighter its cell.
class HexHeat extends StatefulWidget {
  const HexHeat({super.key, required this.values, this.color, this.unit = ''});
  final List<int> values;
  final Color? color;
  final String unit;

  @override
  State<HexHeat> createState() => _HexHeatState();
}

class _HexHeatState extends State<HexHeat> {
  int? _hover;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final c = widget.color ?? pal.volt;
    return LayoutBuilder(builder: (context, box) {
      final r = math.min(box.maxWidth / (12 * 1.5 + 0.6) / 1.0, 30.0) * 0.98;
      final h = r * math.sqrt(3);
      final height = h * 2 + h * 0.5 + 34;
      List<Offset> centres() {
        final out = <Offset>[];
        for (var i = 0; i < 24; i++) {
          final col = i % 12, row = i ~/ 12;
          out.add(Offset(r + col * r * 1.5, h / 2 + row * h + (col.isOdd ? h / 2 : 0)));
        }
        return out;
      }

      final cs = centres();
      return SizedBox(
        height: height,
        child: MouseRegion(
          onHover: (e) {
            int? best;
            var d = r;
            for (var i = 0; i < 24; i++) {
              final dd = (cs[i] - e.localPosition).distance;
              if (dd < d) {
                d = dd;
                best = i;
              }
            }
            setState(() => _hover = best);
          },
          onExit: (_) => setState(() => _hover = null),
          child: _Grow(
            ms: 1300,
            builder: (t) => CustomPaint(
              size: Size(box.maxWidth, height),
              painter: _HeatPainter(widget.values, cs, r, t, c, pal, _hover, widget.unit),
            ),
          ),
        ),
      );
    });
  }
}

class _HeatPainter extends CustomPainter {
  _HeatPainter(this.values, this.cs, this.r, this.t, this.color, this.pal, this.hover, this.unit);
  final List<int> values;
  final List<Offset> cs;
  final double r;
  final double t;
  final Color color;
  final Palette pal;
  final int? hover;
  final String unit;

  @override
  void paint(Canvas canvas, Size size) {
    final maxV = values.fold<int>(1, math.max);
    for (var i = 0; i < 24 && i < values.length; i++) {
      final local = ((t * 1.5) - i / 24 * 0.5).clamp(0.0, 1.0);
      final g = EmoSprings.outSoft.transform(local);
      final k = values[i] / maxV;
      final rr = r * 0.9 * g * (hover == i ? 1.06 : 1);
      final path = hexPath(cs[i], rr, corner: 3);
      canvas.drawPath(path, Paint()..color = Color.lerp(pal.surface2, color, 0.08 + 0.92 * k)!);
      if (k > 0.75) {
        canvas.drawPath(path, Paint()
          ..maskFilter = const MaskFilter.blur(BlurStyle.outer, 6)
          ..color = color.withValues(alpha: 0.5));
      }
      final tp = TextPainter(
          text: TextSpan(text: i.toString().padLeft(2, '0'), style: T.number(k > 0.55 ? pal.onVolt : pal.textDim, size: 10)),
          textDirection: TextDirection.ltr)
        ..layout();
      if (g > 0.6) tp.paint(canvas, cs[i] - Offset(tp.width / 2, tp.height / 2));
    }
    final h = hover;
    if (h != null && h < values.length) {
      final tp = TextPainter(
          text: TextSpan(children: [
            TextSpan(text: '${h.toString().padLeft(2, '0')}:00  ', style: T.number(pal.textDim, size: 12)),
            TextSpan(text: '${values[h]} $unit', style: T.number(pal.text, size: 12, w: FontWeight.w700)),
          ]),
          textDirection: TextDirection.ltr)
        ..layout();
      tp.paint(canvas, Offset(0, size.height - tp.height));
    }
  }

  @override
  bool shouldRepaint(_HeatPainter old) => old.t != t || old.hover != hover || old.pal != pal || old.values != values;
}

// -------------------------------------------------------------- status ring

class RingPart {
  const RingPart(this.label, this.value, this.color);
  final String label;
  final int value;
  final Color color;
}

/// A ring split by part, drawn in with a sweep; the centre shows the total
/// or the hovered part.
class StatusRing extends StatefulWidget {
  const StatusRing({super.key, required this.parts, required this.centerLabel, this.size = 170});
  final List<RingPart> parts;
  final String centerLabel;
  final double size;

  @override
  State<StatusRing> createState() => _StatusRingState();
}

class _StatusRingState extends State<StatusRing> {
  int? _hover;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final total = widget.parts.fold<int>(0, (a, p) => a + p.value);
    final h = _hover;
    return Row(children: [
      SizedBox(
        width: widget.size,
        height: widget.size,
        child: _Grow(
          ms: 1200,
          builder: (t) => CustomPaint(
            painter: _RingPainter(widget.parts, t, pal, h),
            child: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(h == null ? '$total' : '${widget.parts[h].value}', style: T.number(pal.text, size: 30, w: FontWeight.w700)),
                Text(h == null ? widget.centerLabel : widget.parts[h].label, style: T.label(pal.textDim, size: 11)),
              ]),
            ),
          ),
        ),
      ),
      const SizedBox(width: 18),
      Expanded(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          for (var i = 0; i < widget.parts.length; i++)
            MouseRegion(
              onEnter: (_) => setState(() => _hover = i),
              onExit: (_) => setState(() => _hover = null),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                margin: const EdgeInsets.symmetric(vertical: 2),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: h == i ? widget.parts[i].color.withValues(alpha: 0.12) : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(children: [
                  Container(width: 9, height: 9, decoration: ShapeDecoration(color: widget.parts[i].color, shape: const HexBorder(corner: 0))),
                  const SizedBox(width: 8),
                  Expanded(child: Text(widget.parts[i].label, style: T.label(pal.textDim, size: 12.5))),
                  Text('${widget.parts[i].value}', style: T.number(pal.text, size: 13)),
                ]),
              ),
            ),
        ]),
      ),
    ]);
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter(this.parts, this.t, this.pal, this.hover);
  final List<RingPart> parts;
  final double t;
  final Palette pal;
  final int? hover;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2 - 10;
    final total = parts.fold<int>(0, (a, p) => a + p.value);
    canvas.drawCircle(c, r, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..color = pal.line.withValues(alpha: 0.4));
    if (total == 0) return;
    final sweepAll = 2 * math.pi * EmoSprings.outSoft.transform(t);
    var a = -math.pi / 2;
    const gap = 0.05;
    for (var i = 0; i < parts.length; i++) {
      final s = parts[i].value / total * sweepAll;
      if (s > gap) {
        canvas.drawArc(
            Rect.fromCircle(center: c, radius: r),
            a + gap / 2,
            s - gap,
            false,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeCap = StrokeCap.round
              ..strokeWidth = hover == i ? 20 : 14
              ..color = parts[i].color);
      }
      a += s;
    }
  }

  @override
  bool shouldRepaint(_RingPainter old) => old.t != t || old.hover != hover || old.pal != pal;
}

// ---------------------------------------------------------- battery buckets

/// How many scooters sit in each 20 % battery band, drawn as five battery
/// packs whose fill is the share of the fleet.
class BatteryBands extends StatelessWidget {
  const BatteryBands({super.key, required this.buckets});
  final List<int> buckets;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final total = math.max(1, buckets.fold<int>(0, (a, b) => a + b));
    final colors = [pal.coral, pal.copper, pal.ion, pal.volt, pal.mint];
    return _Grow(
      builder: (t) => Row(children: [
        for (var i = 0; i < buckets.length; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Column(children: [
                Text('${buckets[i]}', style: T.number(pal.text, size: 16, w: FontWeight.w700)),
                const SizedBox(height: 6),
                SizedBox(
                  height: 92,
                  child: CustomPaint(
                    painter: _PackPainter(buckets[i] / total * EmoSprings.outSoft.transform(((t * 1.4) - i * 0.08).clamp(0, 1)), colors[i % colors.length], pal),
                    size: Size.infinite,
                  ),
                ),
                const SizedBox(height: 6),
                Text('${i * 20}–${i == 4 ? 100 : (i + 1) * 20}%', style: T.label(pal.textFaint, size: 10.5)),
              ]),
            ),
          ),
      ]),
    );
  }
}

class _PackPainter extends CustomPainter {
  _PackPainter(this.fill, this.color, this.pal);
  final double fill;
  final Color color;
  final Palette pal;

  @override
  void paint(Canvas canvas, Size size) {
    final w = math.min(size.width, 46.0);
    final body = RRect.fromRectAndRadius(Rect.fromLTWH((size.width - w) / 2, 8, w, size.height - 8), const Radius.circular(10));
    final cap = RRect.fromRectAndRadius(Rect.fromLTWH(size.width / 2 - w * 0.18, 2, w * 0.36, 7), const Radius.circular(3));
    canvas.drawRRect(cap, Paint()..color = pal.line);
    canvas.drawRRect(body, Paint()..color = pal.surface2);
    canvas.save();
    canvas.clipRRect(body);
    final h = (body.height) * fill.clamp(0, 1);
    final rect = Rect.fromLTWH(body.left, body.bottom - h, body.width, h);
    canvas.drawRect(rect, Paint()..shader = ui.Gradient.linear(rect.bottomCenter, rect.topCenter, [color, color.withValues(alpha: 0.65)]));
    canvas.restore();
    canvas.drawRRect(body, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = pal.line);
  }

  @override
  bool shouldRepaint(_PackPainter old) => old.fill != fill || old.pal != pal;
}

// --------------------------------------------------------------- sparkline

/// A filled line; [cursor] (0..1) draws a playhead.
class Sparkline extends StatelessWidget {
  const Sparkline({super.key, required this.values, this.color, this.cursor, this.height = 80, this.minZero = true});
  final List<double> values;
  final Color? color;
  final double? cursor;
  final double height;
  final bool minZero;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return SizedBox(
      height: height,
      child: _Grow(builder: (t) => CustomPaint(painter: _SparkPainter(values, color ?? pal.volt, pal, cursor, t, minZero), size: Size.infinite)),
    );
  }
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.v, this.color, this.pal, this.cursor, this.t, this.minZero);
  final List<double> v;
  final Color color;
  final Palette pal;
  final double? cursor;
  final double t;
  final bool minZero;

  @override
  void paint(Canvas canvas, Size size) {
    if (v.length < 2) return;
    final maxV = v.fold<double>(-1e9, math.max);
    final minV = minZero ? 0.0 : v.fold<double>(1e9, math.min);
    final span = math.max(1e-6, maxV - minV);
    Offset p(int i) => Offset(size.width * i / (v.length - 1), size.height - 4 - (v[i] - minV) / span * (size.height - 10));
    final line = Path()..moveTo(p(0).dx, p(0).dy);
    for (var i = 1; i < v.length; i++) {
      final a = p(i - 1), b = p(i);
      line.cubicTo((a.dx + b.dx) / 2, a.dy, (a.dx + b.dx) / 2, b.dy, b.dx, b.dy);
    }
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width * EmoSprings.outSoft.transform(t), size.height));
    final fill = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(fill, Paint()..shader = ui.Gradient.linear(Offset.zero, Offset(0, size.height), [color.withValues(alpha: 0.32), color.withValues(alpha: 0)]));
    canvas.drawPath(line, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = color);
    canvas.restore();
    final c = cursor;
    if (c != null) {
      final x = size.width * c.clamp(0, 1);
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), Paint()
        ..color = pal.text.withValues(alpha: 0.5)
        ..strokeWidth = 1);
      final i = (c * (v.length - 1)).round().clamp(0, v.length - 1);
      canvas.drawCircle(Offset(x, p(i).dy), 4.5, Paint()..color = color);
      canvas.drawCircle(Offset(x, p(i).dy), 4.5, Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = pal.bg);
    }
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.cursor != cursor || old.t != t || old.pal != pal || old.v != v;
}
