
import 'package:emob_front/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

import '../ui_helpers/responsive.dart';

class TableButton extends StatelessWidget {
  final Function onPressedFunction;
  final String label;
  final Widget child;
  final Color? color;
  //final  child;
  const TableButton(
      {Key? key,
      required this.onPressedFunction,
      required this.child,
      this.label = '',
      this.color})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: Responsive.isMobile(context) ? 30 : 40,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(
            Radius.circular(5),
          ),
          border: Border.all(color: AppColors.whiteRalColor),
        ),
        child: MaterialButton(
          color: color,
          minWidth: 10,
          onPressed: () {
            onPressedFunction();
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              child,
              if (label.isNotEmpty)
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: 100,
                  ),
                  child: Text(
                    label,
                    style:  TextStyle(fontWeight: FontWeight.normal,color: AppColors.whiteRalColor),
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
