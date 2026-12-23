import 'package:flutter/material.dart';
import 'package:scooter_app/presentation/resources/color_manager.dart';
import 'package:scooter_app/presentation/resources/values_manager.dart';

Widget customCard(BuildContext context, Widget child) {
  return Padding(
    padding: const EdgeInsets.all(AppPadding.p8),
    child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.secondary,
          boxShadow: [
            BoxShadow(
              color: Theme.of(context).colorScheme.shadow,
              spreadRadius: AppSize.s8,
              blurRadius: AppSize.s28,
              offset:
                  const Offset(0, AppSize.s14), // changes position of shadow
            ),
          ],
          borderRadius: const BorderRadius.all(
            Radius.circular(AppSize.s20),
          ),
        ),
        child: child),
  );
}

Widget getCardTitle(String title, BuildContext context) {
  return Padding(
    padding: const EdgeInsets.only(
      top: AppPadding.p8,
      right: AppPadding.p20,
      left: AppPadding.p12,
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.end,
      mainAxisSize: MainAxisSize.max,
      children: [
        Expanded(
          child: Padding(
            padding:
            const EdgeInsets.only(left: AppSize.s12, right: AppPadding.p12),
            child: Divider(
              color: ColorManager.dividerGrey,
              thickness: AppSize.s1_5,
            ),
          ),
        ),
        Text(
          title,
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        Expanded(
          child: Padding(
            padding:
            const EdgeInsets.only(left: AppSize.s12, right: AppPadding.p12),
            child: Divider(
              color: ColorManager.dividerGrey,
              thickness: AppSize.s1_5,
            ),
          ),
        )
      ],
    ),
  );
}
