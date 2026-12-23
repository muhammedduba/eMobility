import 'package:cupertino_ui/cupertino_ui.dart' as cupertino show GlobalCupertinoLocalizations;
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../features/resources/routes_manager.dart';
import '../data/provider/theme_provider.dart';
import '../design/app_theme.dart';
import '../design/palette.dart';
import '../motion/hex_route.dart';
import '../widgets/kit.dart';
import 'app_settings.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.initialRoute});
  final String? initialRoute;

  static final navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>();
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Hexabitz eMobility · Fleet',
      debugShowCheckedModeBanner: false,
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
      scrollBehavior: const _DashScroll(),
      onGenerateRoute: RoutesGenerator.getRoute,
      initialRoute: initialRoute ?? (AppSettings.isSignedIn ? Routes.shellRoute : Routes.signInRoute),
      builder: (context, child) => TapOrigin(child: ToastHost(child: child!)),
    );
  }
}

/// Bouncy like iOS, and drag-scrollable with a mouse too.
class _DashScroll extends MaterialScrollBehavior {
  const _DashScroll();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
}
