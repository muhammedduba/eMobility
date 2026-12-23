import 'package:material_ui/material_ui.dart';

import '../../../core/motion/hex_route.dart';
import '../../../core/motion/springs.dart';
import '../models/section.dart';

/// Shows one section's navigator. A new section blooms in over the old one
/// as a honeycomb that grows from the rail pad that was tapped.
class SectionSwitcher extends StatefulWidget {
  const SectionSwitcher({super.key, required this.section, required this.origin, required this.builder});
  final Section section;
  final Offset? origin;
  final Widget Function(Section section) builder;

  @override
  State<SectionSwitcher> createState() => _SectionSwitcherState();
}

class _SectionSwitcherState extends State<SectionSwitcher> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 720), value: 1)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) setState(() => _old = null);
    });
  Section? _old;

  @override
  void didUpdateWidget(SectionSwitcher old) {
    super.didUpdateWidget(old);
    if (old.section != widget.section) {
      _old = old.section;
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final old = _old;
    return Stack(fit: StackFit.expand, children: [
      if (old != null)
        KeyedSubtree(
          key: ValueKey(old),
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, child) {
              final t = EmoSprings.emphasized.transform(_c.value);
              return Opacity(
                opacity: (1 - t * 0.6).clamp(0, 1),
                child: Transform.scale(scale: 1 - 0.035 * t, child: child),
              );
            },
            child: IgnorePointer(child: TickerMode(enabled: false, child: widget.builder(old))),
          ),
        ),
      KeyedSubtree(
        key: ValueKey(widget.section),
        child: HexBloom(
          animation: CurvedAnimation(parent: _c, curve: Curves.linear),
          origin: widget.origin,
          enabled: old != null,
          cell: 40,
          child: widget.builder(widget.section),
        ),
      ),
    ]);
  }
}
