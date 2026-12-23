import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/motion/springs.dart';
import '../../../core/widgets/hex.dart';

/// Slide a hex "plug" along a copper trace to close the circuit (unlock),
/// or back to open it (lock). Charge particles run along the trace while the
/// scooter is live.
class LockSlider extends StatefulWidget {
  const LockSlider({
    super.key,
    required this.locked,
    required this.onCommit,
    required this.lockedLabel,
    required this.unlockedLabel,
    this.busy = false,
    this.enabled = true,
  });

  final bool locked;
  final bool busy;
  final bool enabled;
  final VoidCallback onCommit;
  final String lockedLabel;
  final String unlockedLabel;

  @override
  State<LockSlider> createState() => _LockSliderState();
}

class _LockSliderState extends State<LockSlider> with TickerProviderStateMixin {
  late final AnimationController _pos = AnimationController.unbounded(vsync: this, value: widget.locked ? 0 : 1);
  late final AnimationController _flow =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();
  double? _dragStart;
  bool _armed = false;

  @override
  void didUpdateWidget(covariant LockSlider old) {
    super.didUpdateWidget(old);
    if (old.locked != widget.locked) _springTo(widget.locked ? 0 : 1);
  }

  void _springTo(double v) =>
      _pos.animateWith(SpringSimulation(EmoSprings.bouncy, _pos.value, v, _pos.velocity));

  @override
  void dispose() {
    _pos.dispose();
    _flow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return LayoutBuilder(builder: (context, box) {
      const h = 72.0;
      const thumb = 60.0;
      final travel = box.maxWidth - thumb - 12;
      return GestureDetector(
        onHorizontalDragStart: !widget.enabled || widget.busy
            ? null
            : (d) {
                _dragStart = _pos.value;
                _armed = false;
                _pos.stop();
              },
        onHorizontalDragUpdate: _dragStart == null
            ? null
            : (d) {
                final dx = (rtl ? -d.delta.dx : d.delta.dx) / travel;
                _pos.value = (_pos.value + dx).clamp(-0.05, 1.05);
                final progress = widget.locked ? _pos.value : 1 - _pos.value;
                if (progress > 0.82 && !_armed) {
                  _armed = true;
                  HapticFeedback.mediumImpact();
                } else if (progress < 0.78 && _armed) {
                  _armed = false;
                  HapticFeedback.selectionClick();
                }
              },
        onHorizontalDragEnd: _dragStart == null
            ? null
            : (d) {
                _dragStart = null;
                if (_armed) {
                  HapticFeedback.heavyImpact();
                  _springTo(widget.locked ? 1 : 0);
                  widget.onCommit();
                } else {
                  _springTo(widget.locked ? 0 : 1);
                }
              },
        child: AnimatedBuilder(
          animation: Listenable.merge([_pos, _flow]),
          builder: (context, _) {
            final p = _pos.value.clamp(0.0, 1.0);
            final live = 1 - p < 0.5 ? (p - 0.5) * 2 : 0.0;
            final x = 6 + travel * p;
            return SizedBox(
              height: h,
              child: Stack(children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _TrackPainter(p: p, flow: _flow.value, pal: pal, rtl: rtl, live: !widget.locked),
                  ),
                ),
                Positioned.fill(
                  child: Center(
                    child: Opacity(
                      opacity: (widget.locked ? 1 - p * 1.8 : (p - 0.45) * 1.8).clamp(0.0, 1.0),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 72),
                        child: Text(
                          widget.locked ? widget.lockedLabel : widget.unlockedLabel,
                          style: T.heading(widget.locked ? pal.textDim : pal.onVolt, size: 15),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ),
                PositionedDirectional(
                  start: x,
                  top: (h - thumb) / 2,
                  child: Transform.rotate(
                    angle: p * math.pi / 3 * (rtl ? -1 : 1),
                    child: SizedBox.square(
                      dimension: thumb,
                      child: DecoratedBox(
                        decoration: ShapeDecoration(
                          color: Color.lerp(pal.surface, pal.bg, live)!,
                          shadows: [
                            BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4)),
                          ],
                          shape: HexBorder(corner: 10, pointy: false, side: BorderSide(color: Color.lerp(pal.line, pal.volt, p)!, width: 1.6)),
                        ),
                        child: Transform.rotate(
                          angle: -p * math.pi / 3 * (rtl ? -1 : 1),
                          child: widget.busy
                              ? Padding(
                                  padding: const EdgeInsets.all(18),
                                  child: CircularProgressIndicator(strokeWidth: 2, color: pal.voltInk))
                              : Icon(p > 0.5 ? Icons.lock_open_rounded : Icons.lock_rounded,
                                  color: p > 0.5 ? pal.volt : pal.text, size: 24),
                        ),
                      ),
                    ),
                  ),
                ),
              ]),
            );
          },
        ),
      );
    });
  }
}

class _TrackPainter extends CustomPainter {
  _TrackPainter({required this.p, required this.flow, required this.pal, required this.rtl, required this.live});
  final double p;
  final double flow;
  final Palette pal;
  final bool rtl;
  final bool live;

  @override
  void paint(Canvas canvas, Size size) {
    final rr = RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(26));
    canvas.drawRRect(rr, Paint()..color = pal.surface);
    // charge fill grows behind the thumb
    final fillW = 36 + (size.width - 36) * p;
    final fill = rtl
        ? Rect.fromLTWH(size.width - fillW, 0, fillW, size.height)
        : Rect.fromLTWH(0, 0, fillW, size.height);
    canvas.save();
    canvas.clipRRect(rr);
    canvas.drawRect(fill, Paint()..color = pal.volt.withValues(alpha: 0.15 + 0.85 * p));
    canvas.restore();
    canvas.drawRRect(rr, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = pal.line);

    // the copper trace with a jog in the middle
    final y = size.height / 2;
    final trace = Path()
      ..moveTo(40, y)
      ..lineTo(size.width * 0.42, y)
      ..lineTo(size.width * 0.47, y - 10)
      ..lineTo(size.width * 0.53, y - 10)
      ..lineTo(size.width * 0.58, y)
      ..lineTo(size.width - 40, y);
    canvas.drawPath(trace, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = (p > 0.5 ? pal.onVolt : pal.copper).withValues(alpha: 0.35));
    if (live && p > 0.9) {
      final m = trace.computeMetrics().first;
      for (var k = 0; k < 4; k++) {
        final t = (flow + k / 4) % 1;
        final pos = m.getTangentForOffset(m.length * (rtl ? 1 - t : t))!.position;
        canvas.drawCircle(pos, 2.4, Paint()..color = pal.onVolt.withValues(alpha: 0.75));
      }
    }
  }

  @override
  bool shouldRepaint(_TrackPainter old) => true;
}
