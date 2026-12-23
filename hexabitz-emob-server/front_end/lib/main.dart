import 'package:easy_localization/easy_localization.dart';
import 'package:emob_front/core/routes/router.dart';
import 'package:emob_front/core/routes/routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_phoenix/flutter_phoenix.dart';

import 'core/public/language_manager.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await EasyLocalization.ensureInitialized();
  runApp(EasyLocalization(
      supportedLocales: const [/*ARABIC_LOCAL, */ENGLISH_LOCAL],
      path: ASSET_PATH_LOCALIZATION,
      child:  Phoenix(child: const MyApp())));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});


  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {


  @override
  Future<void> didChangeDependencies() async {
    context.setLocale(await getLocale());
    super.didChangeDependencies();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      title: 'Scooter Admin Dashboard',
      theme: ThemeData(
        useMaterial3: true,
      ),
      onGenerateRoute: AppRouter.generateRoutes,
      initialRoute: AppRoutes.DASHBOARD_PAGE,
    );
  }
}
