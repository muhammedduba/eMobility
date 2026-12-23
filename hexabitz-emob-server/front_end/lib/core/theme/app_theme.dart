import 'package:flutter/material.dart';

import 'app_colors.dart';

class AppTheme {
  /* 1. You can change the color of any text by the following example :
          Text("Example Text",
          style: Theme.of(context).textTheme.apply(
                bodyColor: AppColors.black, // for body text color
                displayColor: Colors.black, // for header Text color
              ).headline1)

      2. You can get the link style by using the following:
            Text( "App",
                  style: Theme.of(context).textTheme.apply(
                                  bodyColor: AppColors.linkBlue, // for body text color
                                  decoration: TextDecoration.underline,
              ).bodyMedium)

     */

  static ThemeData mainTheme = ThemeData(
      primaryColor: AppColors.primaryColor,
      //colorSchemeSeed: AppColors.accentColor,
      scaffoldBackgroundColor: AppColors.backgroundColor,
      backgroundColor: AppColors.white,
      fontFamily: 'CAIRO',
      visualDensity: VisualDensity.adaptivePlatformDensity,
      appBarTheme: AppBarTheme(
          color: AppColors.cyanColor,
          iconTheme: IconThemeData(color: AppColors.white)),
      textTheme: TextTheme(
          displayLarge: TextStyle(
              fontSize: 28.0,
              fontWeight: FontWeight.w700,
              fontFamily: 'CAIRO',
              color: AppColors.black),
          displayMedium: TextStyle(
              fontSize: 24.0,
              fontWeight: FontWeight.bold,
              fontFamily: 'CAIRO',
              color: AppColors.black),
          displaySmall: TextStyle(
              fontSize: 21.0,
              fontWeight: FontWeight.bold,
              fontFamily: 'CAIRO',
              color: AppColors.black),
          headlineMedium: TextStyle(
              fontSize: 18.0,
              fontWeight: FontWeight.bold,
              fontFamily: 'CAIRO',
              color: AppColors.black),
          headlineSmall: TextStyle(
              fontSize: 14.0,
              fontWeight: FontWeight.bold,
              fontFamily: 'CAIRO',
              color: AppColors.black),
          titleLarge: TextStyle(
              fontSize: 14.0,
              fontWeight: FontWeight.normal,
              fontFamily: 'CAIRO',
              color: AppColors.black),
          bodySmall: TextStyle(
              fontSize: 10.0,
              fontWeight: FontWeight.normal,
              fontFamily: 'CAIRO',
              color: AppColors.black),
          labelSmall: TextStyle(
              fontSize: 8.0,
              fontWeight: FontWeight.normal,
              fontFamily: 'CAIRO',
              color: AppColors.black),
          bodyLarge: TextStyle(
              fontSize: 19.0,
              fontWeight: FontWeight.normal,
              fontFamily: 'CAIRO',
              color: AppColors.black),
          bodyMedium: TextStyle(
              fontSize: 14.0,
              fontWeight: FontWeight.w300,
              fontFamily: 'CAIRO',
              color: AppColors.black),
          labelLarge: TextStyle(
              fontSize: 18.0,
              fontWeight: FontWeight.w700,
              fontFamily: 'CAIRO',
              color: AppColors.buttonTextColor)),
      dividerColor: AppColors.dividerColor,
      iconTheme: IconThemeData(color: AppColors.iconColor),
      checkboxTheme: CheckboxThemeData(
     side:BorderSide(color: AppColors.whiteRalColor,),
         visualDensity: const VisualDensity(
          horizontal: -4, vertical: -4),
      ),
      buttonTheme: ButtonThemeData(
        height: 52,
        disabledColor: AppColors.buttonDisabledColor,
        colorScheme:  ColorScheme(
            background: const Color.fromRGBO(68, 104, 176, 0.71),
            primary: AppColors.accentColor,
            secondary: const Color.fromRGBO(44, 84, 162, 1),
            primaryContainer: AppColors.primaryColor,
            onBackground: AppColors.primaryColor,
            onPrimary: AppColors.primaryColor,
            onSurface: AppColors.primaryColor,
            onSecondary: AppColors.primaryColor,
            onError: Colors.red,
            secondaryContainer: AppColors.primaryColor,
            surface: AppColors.primaryColor,
            error: Colors.red,
            brightness: Brightness.light),
      ));
}
