import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoRouteTransitionMixin;
import 'package:material_ui/material_ui.dart';

import '../design/palette.dart';
import '../widgets/hex.dart';
import 'springs.dart';

/// Remembers where the last finger came down, so a page can open from the
/// spot that was touched.
class TapOrigin extends StatelessWidget {
  const TapOrigin({super.key, required this.child});
  final Widget child;

  static Offset? last;

  @override
  Widget build(BuildContext context) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) => last = e.position,
        child: child,
      );
}

/// The signature page transition: the new page "charges in" as a honeycomb
/// that grows cell by cell from the touch point, with a volt-coloured wave
/// front. Swiping from the edge goes back like on iOS.
class HexRoute<T> extends PageRoute<T> with CupertinoRouteTransitionMixin<T> {
  HexRoute({
    required this.builder,
    super.settings,
    Offset? origin,
    this.maintainState = true,
  }) : origin = origin ?? TapOrigin.last;

  final WidgetBuilder builder;
  final Offset? origin;

  @override
  final bool maintainState;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 640);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 440);

  @override
  String? get title => null;

  @override
  Widget buildContent(BuildContext context) => builder(context);

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    final gesture = popGestureInProgress;
    final slide = CupertinoRouteTransitionMixin.buildPageTransitions<T>(
      this,
      context,
      gesture ? animation : const AlwaysStoppedAnimation(1.0),
      gesture ? secondaryAnimation : const AlwaysStoppedAnimation(0.0),
      child,
    );
    return _Recede(
      animation: secondaryAnimation,
      child: HexBloom(
        animation: animation,
        enabled: !gesture,
        origin: origin,
        child: slide,
      ),
    );
  }
}

/// The page underneath gently sinks while the next one blooms over it.
class _Recede extends StatelessWidget {
  const _Recede({required this.animation, required this.child});
  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final t = EmoSprings.emphasized.transform(animation.value.clamp(0, 1));
        if (t == 0) return child!;
        return Transform.scale(
          scale: 1 - 0.06 * t,
          child: ColorFiltered(
            colorFilter: ColorFilter.mode(
                Colors.black.withValues(alpha: 0.35 * t), BlendMode.srcATop),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

class HexBloom extends StatelessWidget {
  const HexBloom({
    super.key,
    required this.animation,
    required this.child,
    this.origin,
    this.enabled = true,
    this.cell = 30,
  });

  final Animation<double> animation;
  final Widget child;
  final Offset? origin;
  final bool enabled;
  final double cell;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        final p = animation.value;
        if (!enabled || p >= 1) return child!;
        return LayoutBuilder(builder: (context, box) {
          final size = box.biggest;
          final box0 = context.findRenderObject() as RenderBox?;
          var o = origin ?? Offset(size.width / 2, size.height * 0.62);
          if (origin != null && box0 != null && box0.hasSize) {
            o = box0.globalToLocal(origin!);
          }
          final grid = HexGrid(size, cell, o);
          return Stack(
            fit: StackFit.expand,
            children: [
              ClipPath(clipper: _BloomClipper(grid, p), child: child),
              IgnorePointer(
                child: CustomPaint(
                  painter: _WavePainter(grid, p, pal.volt),
                ),
              ),
            ],
          );
        });
      },
    );
  }
}

/// Hex cell centres covering a rectangle, with each cell's normalised
/// distance from an origin.
class HexGrid {
  HexGrid(Size size, this.r, Offset origin) {
    final w = r * 1.5;
    final h = r * math.sqrt(3);
    var maxD = 1.0;
    for (final c in [
      Offset.zero,
      Offset(size.width, 0),
      Offset(0, size.height),
      Offset(size.width, size.height)
    ]) {
      maxD = math.max(maxD, (c - origin).distance);
    }
    for (var col = -1; col * w < size.width + w; col++) {
      for (var row = -1; row * h < size.height + h; row++) {
        final c = Offset(col * w, row * h + (col.isOdd ? h / 2 : 0));
        centres.add(c);
        dist.add(((c - origin).distance / maxD).clamp(0, 1));
      }
    }
  }

  final double r;
  final List<Offset> centres = [];
  final List<double> dist = [];

  /// 0..1 growth of cell [i] at overall progress [p].
  double grow(int i, double p) {
    final local = ((p * 1.5 - dist[i] * 0.5) / 1.0).clamp(0.0, 1.0);
    return EmoSprings.outSoft.transform(local);
  }
}

class _BloomClipper extends CustomClipper<Path> {
  _BloomClipper(this.grid, this.p);
  final HexGrid grid;
  final double p;

  @override
  Path getClip(Size size) {
    final path = Path();
    for (var i = 0; i < grid.centres.length; i++) {
      final g = grid.grow(i, p);
      if (g <= 0) continue;
      path.addPath(hexPath(grid.centres[i], grid.r * 1.02 * g), Offset.zero);
    }
    return path;
  }

  @override
  bool shouldReclip(_BloomClipper old) => old.p != p;
}

class _WavePainter extends CustomPainter {
  _WavePainter(this.grid, this.p, this.color);
  final HexGrid grid;
  final double p;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    for (var i = 0; i < grid.centres.length; i++) {
      final g = grid.grow(i, p);
      if (g <= 0.02 || g >= 0.98) continue;
      final front = (g * (1 - g) * 4).clamp(0.0, 1.0);
      paint.color = color.withValues(alpha: 0.85 * front);
      canvas.drawPath(hexPath(grid.centres[i], grid.r * g * 0.96), paint);
    }
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.p != p;
}
