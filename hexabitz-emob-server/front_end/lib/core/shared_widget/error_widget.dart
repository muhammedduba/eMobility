import 'package:flutter/material.dart';
import '../routes/routes.dart';
import '../services/api/error_types.dart';
import '../services/storage_service.dart';
import '../theme/app_colors.dart';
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
    widget.header ??= errorTypeHeader[widget.type];
    widget.body ??= errorTypeMsg[widget.type];
    if(!widget.isForLogin) {
      if (widget.type == ErrorType.unauthorizedError) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          StorageService().remove("token");
          //StorageService().clear();
          Navigator.of(context).pushNamedAndRemoveUntil(
              AppRoutes.SPLASH_SCREEN_ROUTE, (Route<dynamic> route) => false);
        });
      }
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Material(
          color: widget.backgroundColor ?? AppColors.blackRalColor,
          elevation: (widget.backgroundColor != null)
              ? (widget.backgroundColor == Colors.transparent)
                  ? 0
                  : 5
              : 5,
          child: Container(
            decoration:  BoxDecoration(
              border: widget.withBorder? Border.all(
                color: AppColors.accentColor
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
                              color: AppColors.darkGrey.withOpacity(0.5),
                            )),
                      ],
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: Text(

                    widget.body ?? 'Error, please try again',

                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineSmall!
                        .apply(
                          color: widget.textColor ?? AppColors.whiteRalColor,
                        )
                        .copyWith(fontSize: 18),
                  ),
                ),
                if (widget.tryAgainFunction != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16, top: 8),
                    child: LinkButton(
                      title: 'Try Again',
                      textColor: Theme.of(context).primaryColor,
                      onPressed: () {
                        widget.tryAgainFunction!();
                        if (widget.type == ErrorType.unauthorizedError) {
                          StorageService().remove("token");
                          //StorageService().clear();
                          Navigator.of(context).pushNamedAndRemoveUntil(
                              AppRoutes.SPLASH_SCREEN_ROUTE,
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
