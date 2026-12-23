import 'package:material_ui/material_ui.dart';

import 'springs.dart';

/// Slides up and fades in after [delay]; children of a list pass their
/// index so they arrive one after another.
class RiseIn extends StatefulWidget {
  const RiseIn({
    super.key,
    required this.child,
    this.index = 0,
    this.step = const Duration(milliseconds: 45),
    this.delay = Duration.zero,
    this.offset = 22,
  });

  final Widget child;
  final int index;
  final Duration step;
  final Duration delay;
  final double offset;

  @override
  State<RiseIn> createState() => _RiseInState();
}

class _RiseInState extends State<RiseIn> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 620));

  @override
  void initState() {
    super.initState();
    final wait = widget.delay + widget.step * widget.index.clamp(0, 14);
    if (wait == Duration.zero) {
      _c.forward();
    } else {
      Future.delayed(wait, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = CurvedAnimation(parent: _c, curve: EmoSprings.outSoft);
    return AnimatedBuilder(
      animation: a,
      builder: (context, child) => Opacity(
        opacity: a.value.clamp(0, 1),
        child: Transform.translate(
          offset: Offset(0, (1 - a.value) * widget.offset),
          child: Transform.scale(scale: 0.98 + 0.02 * a.value, child: child),
        ),
      ),
      child: widget.child,
    );
  }
}
