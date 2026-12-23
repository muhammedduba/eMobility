import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_phoenix/flutter_phoenix.dart';
import 'package:provider/provider.dart';
import 'package:scooter_app/core/app/di.dart';
import 'package:scooter_app/core/app/myApp.dart';
import 'package:scooter_app/core/data/provider/ble_provider.dart';
import 'package:scooter_app/core/data/provider/theme_provider.dart';
import 'package:scooter_app/features/resources/language_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual,
      overlays: [SystemUiOverlay.bottom]);
  await EasyLocalization.ensureInitialized();
  await initAppModule();
  runApp(EasyLocalization(
    supportedLocales: const [ARABIC_LOCAL, ENGLISH_LOCAL],
    path: ASSET_PATH_LOCALIZATION,
    child: MultiProvider(providers: [
      ChangeNotifierProvider(
        create: (ctx) => ThemeProvider(),
      ),
      ChangeNotifierProvider(
        create: (ctx) => BleProvider(ctx: ctx),
      ),
    ], child: Phoenix(child: MyApp())),
  ));
}
