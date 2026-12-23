import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:scooter_app/app/app_prefrences.dart';
import 'package:scooter_app/app/di.dart';
import 'package:scooter_app/data/provider/theme_provider.dart';
import 'package:scooter_app/presentation/resources/routes_manager.dart';

class MyApp extends StatefulWidget {
  //named constructor
  MyApp._internal();

  static final MyApp _instance = MyApp._internal();

  factory MyApp() => _instance;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  AppPrefrences _appPrefrences = instance<AppPrefrences>();

  @override
  void didChangeDependencies() {
    _appPrefrences.getLocale().then((locale) => {context.setLocale(locale)});
    super.didChangeDependencies();
  }

  @override
  Widget build(BuildContext context) {
    final themeProvider = Provider.of<ThemeProvider>(context);
    return MaterialApp(
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      debugShowCheckedModeBanner: false,
      onGenerateRoute: RoutesGenerator.getRout,
      initialRoute: Routes.splashRout,
      theme: themeProvider.getAppTheme(),
    );
  }
}
