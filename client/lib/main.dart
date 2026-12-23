import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/app/di.dart';
import 'core/app/language.dart';
import 'core/app/my_app.dart';
import 'core/data/provider/ble_provider.dart';
import 'core/data/provider/theme_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await EasyLocalization.ensureInitialized();
  await initAppModule();
  runApp(EasyLocalization(
    supportedLocales: const [englishLocale, arabicLocale],
    path: assetPathLocalization,
    fallbackLocale: englishLocale,
    child: MultiProvider(providers: [
      ChangeNotifierProvider(create: (_) => ThemeProvider()),
      ChangeNotifierProvider(create: (_) => BleProvider()),
    ], child: const MyApp()),
  ));
}
