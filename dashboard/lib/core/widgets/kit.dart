import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../design/palette.dart';
import '../design/type.dart';
import '../motion/press.dart';
import '../motion/rise_in.dart';
import '../motion/rolling_number.dart';
import 'hex.dart';

// ------------------------------------------------------------------ backdrop

/// Faint honeycomb with charge pulses travelling along a few circuit traces.
class CircuitBackdrop extends StatefulWidget {
  const CircuitBackdrop({super.key, this.intensity = 1, this.animate = true});
  final double intensity;
  final bool animate;

  @override
  State<CircuitBackdrop> createState() => _CircuitBackdropState();
}

class _CircuitBackdropState extends State<CircuitBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 9));

  @override
  void initState() {
    super.initState();
    if (widget.animate) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return RepaintBoundary(
      child: CustomPaint(
        painter: _BackdropPainter(_c, pal, widget.intensity),
        size: Size.infinite,
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  _BackdropPainter(this.anim, this.pal, this.intensity) : super(repaint: anim);
  final Animation<double> anim;
  final Palette pal;
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = pal.bg);
    // vignette glow
    final glow = Paint()
      ..shader = ui.Gradient.radial(
        Offset(size.width * 0.85, size.height * 0.05),
        size.width * 0.9,
        [pal.volt.withValues(alpha: pal.isDark ? 0.07 : 0.10), pal.volt.withValues(alpha: 0)],
      );
    canvas.drawRect(Offset.zero & size, glow);
    final glow2 = Paint()
      ..shader = ui.Gradient.radial(
        Offset(size.width * 0.05, size.height * 0.95),
        size.width * 0.8,
        [pal.ion.withValues(alpha: pal.isDark ? 0.06 : 0.07), pal.ion.withValues(alpha: 0)],
      );
    canvas.drawRect(Offset.zero & size, glow2);

    // honeycomb dots
    const r = 26.0;
    final dot = Paint()..color = pal.line.withValues(alpha: 0.55 * intensity);
    final w = r * 1.5, h = r * math.sqrt(3);
    for (var col = 0; col * w < size.width + w; col++) {
      for (var row = 0; row * h < size.height + h; row++) {
        final c = Offset(col * w, row * h + (col.isOdd ? h / 2 : 0));
        canvas.drawCircle(c, 0.9, dot);
      }
    }

    // traces: right-angled paths with a 45 degree jog, like a PCB
    final traces = <List<Offset>>[
      [Offset(-10, size.height * 0.18), Offset(size.width * 0.32, size.height * 0.18),
        Offset(size.width * 0.40, size.height * 0.26), Offset(size.width + 10, size.height * 0.26)],
      [Offset(size.width * 0.78, -10), Offset(size.width * 0.78, size.height * 0.40),
        Offset(size.width * 0.70, size.height * 0.48), Offset(size.width * 0.70, size.height + 10)],
      [Offset(-10, size.height * 0.72), Offset(size.width * 0.22, size.height * 0.72),
        Offset(size.width * 0.30, size.height * 0.64), Offset(size.width * 0.58, size.height * 0.64)],
    ];
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = pal.line.withValues(alpha: 0.7 * intensity);
    for (var k = 0; k < traces.length; k++) {
      final t = traces[k];
      final path = Path()..moveTo(t.first.dx, t.first.dy);
      for (final p in t.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(path, line);
      // pad at the end
      canvas.drawCircle(t.last, 2.5, line);
      // travelling charge
      final metric = path.computeMetrics().first;
      final phase = (anim.value + k * 0.37) % 1.0;
      final pos = metric.getTangentForOffset(metric.length * phase)?.position;
      if (pos != null) {
        final c = k == 1 ? pal.ion : pal.volt;
        canvas.drawCircle(
            pos,
            7,
            Paint()
              ..color = c.withValues(alpha: 0.18 * intensity)
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
        canvas.drawCircle(pos, 1.8, Paint()..color = c.withValues(alpha: 0.9 * intensity));
      }
    }
  }

  @override
  bool shouldRepaint(_BackdropPainter old) => old.pal != pal;
}

// ------------------------------------------------------------------ panels

class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.radius = 24,
    this.color,
    this.border,
    this.glow,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? color;
  final Color? border;
  final Color? glow;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? pal.surface.withValues(alpha: pal.isDark ? 0.86 : 0.92),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border ?? pal.line.withValues(alpha: 0.8)),
        boxShadow: [
          if (glow != null)
            BoxShadow(color: glow!.withValues(alpha: 0.22), blurRadius: 30, spreadRadius: -6),
          if (!pal.isDark)
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.05), blurRadius: 18, offset: const Offset(0, 6)),
        ],
      ),
      child: child,
    );
  }
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(4, 22, 4, 10),
      child: Row(children: [
        Container(width: 6, height: 6, decoration: ShapeDecoration(color: pal.voltInk, shape: const HexBorder(corner: 0))),
        const SizedBox(width: 8),
        Expanded(child: Text(text.toUpperCase(), style: T.tag(pal.textDim, size: 11))),
        ?trailing,
      ]),
    );
  }
}

// ------------------------------------------------------------------ buttons

class VoltButton extends StatelessWidget {
  const VoltButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.busy = false,
    this.color,
    this.textColor,
    this.expand = true,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool busy;
  final Color? color;
  final Color? textColor;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final bg = color ?? pal.volt;
    final fg = textColor ?? pal.onVolt;
    return Pressable(
      onTap: busy ? null : onTap,
      enabled: onTap != null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        height: 58,
        width: expand ? double.infinity : null,
        padding: const EdgeInsets.symmetric(horizontal: 26),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(color: bg.withValues(alpha: 0.35), blurRadius: 24, offset: const Offset(0, 8), spreadRadius: -8),
          ],
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: busy
                  ? HexSpinner(key: const ValueKey('b'), size: 22, color: fg)
                  : Row(key: const ValueKey('l'), mainAxisSize: MainAxisSize.min, children: [
                      if (icon != null) ...[Icon(icon, color: fg, size: 20), const SizedBox(width: 10)],
                      Text(label, style: T.heading(fg, size: 16)),
                    ]),
            ),
          ],
        ),
      ),
    );
  }
}

class GhostButton extends StatelessWidget {
  const GhostButton({super.key, required this.label, required this.onTap, this.icon, this.color});
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final c = color ?? pal.text;
    return Pressable(
      onTap: onTap,
      child: Container(
        height: 54,
        padding: const EdgeInsets.symmetric(horizontal: 22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: pal.line),
          color: pal.surface.withValues(alpha: 0.5),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, mainAxisAlignment: MainAxisAlignment.center, children: [
          if (icon != null) ...[Icon(icon, color: c, size: 19), const SizedBox(width: 8)],
          Flexible(child: Text(label, style: T.heading(c, size: 15), overflow: TextOverflow.ellipsis)),
        ]),
      ),
    );
  }
}

class HexIconButton extends StatelessWidget {
  const HexIconButton({super.key, required this.icon, required this.onTap, this.color, this.size = 44, this.tooltip});
  final IconData icon;
  final VoidCallback? onTap;
  final Color? color;
  final double size;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Pressable(
      onTap: onTap,
      semanticLabel: tooltip,
      scale: 0.9,
      child: SizedBox(
        width: size,
        height: size,
        child: DecoratedBox(
          decoration: ShapeDecoration(
            color: pal.surface.withValues(alpha: 0.9),
            shape: HexBorder(pointy: true, corner: size * 0.14, side: BorderSide(color: pal.line)),
          ),
          child: Icon(icon, size: size * 0.42, color: color ?? pal.text),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ scaffold

/// Page frame: circuit backdrop, a glass top bar that blurs what scrolls
/// under it, and a bouncing body.
class AppPage extends StatelessWidget {
  const AppPage({
    super.key,
    this.title,
    this.subtitle,
    required this.children,
    this.actions = const [],
    this.showBack = true,
    this.bottom,
    this.padding = const EdgeInsets.fromLTRB(20, 8, 20, 32),
    this.onBack,
  });

  final String? title;
  final String? subtitle;
  final List<Widget> children;
  final List<Widget> actions;
  final bool showBack;
  final Widget? bottom;
  final EdgeInsets padding;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final top = MediaQuery.paddingOf(context).top;
    const barH = 64.0;
    return Scaffold(
      backgroundColor: pal.bg,
      body: Stack(
        children: [
          const Positioned.fill(child: CircuitBackdrop()),
          Positioned.fill(
            child: ListView(
              physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
              padding: padding.copyWith(top: top + barH + padding.top, bottom: padding.bottom + (bottom == null ? 0 : 96)),
              children: [
                if (title != null)
                  RiseIn(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 6, top: 4),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(title!, style: T.title(pal.text, size: 30)),
                        if (subtitle != null) ...[
                          const SizedBox(height: 6),
                          Text(subtitle!, style: T.body(pal.textDim)),
                        ],
                      ]),
                    ),
                  ),
                for (var i = 0; i < children.length; i++) RiseIn(index: i + 1, child: children[i]),
              ],
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: ClipRect(
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Container(
                  height: top + barH,
                  padding: EdgeInsets.only(top: top, left: 14, right: 14),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [pal.bg.withValues(alpha: 0.92), pal.bg.withValues(alpha: 0.55)],
                    ),
                  ),
                  child: Row(children: [
                    if (showBack && Navigator.of(context).canPop())
                      HexIconButton(
                        icon: Directionality.of(context) == TextDirection.rtl
                            ? Icons.arrow_forward_rounded
                            : Icons.arrow_back_rounded,
                        tooltip: 'back'.tr(),
                        onTap: onBack ?? () => Navigator.of(context).maybePop(),
                      ),
                    const Spacer(),
                    ...actions,
                  ]),
                ),
              ),
            ),
          ),
          if (bottom != null)
            Positioned(
              left: 20,
              right: 20,
              bottom: MediaQuery.paddingOf(context).bottom + 16,
              child: RiseIn(delay: const Duration(milliseconds: 200), child: bottom!),
            ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ data

class StatTile extends StatelessWidget {
  const StatTile({
    super.key,
    required this.label,
    required this.value,
    this.unit = '',
    this.icon,
    this.color,
    this.compact = false,
  });

  final String label;
  final String value;
  final String unit;
  final IconData? icon;
  final Color? color;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Panel(
      padding: EdgeInsets.all(compact ? 14 : 16),
      radius: 20,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (icon != null) ...[Icon(icon, size: 15, color: color ?? pal.textDim), const SizedBox(width: 6)],
          Expanded(child: Text(label, style: T.label(pal.textDim), maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]),
        SizedBox(height: compact ? 8 : 12),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Flexible(child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: RollingText(value, style: T.number(color ?? pal.text, size: compact ? 20 : 24, w: FontWeight.w700)))),
          if (unit.isNotEmpty) ...[
            const SizedBox(width: 4),
            Padding(padding: const EdgeInsets.only(bottom: 2), child: Text(unit, style: T.label(pal.textDim))),
          ],
        ]),
      ]),
    );
  }
}

/// Seven hexes lighting up in turn, as a loader.
class HexSpinner extends StatefulWidget {
  const HexSpinner({super.key, this.size = 40, this.color});
  final double size;
  final Color? color;

  @override
  State<HexSpinner> createState() => _HexSpinnerState();
}

class _HexSpinnerState extends State<HexSpinner> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1300))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? context.pal.volt;
    return SizedBox.square(
      dimension: widget.size,
      child: CustomPaint(painter: _SpinPainter(_c, color)),
    );
  }
}

class _SpinPainter extends CustomPainter {
  _SpinPainter(this.a, this.color) : super(repaint: a);
  final Animation<double> a;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 6.2;
    final c = size.center(Offset.zero);
    final cells = [
      Offset.zero,
      for (var i = 0; i < 6; i++) Offset.fromDirection(math.pi / 6 + i * math.pi / 3, r * 1.8),
    ];
    for (var i = 0; i < cells.length; i++) {
      final phase = i == 0 ? (a.value * 2) % 1 : (a.value - (i - 1) / 6) % 1;
      final k = math.pow(1 - phase, 3).toDouble();
      canvas.drawPath(
        hexPath(c + cells[i], r * (0.55 + 0.4 * k), corner: r * 0.2),
        Paint()..color = color.withValues(alpha: 0.18 + 0.82 * k),
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class LoadingView extends StatelessWidget {
  const LoadingView({super.key, this.label});
  final String? label;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Scaffold(
      backgroundColor: pal.bg,
      body: Stack(children: [
        const Positioned.fill(child: CircuitBackdrop()),
        Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const HexSpinner(size: 56),
            const SizedBox(height: 18),
            Text(label ?? 'loading'.tr(), style: T.label(pal.textDim)),
          ]),
        ),
      ]),
    );
  }
}

class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.icon,
    required this.title,
    this.body,
    this.actionLabel,
    this.onAction,
    this.secondaryLabel,
    this.onSecondary,
    this.color,
  });

  final IconData icon;
  final String title;
  final String? body;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Padding(
      padding: const EdgeInsets.all(28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        HexBadge(icon: icon, color: color ?? pal.coral, size: 76),
        const SizedBox(height: 20),
        Text(title, style: T.title(pal.text, size: 22), textAlign: TextAlign.center),
        if (body != null) ...[
          const SizedBox(height: 10),
          Text(body!, style: T.body(pal.textDim), textAlign: TextAlign.center),
        ],
        if (actionLabel != null) ...[
          const SizedBox(height: 24),
          VoltButton(label: actionLabel!, onTap: onAction),
        ],
        if (secondaryLabel != null) ...[
          const SizedBox(height: 10),
          GhostButton(label: secondaryLabel!, onTap: onSecondary),
        ],
      ]),
    );
  }
}

// ------------------------------------------------------------------ toasts

final _toastKey = GlobalKey<_ToastHostState>();

/// Hosts toasts above every page.
class ToastHost extends StatefulWidget {
  ToastHost({required this.child}) : super(key: _toastKey);
  final Widget child;

  @override
  State<ToastHost> createState() => _ToastHostState();
}

class _ToastHostState extends State<ToastHost> {
  final List<(int, String, bool)> _items = [];
  int _n = 0;

  void show(String message, bool isError) {
    final id = _n++;
    setState(() => _items.add((id, message, isError)));
    Future.delayed(const Duration(milliseconds: 3200), () {
      if (mounted) setState(() => _items.removeWhere((e) => e.$1 == id));
    });
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Stack(children: [
      widget.child,
      Positioned(
        top: top + 8,
        left: 16,
        right: 16,
        child: IgnorePointer(
          child: Column(children: [
            for (final t in _items)
              RiseIn(key: ValueKey(t.$1), offset: -18, child: _Toast(message: t.$2, isError: t.$3)),
          ]),
        ),
      ),
    ]);
  }
}

class _Toast extends StatelessWidget {
  const _Toast({required this.message, required this.isError});
  final String message;
  final bool isError;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final c = isError ? pal.coral : pal.mint;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              color: pal.glass,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: c.withValues(alpha: 0.5)),
            ),
            child: Row(children: [
              Icon(isError ? Icons.error_outline_rounded : Icons.check_circle_outline_rounded, color: c, size: 20),
              const SizedBox(width: 10),
              Expanded(child: Text(message, style: T.body(pal.text, size: 14))),
            ]),
          ),
        ),
      ),
    );
  }
}

void showMessage(BuildContext context, {required String message, bool isError = false}) {
  if (isError) {
    HapticFeedback.heavyImpact();
  } else {
    HapticFeedback.lightImpact();
  }
  _toastKey.currentState?.show(message, isError);
}

// ------------------------------------------------------------------ sheets

Future<R?> showGlassSheet<R>(BuildContext context, {required WidgetBuilder builder}) {
  return showModalBottomSheet<R>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (ctx) {
      final pal = ctx.pal;
      return Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
          child: BackdropFilter(
            filter: ui.ImageFilter.blur(sigmaX: 26, sigmaY: 26),
            child: Container(
              decoration: BoxDecoration(
                color: pal.glass,
                border: Border(top: BorderSide(color: pal.line)),
              ),
              padding: EdgeInsets.fromLTRB(22, 12, 22, MediaQuery.paddingOf(ctx).bottom + 22),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 40, height: 4, decoration: BoxDecoration(color: pal.line, borderRadius: BorderRadius.circular(4))),
                const SizedBox(height: 18),
                builder(ctx),
              ]),
            ),
          ),
        ),
      );
    },
  );
}

Future<bool> confirmSheet(BuildContext context,
    {required String title, required String body, required String confirm, Color? color, IconData icon = Icons.help_outline_rounded}) async {
  final r = await showGlassSheet<bool>(context, builder: (ctx) {
    final pal = ctx.pal;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Center(child: HexBadge(icon: icon, color: color ?? pal.coral, size: 64)),
      const SizedBox(height: 16),
      Text(title, style: T.title(pal.text, size: 22), textAlign: TextAlign.center),
      const SizedBox(height: 8),
      Text(body, style: T.body(pal.textDim), textAlign: TextAlign.center),
      const SizedBox(height: 22),
      VoltButton(label: confirm, color: color ?? pal.coral, textColor: Colors.white, onTap: () => Navigator.pop(ctx, true)),
      const SizedBox(height: 10),
      GhostButton(label: 'cancel'.tr(), onTap: () => Navigator.pop(ctx, false)),
    ]);
  });
  return r ?? false;
}

/// A capsule with a pulsing dot, for connection states.
class StatusPill extends StatefulWidget {
  const StatusPill({super.key, required this.label, required this.color, this.pulse = true});
  final String label;
  final Color color;
  final bool pulse;

  @override
  State<StatusPill> createState() => _StatusPillState();
}

class _StatusPillState extends State<StatusPill> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: widget.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(40),
        border: Border.all(color: widget.color.withValues(alpha: 0.35)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(
          width: 14,
          height: 14,
          child: AnimatedBuilder(
            animation: _c,
            builder: (_, _) => CustomPaint(painter: _PulseDot(widget.pulse ? _c.value : 0, widget.color)),
          ),
        ),
        const SizedBox(width: 7),
        Text(widget.label, style: T.label(pal.text, size: 12)),
      ]),
    );
  }
}

class _PulseDot extends CustomPainter {
  _PulseDot(this.t, this.color);
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    if (t > 0) {
      canvas.drawCircle(c, 3 + 5 * t, Paint()..color = color.withValues(alpha: 0.5 * (1 - t)));
    }
    canvas.drawCircle(c, 3.2, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PulseDot old) => old.t != t || old.color != color;
}
