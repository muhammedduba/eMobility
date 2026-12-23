import 'package:flutter/material.dart';
import 'package:scooter_app/presentation/resources/color_manager.dart';
import 'package:scooter_app/presentation/resources/font_manager.dart';
import 'package:scooter_app/presentation/resources/styles_manager.dart';
import 'package:scooter_app/presentation/resources/values_manager.dart';

ThemeData getApplicationTheme(bool light) {
  if (light) {
    return lightTheme;
  } else {
    return darkTheme;
  }
}

final lightTheme = ThemeData(
//main theme
  primaryColor: ColorManager.primary,
  primaryColorLight: ColorManager.lightPrimary,
  primaryColorDark: ColorManager.darkPrimary,
  disabledColor: ColorManager.grey1,
  splashColor: ColorManager.lightPrimary, //ripple effect
  colorScheme: ColorScheme.light(
      background: Color(0xfff8f8f8),
      secondary: ColorManager.white,
      shadow: ColorManager.shadow, //ColorManager.shadowColor
      outline: ColorManager.textGrey,
      primary: ColorManager.primary,
      tertiary:Colors.blue[700]!,
      secondaryContainer:ColorManager.dividerGrey ),
//cardveiw theme
  cardTheme: CardTheme(
    color: ColorManager.white,
    shadowColor: ColorManager.grey,
    elevation: AppSize.s4,
  ),
//appbar theme
  appBarTheme: AppBarTheme(
    centerTitle: true,
    color: ColorManager.white,
    iconTheme: IconThemeData(color: ColorManager.primary),
    elevation: AppSize.s0,
    shadowColor: ColorManager.lightPrimary,
    titleTextStyle: getRegularStyle(
      color: ColorManager.white,
      fontSize: FontSizeManager.s16,
    ),
  ),
//button theme
  buttonTheme: ButtonThemeData(
    shape: StadiumBorder(),
    disabledColor: ColorManager.grey1,
    buttonColor: ColorManager.primary,
    splashColor: ColorManager.lightPrimary,
  ),
//elevated button theme
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      elevation: 0,
      textStyle: getRegularStyle(
        color: ColorManager.white,
        fontSize: FontSizeManager.s17,
      ),
      backgroundColor: ColorManager.primary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSize.s20),
      ),
    ),
  ),
//text theme
  textTheme: TextTheme(
    displayLarge: getBoldStyle(
      color: ColorManager.textGrey,
      fontSize: FontSizeManager.s16,
    ),
    headlineLarge: getBoldStyle(
      color: ColorManager.textGrey,
      fontSize: FontSizeManager.s22,
    ),
    headlineMedium: getBoldStyle(
      color: ColorManager.textGrey,
      fontSize: FontSizeManager.s18,
    ),
    headlineSmall: getRegularStyle(
      color: ColorManager.textGrey,
      fontSize: FontSizeManager.s16,
    ),
    titleLarge: getBoldStyle(
      color: ColorManager.textGrey,
      fontSize: FontSizeManager.s50,
    ),
    titleMedium: getMediumStyle(
      color: ColorManager.textGrey,
      fontSize: FontSizeManager.s16,
    ),
    bodyLarge: getRegularStyle(color: ColorManager.textGrey),
    bodySmall: getRegularStyle(color: ColorManager.textGrey),
    labelLarge: getBoldStyle(
        fontSize: FontSizeManager.s16, color: ColorManager.textGrey),
  ),
//input decoration theme (text form field)
  inputDecorationTheme: InputDecorationTheme(
    contentPadding: EdgeInsets.all(AppPadding.p8),
    hintStyle: getRegularStyle(
      color: ColorManager.grey,
      fontSize: FontSizeManager.s14,
    ),
    labelStyle: getMediumStyle(
      color: ColorManager.grey,
      fontSize: FontSizeManager.s14,
    ),
    errorStyle: getRegularStyle(
      color: ColorManager.error,
    ),
    enabledBorder: OutlineInputBorder(
      borderSide: BorderSide(
        color: ColorManager.grey,
        width: AppSize.s1_5,
      ),
      borderRadius: BorderRadius.all(Radius.circular(AppSize.s8)),
    ),
    focusedBorder: OutlineInputBorder(
      borderSide: BorderSide(
        color: ColorManager.primary,
        width: AppSize.s1_5,
      ),
      borderRadius: BorderRadius.all(Radius.circular(AppSize.s8)),
    ),
    errorBorder: OutlineInputBorder(
      borderSide: BorderSide(
        color: ColorManager.error,
        width: AppSize.s1_5,
      ),
      borderRadius: BorderRadius.all(Radius.circular(AppSize.s8)),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderSide: BorderSide(
        color: ColorManager.primary,
        width: AppSize.s1_5,
      ),
      borderRadius: BorderRadius.all(Radius.circular(AppSize.s8)),
    ),
  ),
);

//dark theme
final darkTheme = ThemeData(
//main theme
  primaryColor: ColorManager.primary,
  primaryColorLight: ColorManager.lightPrimary,
  primaryColorDark: ColorManager.darkPrimary,
  disabledColor: ColorManager.grey1,
  splashColor: ColorManager.lightPrimary, //ripple effect
  colorScheme: ColorScheme.dark(
    background: ColorManager.darkBackground,
    secondary: ColorManager.secondary,
    shadow: ColorManager.shadowDark,
    tertiary:ColorManager.dividerGrey,
      secondaryContainer: Colors.blue[700]!
  ),
//cardveiw theme
  cardTheme: CardTheme(
    color: ColorManager.secondary,
    shadowColor: ColorManager.grey,
    elevation: AppSize.s4,
  ),
//appbar theme
  appBarTheme: AppBarTheme(
    centerTitle: true,
    color: ColorManager.secondary,
    elevation: AppSize.s0,
    shadowColor: ColorManager.lightPrimary,
    titleTextStyle: getRegularStyle(
      color: ColorManager.white,
      fontSize: FontSizeManager.s16,
    ),
  ),
//button theme
  buttonTheme: ButtonThemeData(
    shape: StadiumBorder(),
    disabledColor: ColorManager.grey1,
    buttonColor: ColorManager.primary,
    splashColor: ColorManager.lightPrimary,
  ),
  //elevated button theme
  elevatedButtonTheme: ElevatedButtonThemeData(
    style: ElevatedButton.styleFrom(
      textStyle: getRegularStyle(
        color: ColorManager.error,
        fontSize: FontSizeManager.s17,
      ),
      backgroundColor: ColorManager.primary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSize.s20),
      ),
    ),
  ),
//text theme
  textTheme: TextTheme(
    displayLarge: getBoldStyle(
      color: ColorManager.white,
      fontSize: FontSizeManager.s16,
    ),
    headlineLarge: getBoldStyle(
      color: ColorManager.white,
      fontSize: FontSizeManager.s22,
    ),
    headlineMedium: getBoldStyle(
      color: ColorManager.white,
      fontSize: FontSizeManager.s18,
    ),
    headlineSmall: getRegularStyle(
      color: ColorManager.white,
      fontSize: FontSizeManager.s16,
    ),
    titleLarge: getBoldStyle(
      color: ColorManager.white,
      fontSize: FontSizeManager.s50,
    ),
    titleMedium: getMediumStyle(
      color: ColorManager.white,
      fontSize: FontSizeManager.s16,
    ),
    bodyLarge: getRegularStyle(color: ColorManager.white),
    bodySmall: getRegularStyle(color: ColorManager.white),
  ),
//input decoration theme (text form field)
  // inputDecorationTheme: InputDecorationTheme(
  //   contentPadding: EdgeInsets.all(AppPadding.p8),
  //   hintStyle: getRegularStyle(
  //     color: ColorManager.grey,
  //     fontSize: FontSizeManager.s14,
  //   ),
  //   labelStyle: getMediumStyle(
  //     color: ColorManager.grey,
  //     fontSize: FontSizeManager.s14,
  //   ),
  //   errorStyle: getRegularStyle(
  //     color: ColorManager.error,
  //   ),
  //   enabledBorder: OutlineInputBorder(
  //     borderSide: BorderSide(
  //       color: ColorManager.grey,
  //       width: AppSize.s1_5,
  //     ),
  //     borderRadius: BorderRadius.all(Radius.circular(AppSize.s8)),
  //   ),
  //   focusedBorder: OutlineInputBorder(
  //     borderSide: BorderSide(
  //       color: ColorManager.primary,
  //       width: AppSize.s1_5,
  //     ),
  //     borderRadius: BorderRadius.all(Radius.circular(AppSize.s8)),
  //   ),
  //   errorBorder: OutlineInputBorder(
  //     borderSide: BorderSide(
  //       color: ColorManager.error,
  //       width: AppSize.s1_5,
  //     ),
  //     borderRadius: BorderRadius.all(Radius.circular(AppSize.s8)),
  //   ),
  //   focusedErrorBorder: OutlineInputBorder(
  //     borderSide: BorderSide(
  //       color: ColorManager.primary,
  //       width: AppSize.s1_5,
  //     ),
  //     borderRadius: BorderRadius.all(Radius.circular(AppSize.s8)),
  //   ),
  // ),
);
