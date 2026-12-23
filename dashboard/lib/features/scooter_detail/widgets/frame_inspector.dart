import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:emob_core/emob_core.dart' show FrameCodec;
import 'package:material_ui/material_ui.dart';

import '../../../core/design/palette.dart';
import '../../../core/design/type.dart';
import '../../../core/widgets/kit.dart';

/// The raw 220-byte frame as the scooter sends it over BLE: one row per
/// 20-byte notification packet. Tag bytes are tinted, bytes that changed
/// since the last frame flash, and hovering a byte names its field.
class FrameInspector extends StatefulWidget {
  const FrameInspector({super.key, required this.hex, required this.frame});
  final String? hex;
  final Map<String, dynamic>? frame;

  @override
  State<FrameInspector> createState() => _FrameInspectorState();
}

class _FrameInspectorState extends State<FrameInspector> {
  List<int> _prev = const [];
  List<int> _cur = const [];
  final Map<int, DateTime> _changed = {};
  int? _hover;
  bool _paused = false;

  static final List<int> _fieldOf = () {
    final out = List<int>.filled(FrameCodec.frameLength, -1);
    for (var k = 0; k < FrameCodec.tagOffsets.length; k++) {
      final o = FrameCodec.tagOffsets[k];
      for (var b = o; b <= o + FrameCodec.fieldSizes[k] && b < out.length; b++) {
        out[b] = k;
      }
    }
    return out;
  }();

  static final Set<int> _tags = FrameCodec.tagOffsets.toSet();

  @override
  void initState() {
    super.initState();
    _ingest(widget.hex);
  }

  @override
  void didUpdateWidget(FrameInspector old) {
    super.didUpdateWidget(old);
    if (_paused || widget.hex == old.hex) return;
    _ingest(widget.hex);
  }

  void _ingest(String? h) {
    if (h == null) return;
    final bytes = h.split(' ').where((e) => e.isNotEmpty).map((e) => int.parse(e, radix: 16)).toList();
    _prev = _cur;
    _cur = bytes;
    final now = DateTime.now();
    for (var i = 0; i < bytes.length && i < _prev.length; i++) {
      if (bytes[i] != _prev[i]) _changed[i] = now;
    }
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final field = _hover == null ? -1 : _fieldOf[_hover!];
    final name = field < 0 ? null : FrameCodec.fieldNames[field];
    Object? value;
    if (name != null) {
      if (name.startsWith('cell')) {
        final cells = widget.frame?['cellVolts'] as List?;
        final i = int.parse(name.substring(4)) - 1;
        value = cells != null && i < cells.length ? cells[i] : null;
      } else {
        value = widget.frame?[name];
      }
    }
    return Panel(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SectionLabel(
          'frame_inspector'.tr(),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            Text('frame_size'.tr(), style: T.number(pal.textFaint, size: 11)),
            const SizedBox(width: 8),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: _paused ? 'resume'.tr() : 'pause'.tr(),
              onPressed: () => setState(() => _paused = !_paused),
              icon: Icon(_paused ? Icons.play_arrow_rounded : Icons.pause_rounded, size: 18, color: pal.textDim),
            ),
          ]),
        ),
        if (_cur.isEmpty)
          Padding(padding: const EdgeInsets.all(20), child: Text('waiting_frame'.tr(), style: T.body(pal.textFaint, size: 13)))
        else
          Directionality(
            textDirection: TextDirection.ltr,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (var row = 0; row * 20 < _cur.length; row++)
                  Row(children: [
                    SizedBox(
                      width: 40,
                      child: Text('#${row.toString().padLeft(2, '0')}', style: T.number(pal.textFaint, size: 10.5)),
                    ),
                    for (var i = row * 20; i < row * 20 + 20 && i < _cur.length; i++) _Byte(
                      value: _cur[i],
                      tag: _tags.contains(i),
                      pad: _fieldOf[i] < 0,
                      sameField: field >= 0 && _fieldOf[i] == field,
                      changedAt: _changed[i],
                      onHover: (h) => setState(() => _hover = h ? i : null),
                    ),
                  ]),
              ]),
            ),
          ),
        const SizedBox(height: 10),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 160),
          child: Row(key: ValueKey(_hover), children: [
            if (_hover == null)
              Text('frame_hint'.tr(), style: T.label(pal.textFaint))
            else ...[
              Text('0x${_hover!.toRadixString(16).padLeft(2, '0').toUpperCase()}', style: T.number(pal.textDim, size: 12)),
              const SizedBox(width: 10),
              Text(name ?? 'padding'.tr(), style: T.number(pal.voltInk, size: 12, w: FontWeight.w700)),
              if (field >= 0) ...[
                const SizedBox(width: 10),
                Text('tag ${_cur[FrameCodec.tagOffsets[field]]} · ${FrameCodec.fieldSizes[field]} B', style: T.number(pal.textFaint, size: 11.5)),
                const SizedBox(width: 10),
                if (value != null) Text('= ${value is double ? value.toStringAsFixed(3) : value}', style: T.number(pal.text, size: 12)),
              ],
            ],
          ]),
        ),
      ]),
    );
  }
}

class _Byte extends StatelessWidget {
  const _Byte({required this.value, required this.tag, required this.pad, required this.sameField, required this.changedAt, required this.onHover});
  final int value;
  final bool tag;
  final bool pad;
  final bool sameField;
  final DateTime? changedAt;
  final ValueChanged<bool> onHover;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final fresh = changedAt != null && DateTime.now().difference(changedAt!).inMilliseconds < 900;
    final bg = sameField
        ? pal.volt.withValues(alpha: pal.isDark ? 0.28 : 0.45)
        : tag
            ? pal.ion.withValues(alpha: 0.16)
            : Colors.transparent;
    return MouseRegion(
      onEnter: (_) => onHover(true),
      onExit: (_) => onHover(false),
      child: TweenAnimationBuilder<double>(
        key: ValueKey(changedAt),
        tween: Tween(begin: fresh ? 1 : 0, end: 0),
        duration: const Duration(milliseconds: 900),
        builder: (_, f, _) => Container(
          width: 25,
          height: 22,
          margin: const EdgeInsets.all(1),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Color.lerp(bg, pal.copper.withValues(alpha: 0.5), f),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            value.toRadixString(16).padLeft(2, '0').toUpperCase(),
            style: T.number(pad ? pal.textFaint.withValues(alpha: 0.5) : (tag ? pal.ion : pal.text), size: 11),
          ),
        ),
      ),
    );
  }
}
