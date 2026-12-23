import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:scooter_app/features/resources/color_manager.dart';
import 'package:scooter_app/features/resources/strings_manager.dart';
import '../../../features/resources/routes_manager.dart';
import '../../data/network/services/api/error_types.dart';
import '../app_perfrences/storage_service.dart';
import 'link_button.dart';

// ignore: must_be_immutable
class SimpleErrorWidget extends StatefulWidget {
  final ErrorType type;

  final Function? tryAgainFunction;
  final bool canClose;
  final Color? backgroundColor;
  final Color? textColor;
  final bool withBorder;
  final bool isForLogin;
  String? header;

  String? body;

  SimpleErrorWidget(
      {Key? key,
      required this.type,
      this.tryAgainFunction,
      this.header,
      this.body,
      this.canClose = true,
      this.backgroundColor,
      this.textColor,
      this.withBorder=true,
        this.isForLogin=false})
      : super(key: key);

  @override
  State<SimpleErrorWidget> createState() => _SimpleErrorWidgetState();
}

class _SimpleErrorWidgetState extends State<SimpleErrorWidget> {
  @override
  Widget build(BuildContext context) {
   // widget.header ??= errorTypeHeader[widget.type];
    widget.body ??= errorTypeMsg[widget.type];
    if(!widget.isForLogin) {
      if (widget.type == ErrorType.unauthorizedError) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          StorageService().remove("token");
          //StorageService().clear();
          Navigator.of(context).pushNamedAndRemoveUntil(
              Routes.splashRout, (Route<dynamic> route) => false);
        });
      }
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Material(
          color: widget.backgroundColor ?? ColorManager.white,
          elevation: (widget.backgroundColor != null)
              ? (widget.backgroundColor == Colors.transparent)
                  ? 0
                  : 5
              : 5,
          child: Container(
            decoration:  BoxDecoration(
              border: widget.withBorder? Border.all(
                color: ColorManager.lightPrimary
              ):null
            ),
            child: ListView(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              children: <Widget>[
                if (widget.canClose)
                  Padding(
                    padding: const EdgeInsets.all(8.0),
                    child: Row(
                      children: [
                        GestureDetector(
                            onTap: () {
                              if (widget.canClose) Navigator.of(context).pop();
                            },
                            child: Icon(
                              Icons.close,
                              color: ColorManager.darkGrey.withOpacity(0.5),
                            )),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text(

                    widget.body ?? AppStrings.errorTryAgain,

                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall!
                        .apply(
                          color: widget.textColor ?? ColorManager.black,
                        )
                        .copyWith(fontSize: 18),
                  ),
                ),
                if (widget.tryAgainFunction != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16, top: 8),
                    child: LinkButton(
                      title: AppStrings.tryAgain.tr(),
                      textColor: Theme.of(context).primaryColor,
                      onPressed: () {
                        widget.tryAgainFunction!();
                        if (widget.type == ErrorType.unauthorizedError) {
                          StorageService().remove("token");
                          //StorageService().clear();
                          Navigator.of(context).pushNamedAndRemoveUntil(
                              Routes.splashRout,
                              (Route<dynamic> route) => false);
                        }
                      },
                    ),
                  )
              ],
            ),
          ),
        ),
      ),
    );
  }
}
