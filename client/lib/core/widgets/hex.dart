import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Flat-top hexagon of radius [r] around [c], with optional rounded corners.
Path hexPath(Offset c, double r, {double rotation = 0, double corner = 0}) {
  final path = Path();
  if (r <= 0) return path;
  final pts = [
    for (var i = 0; i < 6; i++)
      c + Offset.fromDirection(rotation + i * math.pi / 3, r),
  ];
  if (corner <= 0) {
    path.addPolygon(pts, true);
    return path;
  }
  final k = (corner / r).clamp(0.0, 0.5);
  for (var i = 0; i < 6; i++) {
    final p = pts[i];
    final prev = pts[(i + 5) % 6];
    final next = pts[(i + 1) % 6];
    final a = Offset.lerp(p, prev, k)!;
    final b = Offset.lerp(p, next, k)!;
    if (i == 0) {
      path.moveTo(a.dx, a.dy);
    } else {
      path.lineTo(a.dx, a.dy);
    }
    path.quadraticBezierTo(p.dx, p.dy, b.dx, b.dy);
  }
  path.close();
  return path;
}

/// A ShapeBorder hexagon, so any Material / Container can be hex shaped.
class HexBorder extends ShapeBorder {
  const HexBorder({this.corner = 6, this.side = BorderSide.none, this.pointy = false});
  final double corner;
  final BorderSide side;
  final bool pointy;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.width);

  Path _path(Rect rect) {
    final r = math.min(rect.width, rect.height) / 2;
    return hexPath(rect.center, r,
        rotation: pointy ? math.pi / 6 : 0, corner: corner);
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      _path(rect.deflate(side.width));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _path(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none || side.width == 0) return;
    canvas.drawPath(
        _path(rect.deflate(side.width / 2)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = side.width
          ..color = side.color);
  }

  @override
  ShapeBorder scale(double t) =>
      HexBorder(corner: corner * t, side: side.scale(t), pointy: pointy);
}

/// An icon sitting in a hexagon.
class HexBadge extends StatelessWidget {
  const HexBadge({
    super.key,
    required this.icon,
    required this.color,
    this.fill,
    this.size = 44,
    this.iconSize,
    this.outline = false,
  });

  final IconData icon;
  final Color color;
  final Color? fill;
  final double size;
  final double? iconSize;
  final bool outline;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: fill ?? color.withValues(alpha: 0.14),
          shape: HexBorder(
            corner: size * 0.12,
            pointy: true,
            side: outline
                ? BorderSide(color: color.withValues(alpha: 0.6), width: 1.2)
                : BorderSide.none,
          ),
        ),
        child: Icon(icon, size: iconSize ?? size * 0.44, color: color),
      ),
    );
  }
}
