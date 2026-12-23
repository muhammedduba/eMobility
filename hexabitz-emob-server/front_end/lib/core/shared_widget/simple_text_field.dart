import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

class SimpleTextField extends StatefulWidget {
  final TextEditingController? textEditingController;
  final String? textLabel;
  final String? hint;
  final bool isPasswordField;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;
  final Function(String) onChanged;
  final Widget? icon;
  final bool enabled;
  final TextInputType? textInputType;
  final TextInputAction? textInputAction;
  final Function(String)? onFieldSubmitted;
  final Color color;
  final InputDecoration? decoration;
  final TextAlign textAlign;
  final EdgeInsetsGeometry padding;

  const SimpleTextField({
    Key? key,
    this.textEditingController,
    this.textLabel,
    this.hint,
    required this.isPasswordField,
    this.inputFormatters,
    this.validator,
    required this.onChanged,
    this.icon,
    this.textInputType,
    this.textInputAction,
    this.onFieldSubmitted,
    this.enabled = true,
    this.color = Colors.white, this.decoration,  this.textAlign=TextAlign.start,  this.padding= const EdgeInsets.symmetric(vertical: 6),
  }) : super(key: key);

  @override
  SimpleTextFieldState createState() => SimpleTextFieldState();
}

class SimpleTextFieldState extends State<SimpleTextField> {
  late Color focusedColor;

/*  String errorText;
  bool autoValidation;*/
  bool showErrorText = false;

  @override
  Widget build(BuildContext context) {
    focusedColor = AppColors.lightGreen;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          padding:widget.padding,
          child: TextFormField(
            onFieldSubmitted: widget.onFieldSubmitted,
            controller: widget.textEditingController,
            inputFormatters: widget.inputFormatters,
            textInputAction: widget.textInputAction,
            onChanged: widget.onChanged,
            keyboardType: widget.textInputType,
            validator: widget.validator,
            cursorColor: widget.color,
            textAlign: widget.textAlign,
            decoration:widget.decoration ?? InputDecoration(
                contentPadding: const EdgeInsets.only(bottom: 0),
                focusedBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: widget.color)),
                enabled: widget.enabled,
                disabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(color: widget.color)),
                hintText: widget.hint,
                icon: widget.icon,
                errorStyle: const TextStyle(fontSize: 18),
                labelText: widget.textLabel,
                labelStyle: TextStyle(fontSize: 18, color: widget.color)),
            obscureText: widget.isPasswordField,
            style: TextStyle(fontSize: 18, color: widget.color),
          ),
        ),
      ],
    );
  }
}
