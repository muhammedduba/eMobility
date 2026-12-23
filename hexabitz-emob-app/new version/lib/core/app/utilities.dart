import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:scooter_app/features/resources/strings_manager.dart';

import '../../features/resources/color_manager.dart';

void showMessage(BuildContext context,
    {String message = "message", bool isError = false}) {
  if (context.mounted) {
    ScaffoldMessenger.of(context).removeCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(5))),
      duration: const Duration(milliseconds: 2000),
      backgroundColor: isError ? ColorManager.error : ColorManager.lightPrimary,
      content: Center(
        child: Text(
          message,
          style: isError
              ? TextStyle(
                  color: ColorManager.white, fontWeight: FontWeight.bold)
              : TextStyle(
                  color: ColorManager.white, fontWeight: FontWeight.bold),
        ),
      ),
    ));
  }
}

void showWarningDialog(
    {required BuildContext context, String title = '', required String body,required Function onAccept}) {
  showGeneralDialog(
    barrierLabel: "Label",
    barrierDismissible: true,
    barrierColor: Colors.black.withOpacity(0.5),
    transitionDuration: const Duration(milliseconds: 400),
    context: context,
    pageBuilder: (context, anim1, anim2) {
      return Align(
        alignment: Alignment.center,
        child: Container(
            //  height: 300,
            width: 500,
            margin: const EdgeInsets.only(bottom: 50, left: 12, right: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
            ),
            // padding: const EdgeInsets.all(30),
            child: Material(
              borderRadius: BorderRadius.circular(20),
              child: Padding(
                padding: const EdgeInsets.all(10.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        const Spacer(
                          flex: 1,
                        ),
                        Text(
                          title,
                          style: const TextStyle(fontSize: 22),
                        ),
                        Expanded(
                          flex: 1,
                          child: Align(
                            alignment: Alignment.topRight,
                            child: IconButton(
                              icon: const Icon(Icons.cancel_outlined,
                                  color: Colors.redAccent, size: 25),
                              style: ButtonStyle(
                                backgroundColor: MaterialStateProperty.all(
                                    ColorManager.primary),
                              ),
                              onPressed: () {
                                Navigator.pop(context);
                              },
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(thickness: 1.5),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0,horizontal: 10),
                      child: Text(body, style: const TextStyle(fontSize: 18),),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        ElevatedButton(
                          style: ButtonStyle(
                              backgroundColor: MaterialStateProperty.all(
                                  ColorManager.primary)),
                          child: Text(AppStrings.cancel.tr()),
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                        ),
                        ElevatedButton(
                          style: ButtonStyle(
                              backgroundColor: MaterialStateProperty.all(
                                  ColorManager.primary)),
                          child: Text(AppStrings.ok.tr()),
                          onPressed: () {
                            onAccept();
                            Navigator.of(context).pop();
                          },
                        ),

                      ],
                    )
                  ],
                ),
              ),
            )),
      );
    },
    transitionBuilder: (context, anim1, anim2, child) {
      return SlideTransition(
        position: Tween(begin: const Offset(0, -1), end: const Offset(0, 0))
            .animate(anim1),
        child: child,
      );
    },
  );
}

enum RegisterType { owner, hajjan, foundation, madmar }
