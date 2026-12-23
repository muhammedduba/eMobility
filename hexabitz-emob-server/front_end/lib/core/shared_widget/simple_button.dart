import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class SimpleButton extends StatefulWidget {
  final Color? backgroundColor;
  final VoidCallback? onPressed;
  final String title;
  final bool? isRounded;
  final Color? textColor;
  final Color? borderColor;
  final Widget? child;
  final bool justBorder;
  final bool noButton;
  final double? height;

  const SimpleButton(
      {Key? key,
      this.backgroundColor,
      this.noButton = false,
      this.textColor,
      this.height,
      this.justBorder = false,
      this.borderColor,
      this.child,
      this.isRounded = false,
      required this.onPressed,
      required this.title})
      : super(key: key);

  @override
  State<SimpleButton> createState() => _SimpleButtonState();
}

class _SimpleButtonState extends State<SimpleButton> {
  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
          border: Border.all(
              color: widget.justBorder
                  ? widget.borderColor ?? AppColors.mediumGrey
                  : widget.backgroundColor ?? AppColors.greyBlueBackground,
              width: 2),
          borderRadius: BorderRadius.circular(widget.isRounded! ? 16 : 6)),
      height: widget.height,
      child: Padding(
        padding: EdgeInsets.zero,
        child: TextButton(
          style: TextButton.styleFrom(
            backgroundColor: widget.backgroundColor ?? AppColors.blackRalColor,
            disabledBackgroundColor: widget.noButton
                ? widget.backgroundColor ?? Theme.of(context).primaryColor
                : AppColors.darkGrey.withOpacity(0.65),
            shape: RoundedRectangleBorder(
                side: BorderSide(
                    color: widget.borderColor ?? AppColors.mediumGrey,
                    width: widget.justBorder ? 0 : 4),
                borderRadius:
                    BorderRadius.circular(widget.isRounded! ? 16 : 5)),
          ),
          onPressed: widget.onPressed,
          child: Container(
            child: widget.child ??
                Text(
                  widget.title,
                  style: Theme.of(context)
                      .textTheme
                      .button!
                      .apply(color: widget.textColor),
                ),
          ),
        ),
      ),
      //  FlatButton(
      //   onPressed: widget.onPressed,
      //   color: widget.backgroundColor ?? Theme.of(context).primaryColor,
      //   disabledColor: widget.noButton
      //       ? widget.backgroundColor ?? Theme.of(context).primaryColor
      //       : AppColors.darkGrey.withOpacity(0.65),
      //   shape: RoundedRectangleBorder(
      //       side: BorderSide(
      //           color: widget.borderColor ?? AppColors.mediumGrey,
      //           width: widget.justBorder ? 0 : 4),
      //       borderRadius: BorderRadius.circular(widget.isRounded! ? 16 : 5)),
      //   padding: EdgeInsets.zero,
      //   child: Container(
      //     child: widget.child ??
      //         Text(
      //           widget.title,
      //           style: Theme.of(context)
      //               .textTheme
      //               .button!
      //               .apply(color: widget.textColor),
      //         ),
      //   ),
      // ),
    );
  }
}
