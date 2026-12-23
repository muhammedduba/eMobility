
import 'package:emob_front/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class RowTextField extends StatefulWidget {
  const RowTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.parentContext,
    required this.validator,
    this.hint,
    this.inputFormatters,
    this.isEnabled = true,
  });
  final TextEditingController controller;
  final String label;
  final BuildContext parentContext;
  final String? Function(String?)? validator;
  final String? hint;
  final List<TextInputFormatter>? inputFormatters;
  final bool isEnabled;
  @override
  State<RowTextField> createState() => _RowTextFieldState();
}

class _RowTextFieldState extends State<RowTextField> {
  String _textFieldText = "";

  void setMeterData() {}

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(() {
      setState(() {
        _textFieldText = widget.controller.text;
      });
    });
  }

  @override
  void dispose() {
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      textColor: AppColors.whiteRalColor,
      tileColor:AppColors.blackRalColor ,
      leading: SizedBox(
        width: 180,
        child: Text(
          widget.label,
          style: const TextStyle(fontSize: 18.0, fontWeight: FontWeight.w600),
        ),
      ),
      title: SizedBox(
        width: 250,
        child: TextFormField(
          enabled: widget.isEnabled,
          validator: widget.isEnabled ? widget.validator : null,
          inputFormatters: widget.inputFormatters,
          textAlignVertical: TextAlignVertical.center,
          maxLines: 1,
          controller: widget.controller,
          textAlign: TextAlign.center,

          decoration: InputDecoration(
            errorStyle: const TextStyle(fontWeight: FontWeight.bold,fontSize: 12),
            fillColor: widget.isEnabled ? Colors.white : Colors.grey[300],
           filled: true,
            contentPadding: const EdgeInsets.fromLTRB(5.0, 0, 5.0, 0),
            isDense: false,
            border: const OutlineInputBorder(
              borderRadius: BorderRadius.all(
                Radius.circular(2.0),
              ),
            ),
            hintText: widget.hint,
            suffixIcon: _textFieldText.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    splashRadius: 25,
                    onPressed: () {
                      setState(() {
                        widget.controller.clear();
                      });
                    },
                  )
                : null,
          ),
        ),
      ),
    );
  }
}
