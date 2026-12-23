
import 'package:flutter/material.dart';

double getRowHeight(
    {required int numberOfTextField,
    required int numberOfDropDown,
    required double height}) {
  int temHeight = 45 + (60 * numberOfDropDown) + (95 * numberOfTextField) + 50;
  if (temHeight < height) {
    return temHeight / 1;
  } else {
    return height * 0.9;
  }
}

void setMessage(BuildContext context,{String message="message",bool isError=false })
{
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar( SnackBar(
      behavior: SnackBarBehavior.floating,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(5))),
      duration: const Duration(milliseconds: 2000),
      content: Text(message,style:isError?const TextStyle(color: Colors.redAccent,fontWeight: FontWeight.bold):null ,),
    ));
}
