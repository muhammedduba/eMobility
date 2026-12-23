import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/press.dart';
import '../../../core/motion/springs.dart';
import '../../../core/widgets/hex.dart';
import '../models/section.dart';

/// The side navigation drawn as a circuit bus: every section is a pad on one
/// trace, and the selected one holds a charge. Moving to another section
/// sends the charge down the trace on a spring, leaving a glowing wake.
class CircuitRail extends StatefulWidget {
  const CircuitRail({
    super.key,
    required this.section,
    required this.onSelect,
    required this.expanded,
    this.badges = const {},
    this.header,
    this.footer,
  });

  final Section section;

  /// Gets the global position of the tapped pad, for the page bloom.
  final void Function(Section section, Offset origin) onSelect;
  final bool expanded;
  final Map<Section, int> badges;
  final Widget? header;
  final Widget? footer;

  static const double itemHeight = 50;
  static const double padX = 34;

  @override
  State<CircuitRail> createState() => _CircuitRailState();
}

class _CircuitRailState extends State<CircuitRail> with TickerProviderStateMixin {
  late final AnimationController _pos = AnimationController.unbounded(vsync: this, value: widget.section.index.toDouble());
  late final AnimationController _wake = AnimationController(vsync: this, duration: const Duration(milliseconds: 900), value: 1);
  late final AnimationController _idle = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
  double _from = 0;
  final _listKey = GlobalKey();
  int? _hover;

  @override
  void didUpdateWidget(CircuitRail old) {
    super.didUpdateWidget(old);
    if (old.section != widget.section) {
      _from = _pos.value;
      _pos.animateWith(SpringSimulation(EmoSprings.bouncy, _pos.value, widget.section.index.toDouble(), _pos.velocity));
      _wake.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pos.dispose();
    _wake.dispose();
    _idle.dispose();
    super.dispose();
  }

  void _tap(Section s) {
    final box = _listKey.currentContext?.findRenderObject() as RenderBox?;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    var origin = Offset.zero;
    if (box != null) {
      final x = rtl ? box.size.width - CircuitRail.padX : CircuitRail.padX;
      origin = box.localToGlobal(Offset(x, s.index * CircuitRail.itemHeight + CircuitRail.itemHeight / 2));
    }
    widget.onSelect(s, origin);
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 380),
      curve: EmoSprings.emphasized,
      width: widget.expanded ? 248 : 84,
      decoration: BoxDecoration(
        color: pal.surface.withValues(alpha: pal.isDark ? 0.72 : 0.86),
        border: BorderDirectional(end: BorderSide(color: pal.line)),
      ),
      child: ClipRect(
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Column(children: [
            ?widget.header,
            const SizedBox(height: 12),
            Expanded(
              child: SingleChildScrollView(
                child: SizedBox(
                  key: _listKey,
                  height: Section.values.length * CircuitRail.itemHeight,
                  child: Stack(children: [
                    Positioned.fill(
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _BusPainter(
                            pos: _pos,
                            wake: _wake,
                            idle: _idle,
                            from: () => _from,
                            count: Section.values.length,
                            pal: pal,
                            rtl: rtl,
                            hover: _hover,
                          ),
                        ),
                      ),
                    ),
                    Column(children: [
                      for (final s in Section.values)
                        _RailItem(
                          section: s,
                          selected: s == widget.section,
                          expanded: widget.expanded,
                          badge: widget.badges[s] ?? 0,
                          onTap: () => _tap(s),
                          onHover: (h) => setState(() => _hover = h ? s.index : null),
                        ),
                    ]),
                  ]),
                ),
              ),
            ),
            ?widget.footer,
          ]),
        ),
      ),
    );
  }
}

class _RailItem extends StatelessWidget {
  const _RailItem({
    required this.section,
    required this.selected,
    required this.expanded,
    required this.badge,
    required this.onTap,
    required this.onHover,
  });

  final Section section;
  final bool selected;
  final bool expanded;
  final int badge;
  final VoidCallback onTap;
  final ValueChanged<bool> onHover;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final color = selected ? pal.text : pal.textDim;
    final item = MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => onHover(true),
      onExit: (_) => onHover(false),
      child: Pressable(
        onTap: onTap,
        haptic: false,
        scale: 0.97,
        semanticLabel: section.label.tr(),
        child: SizedBox(
          height: CircuitRail.itemHeight,
          child: Row(children: [
            // the pad sits under the icon; the painter draws the bus there
            SizedBox(
              width: CircuitRail.padX * 2,
              child: Center(
                child: AnimatedScale(
                  scale: selected ? 1.0 : 0.88,
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutBack,
                  child: Icon(section.icon, size: 20, color: selected ? pal.onVolt : color),
                ),
              ),
            ),
            Expanded(
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 220),
                opacity: expanded ? 1 : 0,
                child: Row(children: [
                  Expanded(
                    child: AnimatedDefaultTextStyle(
                      duration: const Duration(milliseconds: 260),
                      style: T.heading(color, size: 14.5).copyWith(fontWeight: selected ? FontWeight.w600 : FontWeight.w400),
                      child: Text(section.label.tr(), maxLines: 1, overflow: TextOverflow.clip, softWrap: false),
                    ),
                  ),
                  if (badge > 0)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 16),
                      child: _Badge(badge),
                    ),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
    if (expanded) return item;
    return Tooltip(
      message: section.label.tr(),
      waitDuration: const Duration(milliseconds: 300),
      child: Stack(clipBehavior: Clip.none, children: [
        item,
        if (badge > 0) PositionedDirectional(top: 6, start: 46, child: _Badge(badge, small: true)),
      ]),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.n, {this.small = false});
  final int n;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return TweenAnimationBuilder<double>(
      key: ValueKey(n),
      tween: Tween(begin: 1.5, end: 1),
      duration: const Duration(milliseconds: 480),
      curve: Curves.elasticOut,
      builder: (_, s, child) => Transform.scale(scale: s, child: child),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: small ? 5 : 7, vertical: small ? 1 : 2),
        decoration: BoxDecoration(color: pal.coral, borderRadius: BorderRadius.circular(10)),
        child: Text(n > 99 ? '99+' : '$n', style: T.number(Colors.white, size: small ? 9.5 : 11, w: FontWeight.w700)),
      ),
    );
  }
}

class _BusPainter extends CustomPainter {
  _BusPainter({
    required this.pos,
    required this.wake,
    required this.idle,
    required this.from,
    required this.count,
    required this.pal,
    required this.rtl,
    this.hover,
  }) : super(repaint: Listenable.merge([pos, wake, idle]));

  final Animation<double> pos;
  final Animation<double> wake;
  final Animation<double> idle;
  final double Function() from;
  final int count;
  final Palette pal;
  final bool rtl;
  final int? hover;

  double _y(double i) => i * CircuitRail.itemHeight + CircuitRail.itemHeight / 2;

  @override
  void paint(Canvas canvas, Size size) {
    final x = rtl ? size.width - CircuitRail.padX : CircuitRail.padX;
    final top = _y(0), bottom = _y(count - 1.0);

    // the bus
    canvas.drawLine(
        Offset(x, top),
        Offset(x, bottom),
        Paint()
          ..color = pal.line
          ..strokeWidth = 1.4);

    // idle current: a faint dot running down the bus
    final iy = top + (bottom - top) * idle.value;
    canvas.drawCircle(Offset(x, iy), 1.6, Paint()..color = pal.ion.withValues(alpha: 0.6));

    // pads
    for (var i = 0; i < count; i++) {
      final c = Offset(x, _y(i.toDouble()));
      final hovered = hover == i;
      canvas.drawPath(hexPath(c, hovered ? 19 : 17, rotation: math.pi / 6, corner: 4), Paint()..color = pal.surface2.withValues(alpha: hovered ? 1 : 0.85));
      canvas.drawPath(
          hexPath(c, hovered ? 19 : 17, rotation: math.pi / 6, corner: 4),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1
            ..color = hovered ? pal.voltInk.withValues(alpha: 0.6) : pal.line);
    }

    // wake: the stretch of bus the charge just travelled, fading out
    final w = wake.value;
    if (w < 1) {
      final y0 = _y(from()), y1 = _y(pos.value);
      final fade = 1 - EmoSprings.outSoft.transform(w);
      canvas.drawLine(
          Offset(x, y0),
          Offset(x, y1),
          Paint()
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round
            ..shader = ui.Gradient.linear(Offset(x, y0), Offset(x, y1), [
              pal.volt.withValues(alpha: 0),
              pal.volt.withValues(alpha: 0.9 * fade),
            ]));
    }

    // the charge itself, squashed by its speed like a drop
    final cy = _y(pos.value);
    final c = Offset(x, cy);
    canvas.drawCircle(c, 26, Paint()..shader = ui.Gradient.radial(c, 26, [pal.volt.withValues(alpha: 0.35), pal.volt.withValues(alpha: 0)]));
    canvas.save();
    canvas.translate(c.dx, c.dy);
    final stretch = (w < 1 ? (1 - w) : 0) * 0.12;
    canvas.scale(1 - stretch, 1 + stretch);
    canvas.drawPath(hexPath(Offset.zero, 19, rotation: math.pi / 6, corner: 4.5), Paint()..color = pal.volt);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_BusPainter old) => old.pal != pal || old.hover != hover || old.rtl != rtl;
}
