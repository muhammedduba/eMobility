import 'dart:io';
import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:emob_dashboard/core/app/app_settings.dart';
import 'package:emob_dashboard/core/app/di.dart';
import 'package:emob_dashboard/core/app/language.dart';
import 'package:emob_dashboard/core/app/my_app.dart';
import 'package:emob_dashboard/core/data/demo/embedded_backend.dart';
import 'package:emob_dashboard/core/data/live/fleet_live.dart';
import 'package:emob_dashboard/core/data/provider/theme_provider.dart';
import 'package:emob_dashboard/core/widgets/dash_kit.dart';
import 'package:emob_dashboard/features/resources/routes_manager.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Screenshots go to test/shots when SHOTS=1.
final bool shots = Platform.environment['SHOTS'] == '1';
final bool ar = Platform.environment['LOCALE'] == 'ar';

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> files) async {
    final l = FontLoader(family);
    for (final f in files) {
      l.addFont(Future.value(ByteData.sublistView(File(f).readAsBytesSync())));
    }
    await l.load();
  }

  await load('Readex', [for (final w in [300, 400, 500, 600, 700]) 'assets/fonts/ReadexPro-$w.ttf']);
  await load('JetMono', ['assets/fonts/JetBrainsMono-500.ttf', 'assets/fonts/JetBrainsMono-700.ttf']);
  final root = Platform.environment['FLUTTER_ROOT'] ?? '/opt/flutter';
  await load('MaterialIcons', ['$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf']);
}

/// Lets real async work (the in-page backend) run while frames advance.
Future<void> _settle(WidgetTester t, [int ms = 1500]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 15)));
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _shot(WidgetTester t, String name) async {
  if (!shots) return;
  await t.runAsync(() async {
    // ignore: invalid_use_of_protected_member
    final layer = t.binding.renderViews.first.debugLayer! as OffsetLayer;
    final img = await layer.toImage(Offset.zero & t.view.physicalSize, pixelRatio: 1);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    final dir = Platform.environment['SHOTDIR'] ?? 'test/shots';
    Directory(dir).createSync(recursive: true);
    File('$dir/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

Widget _app() => EasyLocalization(
      supportedLocales: const [englishLocale, arabicLocale],
      path: assetPathLocalization,
      fallbackLocale: englishLocale,
      startLocale: ar ? arabicLocale : englishLocale,
      saveLocale: false,
      child: MultiProvider(providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => FleetLive()),
      ], child: const MyApp(initialRoute: Routes.signInRoute)),
    );

Finder _page() => find.descendant(of: find.byType(DashPage).last, matching: find.byType(Scrollable)).first;

Future<void> _rail(WidgetTester t, String en, String arabic, String shot) async {
  final f = find.text(ar ? arabic : en);
  await t.tap(f.first);
  await _settle(t, 2600);
  await _shot(t, shot);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'), (call) async => Directory.systemTemp.path);
    SharedPreferences.setMockInitialValues({if (Platform.environment['THEME'] == 'light') 'theme_mode': 'light'});
    await EasyLocalization.ensureInitialized();
    await initAppModule();
    await _loadFonts();
    AppSettings.mode = ConnectionMode.demo;
  });

  testWidgets('dashboard in demo mode: sign in and visit every section', (t) async {
    t.view.physicalSize = const Size(1600, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
    await t.pumpWidget(_app());
    await _settle(t, 1600);
    await _shot(t, '01_sign_in');

    await t.tap(find.text('admin'));
    await t.pump();
    await t.tap(find.text(ar ? 'تسجيل الدخول' : 'Sign in').first);
    await _settle(t, 5000);
    await _shot(t, '02_overview');
    expect(find.text(ar ? 'النشاط المباشر' : 'LIVE ACTIVITY'), findsWidgets);

    // scroll the overview to the charts
    await t.dragFrom(const Offset(900, 300), const Offset(0, -700));
    await _settle(t, 1500);
    await _shot(t, '03_overview_charts');

    await _rail(t, 'Fleet', 'الأسطول', '04_fleet');
    await t.tap(find.textContaining('HXB-S1-0003').first);
    await _settle(t, 3500);
    await _shot(t, '05_scooter');
    await t.tap(find.text(ar ? 'تنبيه صوتي' : 'Ring').first);
    await _settle(t, 800);
    await t.drag(_page(), const Offset(0, -900));
    await _settle(t, 1500);
    await _shot(t, '06_scooter_lower');

    await _rail(t, 'Rides', 'الرحلات', '07_rides');
    await t.tap(find.textContaining('HXB-S1-').first);
    await _settle(t, 3000);
    await _shot(t, '08_ride');

    await _rail(t, 'People', 'المستخدمون', '09_people');
    await _rail(t, 'Zones', 'المناطق', '10_zones');
    await t.tap(find.text(ar ? 'رسم منطقة' : 'Draw zone'));
    await _settle(t, 800);
    await _shot(t, '11_zone_draw');
    await t.tap(find.text(ar ? 'إلغاء' : 'Cancel').last);
    await _settle(t, 500);

    await _rail(t, 'Alerts', 'التنبيهات', '12_alerts');
    await _rail(t, 'Firmware', 'البرمجيات الثابتة', '13_firmware');
    await t.tap(find.text(ar ? 'نشر التحديث' : 'Roll out').first);
    await _settle(t, 800);
    await t.tap(find.text(ar ? 'بدء النشر' : 'Start rollout'));
    await _settle(t, 4000);
    await _shot(t, '13b_rollout');
    await _rail(t, 'Organizations', 'المؤسسات', '14_orgs');
    await _rail(t, 'Settings', 'الإعدادات', '15_settings');

    // command palette
    await t.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await t.sendKeyEvent(LogicalKeyboardKey.keyK);
    await t.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await _settle(t, 600);
    await t.enterText(find.byType(TextField).last, '000');
    await _settle(t, 500);
    await _shot(t, '16_palette');
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await _settle(t, 500);

    // narrow window: the rail folds into a drawer
    t.view.physicalSize = const Size(430, 900);
    await _settle(t, 1500);
    await _shot(t, '17_narrow');

    // stop timers before the test ends
    await t.pumpWidget(const SizedBox());
    await t.runAsync(() => EmbeddedBackend.reset());
    await _settle(t, 8000);
  });
}
