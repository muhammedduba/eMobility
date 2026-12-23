import 'package:cupertino_ui/cupertino_ui.dart' as cupertino show GlobalCupertinoLocalizations;
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../features/resources/routes_manager.dart';
import '../data/provider/theme_provider.dart';
import '../design/app_theme.dart';
import '../design/palette.dart';
import '../motion/hex_route.dart';
import '../widgets/kit.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.initialRoute = Routes.splashRoute});
  final String initialRoute;

  static final navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Hexabitz eMobility',
      debugShowCheckedModeBanner: false,
      // material_ui and cupertino_ui ship their own localizations; the ones
      // easy_localization brings are for the old flutter/material classes
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        cupertino.GlobalCupertinoLocalizations.delegate,
        ...context.localizationDelegates,
      ],
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      theme: AppTheme.of(Palette.paper),
      darkTheme: AppTheme.of(Palette.night),
      themeMode: theme.mode,
      themeAnimationDuration: const Duration(milliseconds: 450),
      themeAnimationCurve: Curves.easeOutCubic,
      scrollBehavior: const _BouncyScroll(),
      onGenerateRoute: RoutesGenerator.getRoute,
      initialRoute: initialRoute,
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
              .copyWith(statusBarColor: Colors.transparent, systemNavigationBarColor: Colors.transparent),
          child: TapOrigin(child: ToastHost(child: child!)),
        );
      },
    );
  }
}

class _BouncyScroll extends ScrollBehavior {
  const _BouncyScroll();
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
}
