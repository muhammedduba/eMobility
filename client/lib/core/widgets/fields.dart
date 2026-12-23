import 'package:material_ui/material_ui.dart';

import '../design/palette.dart';
import '../design/type.dart';

/// A text field whose border charges up (volt glow) when focused.
class ChargeField extends StatefulWidget {
  const ChargeField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    this.obscure = false,
    this.validator,
    this.keyboardType,
    this.textInputAction,
    this.onSubmitted,
    this.autofillHints,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool obscure;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final Iterable<String>? autofillHints;

  @override
  State<ChargeField> createState() => _ChargeFieldState();
}

class _ChargeFieldState extends State<ChargeField> {
  final _focus = FocusNode();
  bool _hide = true;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pal = context.pal;
    final on = _focus.hasFocus;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          if (on) BoxShadow(color: pal.volt.withValues(alpha: 0.22), blurRadius: 20, spreadRadius: -4),
        ],
      ),
      child: TextFormField(
        controller: widget.controller,
        focusNode: _focus,
        obscureText: widget.obscure && _hide,
        validator: widget.validator,
        keyboardType: widget.keyboardType,
        textInputAction: widget.textInputAction,
        onFieldSubmitted: widget.onSubmitted,
        autofillHints: widget.autofillHints,
        style: T.body(pal.text, size: 16, w: FontWeight.w500),
        decoration: InputDecoration(
          labelText: widget.label,
          labelStyle: T.body(pal.textDim),
          floatingLabelStyle: T.label(pal.voltInk, size: 13),
          filled: true,
          fillColor: pal.surface.withValues(alpha: 0.9),
          prefixIcon: Icon(widget.icon, color: on ? pal.voltInk : pal.textDim, size: 20),
          suffixIcon: widget.obscure
              ? IconButton(
                  onPressed: () => setState(() => _hide = !_hide),
                  icon: Icon(_hide ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      color: pal.textDim, size: 20),
                )
              : null,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: pal.line)),
          enabledBorder:
              OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: pal.line)),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: pal.voltInk, width: 1.4)),
          errorBorder:
              OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: pal.coral)),
          focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(18), borderSide: BorderSide(color: pal.coral, width: 1.4)),
          errorStyle: T.label(pal.coral),
        ),
      ),
    );
  }
}
