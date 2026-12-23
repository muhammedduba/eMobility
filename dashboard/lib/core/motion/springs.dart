import 'package:material_ui/material_ui.dart';
import 'package:flutter/physics.dart';

/// Spring presets tuned to feel like iOS: quick, soft landing, no wobble
/// unless asked.
class EmoSprings {
  static const SpringDescription snappy =
      SpringDescription(mass: 1, stiffness: 420, damping: 38);
  static const SpringDescription gentle =
      SpringDescription(mass: 1, stiffness: 170, damping: 24);
  static const SpringDescription bouncy =
      SpringDescription(mass: 1, stiffness: 300, damping: 16);
  static const SpringDescription lazy =
      SpringDescription(mass: 1, stiffness: 90, damping: 18);

  static const Curve emphasized = Cubic(0.2, 0.0, 0.0, 1.0);
  static const Curve outSoft = Cubic(0.16, 1, 0.3, 1);
}

/// Animates a double towards [value] on a spring whenever it changes.
class SpringValue extends StatefulWidget {
  const SpringValue({
    super.key,
    required this.value,
    required this.builder,
    this.spring = EmoSprings.gentle,
    this.child,
  });

  final double value;
  final SpringDescription spring;
  final Widget Function(BuildContext context, double value, Widget? child) builder;
  final Widget? child;

  @override
  State<SpringValue> createState() => _SpringValueState();
}

class _SpringValueState extends State<SpringValue>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController.unbounded(vsync: this, value: widget.value);

  @override
  void didUpdateWidget(covariant SpringValue old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) {
      _c.animateWith(SpringSimulation(
          widget.spring, _c.value, widget.value, _c.velocity));
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
      animation: _c,
      builder: (context, child) => widget.builder(context, _c.value, child),
      child: widget.child);
}
