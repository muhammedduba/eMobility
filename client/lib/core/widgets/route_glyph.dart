import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../design/palette.dart';

/// A ride's shape drawn without a map: the route fitted into the box, drawn
/// up to [progress] with a glowing head.
class RouteGlyph extends StatelessWidget {
  const RouteGlyph({super.key, required this.points, this.progress = 1, this.stroke = 2.4, this.color});
  final List<List<double>> points; // [lat, lng]
  final double progress;
  final double stroke;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return CustomPaint(painter: _GlyphPainter(points, progress, stroke, color ?? pal.volt, pal));
  }
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.pts, this.progress, this.stroke, this.color, this.pal);
  final List<List<double>> pts;
  final double progress;
  final double stroke;
  final Color color;
  final Palette pal;

  @override
  void paint(Canvas canvas, Size size) {
    if (pts.length < 2) return;
    var minLat = double.infinity, maxLat = -double.infinity, minLng = double.infinity, maxLng = -double.infinity;
    for (final p in pts) {
      minLat = math.min(minLat, p[0]);
      maxLat = math.max(maxLat, p[0]);
      minLng = math.min(minLng, p[1]);
      maxLng = math.max(maxLng, p[1]);
    }
    final kx = math.cos(((minLat + maxLat) / 2) * math.pi / 180);
    final w = math.max((maxLng - minLng) * kx, 1e-6);
    final h = math.max(maxLat - minLat, 1e-6);
    final pad = stroke * 3;
    final scale = math.min((size.width - pad * 2) / w, (size.height - pad * 2) / h);
    final ox = (size.width - w * scale) / 2;
    final oy = (size.height - h * scale) / 2;
    Offset map(List<double> p) => Offset(ox + (p[1] - minLng) * kx * scale, oy + (maxLat - p[0]) * scale);
    final path = Path()..moveTo(map(pts.first).dx, map(pts.first).dy);
    for (final p in pts.skip(1)) {
      final o = map(p);
      path.lineTo(o.dx, o.dy);
    }
    final m = path.computeMetrics().first;
    final shown = m.extractPath(0, m.length * progress.clamp(0, 1));
    canvas.drawPath(path, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeJoin = StrokeJoin.round
      ..color = pal.line.withValues(alpha: 0.6));
    canvas.drawPath(shown, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..shader = LinearGradient(colors: [pal.ion, color]).createShader(Offset.zero & size));
    final start = map(pts.first);
    canvas.drawCircle(start, stroke * 1.4, Paint()..color = pal.ion);
    final head = m.getTangentForOffset(m.length * progress.clamp(0, 1))?.position;
    if (head != null) {
      canvas.drawCircle(head, stroke * 3.2, Paint()
        ..color = color.withValues(alpha: 0.3)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, stroke * 2));
      canvas.drawCircle(head, stroke * 1.6, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter old) => old.progress != progress || old.pts != pts;
}
