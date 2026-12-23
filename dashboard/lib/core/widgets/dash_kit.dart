import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../design/palette.dart';
import '../design/type.dart';
import '../motion/press.dart';
import '../motion/rise_in.dart';
import '../motion/rolling_number.dart';
import '../motion/springs.dart';
import 'hex.dart';
import 'kit.dart';

/// A page inside the dashboard shell: title row, actions, scrolling body.
class DashPage extends StatelessWidget {
  const DashPage({
    super.key,
    required this.title,
    this.subtitle,
    this.actions = const [],
    required this.children,
    this.back = false,
    this.padding = const EdgeInsets.fromLTRB(28, 22, 28, 40),
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final List<Widget> children;
  final bool back;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final narrow = MediaQuery.sizeOf(context).width < 700;
    return ListView(
      padding: narrow ? const EdgeInsets.fromLTRB(16, 16, 16, 40) : padding,
      children: [
        RiseIn(
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.spaceBetween,
            children: [
              Row(mainAxisSize: MainAxisSize.min, children: [
                if (back) ...[
                  HexIconButton(
                    icon: Directionality.of(context) == ui.TextDirection.rtl
                        ? Icons.arrow_forward_rounded
                        : Icons.arrow_back_rounded,
                    onTap: () => Navigator.of(context).maybePop(),
                  ),
                  const SizedBox(width: 14),
                ],
                ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: narrow ? 300 : 640),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: T.title(pal.text, size: narrow ? 24 : 30)),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(subtitle!, style: T.body(pal.textDim, size: 14)),
                    ],
                  ]),
                ),
              ]),
              if (actions.isNotEmpty) Wrap(spacing: 10, runSpacing: 10, children: actions),
            ],
          ),
        ),
        const SizedBox(height: 20),
        for (var i = 0; i < children.length; i++) RiseIn(index: i + 1, child: children[i]),
      ],
    );
  }
}

/// A panel that lifts and glows a little under the mouse.
class HoverPanel extends StatefulWidget {
  const HoverPanel({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.all(18), this.glow, this.radius = 22});
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color? glow;
  final double radius;

  @override
  State<HoverPanel> createState() => _HoverPanelState();
}

class _HoverPanelState extends State<HoverPanel> {
  bool _hover = false;
  Offset _at = Offset.zero;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final glow = widget.glow ?? pal.volt;
    return MouseRegion(
      cursor: widget.onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      onHover: (e) => setState(() => _at = e.localPosition),
      child: Pressable(
        onTap: widget.onTap,
        scale: 0.985,
        haptic: false,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _hover ? -2 : 0, 0),
          decoration: BoxDecoration(
            color: pal.surface.withValues(alpha: pal.isDark ? 0.88 : 0.95),
            borderRadius: BorderRadius.circular(widget.radius),
            border: Border.all(color: _hover ? glow.withValues(alpha: 0.5) : pal.line.withValues(alpha: 0.8)),
            boxShadow: [
              if (_hover) BoxShadow(color: glow.withValues(alpha: 0.16), blurRadius: 30, spreadRadius: -8, offset: const Offset(0, 10)),
              if (!pal.isDark) BoxShadow(color: Colors.black.withValues(alpha: 0.04), blurRadius: 14, offset: const Offset(0, 5)),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(widget.radius),
            child: Stack(children: [
              // spotlight that follows the cursor
              if (_hover)
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(painter: _Spot(_at, glow.withValues(alpha: pal.isDark ? 0.08 : 0.12))),
                  ),
                ),
              Padding(padding: widget.padding, child: widget.child),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Spot extends CustomPainter {
  _Spot(this.at, this.color);
  final Offset at;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawCircle(at, 160, Paint()..shader = ui.Gradient.radial(at, 160, [color, color.withValues(alpha: 0)]));
  }

  @override
  bool shouldRepaint(_Spot old) => old.at != at;
}

class KpiTile extends StatelessWidget {
  const KpiTile({super.key, required this.label, required this.value, this.unit = '', required this.icon, this.color, this.hint, this.onTap});
  final String label;
  final String value;
  final String unit;
  final IconData icon;
  final Color? color;
  final String? hint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final c = color ?? pal.voltInk;
    return HoverPanel(
      onTap: onTap,
      glow: c,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          HexBadge(icon: icon, color: c, size: 34),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: T.label(pal.textDim, size: 12.5), maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]),
        const SizedBox(height: 14),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: RollingText(value, style: T.number(pal.text, size: 30, w: FontWeight.w700)),
            ),
          ),
          if (unit.isNotEmpty) ...[
            const SizedBox(width: 5),
            Padding(padding: const EdgeInsets.only(bottom: 4), child: Text(unit, style: T.label(pal.textDim))),
          ],
        ]),
        if (hint != null) ...[
          const SizedBox(height: 6),
          Text(hint!, style: T.label(pal.textFaint, size: 11.5), maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ]),
    );
  }
}

/// Lays out children in as many columns as fit [minWidth].
class AutoGrid extends StatelessWidget {
  const AutoGrid({super.key, required this.children, this.minWidth = 220, this.spacing = 14});
  final List<Widget> children;
  final double minWidth;
  final double spacing;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final cols = (box.maxWidth / minWidth).floor().clamp(1, 8);
      final w = (box.maxWidth - spacing * (cols - 1)) / cols;
      return Wrap(spacing: spacing, runSpacing: spacing, children: [
        for (final c in children) SizedBox(width: w, child: c),
      ]);
    });
  }
}

class FilterChipBar extends StatelessWidget {
  const FilterChipBar({super.key, required this.options, required this.value, required this.onChanged});
  final List<(String, String)> options; // value, label
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Wrap(spacing: 8, runSpacing: 8, children: [
      for (final o in options)
        Pressable(
          onTap: () => onChanged(o.$1),
          haptic: false,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: value == o.$1 ? pal.volt : pal.surface,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: value == o.$1 ? pal.volt : pal.line),
            ),
            child: Text(o.$2, style: T.label(value == o.$1 ? pal.onVolt : pal.textDim, size: 12.5)),
          ),
        ),
    ]);
  }
}

class SearchBox extends StatelessWidget {
  const SearchBox({super.key, required this.onChanged, this.hint});
  final ValueChanged<String> onChanged;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return SizedBox(
      width: 260,
      height: 44,
      child: TextField(
        onChanged: onChanged,
        style: T.body(pal.text, size: 14),
        decoration: InputDecoration(
          hintText: hint ?? 'search'.tr(),
          hintStyle: T.body(pal.textFaint, size: 14),
          prefixIcon: Icon(Icons.search_rounded, color: pal.textDim, size: 20),
          filled: true,
          fillColor: pal.surface,
          contentPadding: EdgeInsets.zero,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: pal.line)),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: pal.line)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: pal.voltInk)),
        ),
      ),
    );
  }
}

/// A table made of rows that light up under the mouse.
class LiteTable extends StatelessWidget {
  const LiteTable({super.key, required this.columns, required this.rows, this.flex, this.onTap, this.empty});
  final List<String> columns;
  final List<List<Widget>> rows;
  final List<int>? flex;
  final void Function(int index)? onTap;
  final String? empty;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final f = flex ?? List.filled(columns.length, 1);
    return Panel(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          child: Row(children: [
            for (var i = 0; i < columns.length; i++)
              Expanded(flex: f[i], child: Text(columns[i].toUpperCase(), style: T.tag(pal.textFaint, size: 10))),
          ]),
        ),
        Divider(height: 1, color: pal.line),
        if (rows.isEmpty)
          Padding(padding: const EdgeInsets.all(28), child: Text(empty ?? 'nothing_here'.tr(), style: T.body(pal.textDim))),
        for (var r = 0; r < rows.length; r++) _HoverRow(cells: rows[r], flex: f, onTap: onTap == null ? null : () => onTap!(r), last: r == rows.length - 1),
      ]),
    );
  }
}

class _HoverRow extends StatefulWidget {
  const _HoverRow({required this.cells, required this.flex, this.onTap, required this.last});
  final List<Widget> cells;
  final List<int> flex;
  final VoidCallback? onTap;
  final bool last;

  @override
  State<_HoverRow> createState() => _HoverRowState();
}

class _HoverRowState extends State<_HoverRow> {
  bool _h = false;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return MouseRegion(
      cursor: widget.onTap != null ? SystemMouseCursors.click : MouseCursor.defer,
      onEnter: (_) => setState(() => _h = true),
      onExit: (_) => setState(() => _h = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          decoration: BoxDecoration(
            color: _h ? pal.volt.withValues(alpha: pal.isDark ? 0.06 : 0.12) : Colors.transparent,
            border: widget.last ? null : Border(bottom: BorderSide(color: pal.line.withValues(alpha: 0.6))),
          ),
          child: Row(children: [
            for (var i = 0; i < widget.cells.length; i++)
              Expanded(flex: widget.flex[i], child: Align(alignment: AlignmentDirectional.centerStart, child: widget.cells[i])),
          ]),
        ),
      ),
    );
  }
}

/// Small coloured capsule with text.
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, required this.color, this.icon});
  final String text;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icon != null) ...[Icon(icon, size: 12, color: color), const SizedBox(width: 4)],
        Text(text, style: T.label(pal.text, size: 11.5)),
      ]),
    );
  }
}

/// A thin battery bar.
class BatteryBar extends StatelessWidget {
  const BatteryBar({super.key, required this.pct, this.width = 70});
  final int pct;
  final double width;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      SizedBox(
        width: width,
        height: 6,
        child: SpringValue(
          value: pct / 100,
          builder: (_, v, _) => ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: v.clamp(0, 1), backgroundColor: pal.line, color: pal.battery(pct)),
          ),
        ),
      ),
      const SizedBox(width: 8),
      Text('$pct%', style: T.number(pal.text, size: 12)),
    ]);
  }
}

Future<R?> showDashDialog<R>(BuildContext context, {required String title, required Widget Function(BuildContext) body, double width = 460}) {
  return showGeneralDialog<R>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'close',
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration: const Duration(milliseconds: 380),
    transitionBuilder: (ctx, a, _, child) {
      final t = EmoSprings.outSoft.transform(a.value);
      return BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 8 * t, sigmaY: 8 * t),
        child: Opacity(opacity: a.value, child: Transform.scale(scale: 0.94 + 0.06 * t, child: child)),
      );
    },
    pageBuilder: (ctx, _, _) {
      final pal = ctx.pal;
      return Center(
        child: Material(
          color: Colors.transparent,
          child: Container(
            width: width,
            constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.86, maxWidth: MediaQuery.sizeOf(ctx).width - 32),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: pal.surface,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: pal.line),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 40, offset: const Offset(0, 20))],
            ),
            child: SingleChildScrollView(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
                Text(title, style: T.title(pal.text, size: 22)),
                const SizedBox(height: 18),
                body(ctx),
              ]),
            ),
          ),
        ),
      );
    },
  );
}

Future<bool> confirmDialog(BuildContext context, {required String title, required String body, required String confirm, Color? color}) async {
  final r = await showDashDialog<bool>(context, title: title, body: (ctx) {
    final pal = ctx.pal;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(body, style: T.body(pal.textDim)),
      const SizedBox(height: 22),
      Row(children: [
        Expanded(child: GhostButton(label: 'cancel'.tr(), onTap: () => Navigator.pop(ctx, false))),
        const SizedBox(width: 10),
        Expanded(child: VoltButton(label: confirm, color: color ?? pal.coral, textColor: Colors.white, onTap: () => Navigator.pop(ctx, true))),
      ]),
    ]);
  });
  return r ?? false;
}

/// A dropdown styled like the fields.
class PickField<V> extends StatelessWidget {
  const PickField({super.key, required this.label, required this.value, required this.items, required this.onChanged});
  final String label;
  final V value;
  final List<(V, String)> items;
  final ValueChanged<V> onChanged;

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    return DropdownButtonFormField<V>(
      initialValue: value,
      items: [for (final i in items) DropdownMenuItem(value: i.$1, child: Text(i.$2, style: T.body(pal.text)))],
      onChanged: (v) => v == null ? null : onChanged(v),
      dropdownColor: pal.surface,
      borderRadius: BorderRadius.circular(16),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: T.body(pal.textDim),
        filled: true,
        fillColor: pal.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: pal.line)),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: pal.line)),
      ),
    );
  }
}
