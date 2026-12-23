import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:scooter_app/core/app/app_settings.dart';
import 'package:scooter_app/core/app/di.dart';
import 'package:scooter_app/core/app/language.dart';
import 'package:scooter_app/core/app/my_app.dart';
import 'package:scooter_app/core/data/demo/embedded_backend.dart';
import 'package:scooter_app/core/data/provider/ble_provider.dart';
import 'package:scooter_app/core/data/provider/theme_provider.dart';
import 'package:scooter_app/features/qr_scan/view/qr_scan_view.dart';
import 'package:scooter_app/features/resources/routes_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Screenshots go to test/shots when SHOTS=1.
final bool shots = Platform.environment['SHOTS'] == '1';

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

Future<void> _pumpFor(WidgetTester t, Duration d) async {
  final steps = d.inMilliseconds ~/ 50;
  for (var i = 0; i < steps; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// Lets real async work (the in-app backend) run while frames advance.
Future<void> _settle(WidgetTester t, [int ms = 1500]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 20)));
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _shot(WidgetTester t, String name) async {
  if (!shots) return;
  await t.runAsync(() async {
    // ignore: invalid_use_of_protected_member
    final layer = t.binding.renderViews.first.debugLayer! as OffsetLayer;
    final img = await layer.toImage(Offset.zero & t.view.physicalSize, pixelRatio: 0.66);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    final dir = Platform.environment['SHOTDIR'] ?? 'test/shots';
    Directory(dir).createSync(recursive: true);
    File('$dir/$name.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

Widget _app(String start) => EasyLocalization(
      supportedLocales: const [englishLocale, arabicLocale],
      path: assetPathLocalization,
      fallbackLocale: englishLocale,
      startLocale: Platform.environment['LOCALE'] == 'ar' ? arabicLocale : englishLocale,
      saveLocale: false,
      child: MultiProvider(providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => BleProvider()),
      ], child: MyApp(initialRoute: start)),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/path_provider'), (call) async => Directory.systemTemp.path);
    SharedPreferences.setMockInitialValues({if (Platform.environment['THEME'] == 'light') 'theme_mode': 'light'});
    await EasyLocalization.ensureInitialized();
    await initAppModule();
    await _loadFonts();
    QrScanView.cameraEnabled = false;
    AppSettings.mode = ConnectionMode.demo;
  });

  testWidgets('rider flow in demo mode: scan, sign in, pair, ride, end', (t) async {
    t.view.physicalSize = const Size(1179, 2556);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);

    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
    await t.pumpWidget(_app(Routes.splashRoute));
    await _settle(t, 600);
    await _shot(t, '01_splash');
    await _settle(t, 2600);
    expect(find.text('Scooters nearby').evaluate().isNotEmpty || find.text('سكوترات قريبة').evaluate().isNotEmpty, isTrue);
    await _settle(t, 1500);
    await _shot(t, '02_scan');

    // tap the first nearby sticker
    await t.tap(find.textContaining('HXB-S1-').first);
    await _settle(t, 2000);
    await _shot(t, '03_sign_in');

    // fill the demo account and sign in
    await t.tap(find.textContaining('rider / Rider@2026'));
    await t.pump();
    final login = find.text(Platform.environment['LOCALE'] == 'ar' ? 'تسجيل الدخول' : 'Sign in');
    await t.ensureVisible(login.first);
    await t.tap(login.first);
    await _settle(t, 1800);
    await _shot(t, '04_pairing');
    await _settle(t, 6000);
    final ble = Provider.of<BleProvider>(t.element(find.byType(Scaffold).first), listen: false);
    expect(ble.isReady, isTrue, reason: 'link phase ${ble.phase} ${ble.error}');
    await _settle(t, 2000);
    expect(AppSettings.sessionId, isNot(0));
    await _shot(t, '05_home_locked');

    // unlock with the slider: unlock directly through the provider (the drag
    // is covered by the slider widget itself) and let the scooter ride
    await t.runAsync(() => ble.unlock());
    await _settle(t, 4000);
    expect(ble.frame!.isLocked, isFalse);
    await t.runAsync(() => ble.toggleLight());
    await _settle(t, 7000);
    expect(ble.frame!.currentSpeed, greaterThan(1));
    await _shot(t, '06_home_riding');

    final nav = MyApp.navigatorKey.currentState!;
    for (final (route, name) in [
      (Routes.statusViewRoute, '07_status'),
      (Routes.batteryViewRoute, '08_battery'),
      (Routes.settingsViewRoute, '09_ride_settings'),
      (Routes.diagnosticsRoute, '10_diagnostics'),
      (Routes.findRoute, '11_find'),
      (Routes.mapViewRoute, '12_map'),
      (Routes.ridesRoute, '13_rides'),
      (Routes.preferencesRoute, '14_preferences'),
      (Routes.connectionRoute, '15_connection'),
    ]) {
      nav.pushNamed(route);
      await _settle(t, 300);
      if (name == '07_status') await _shot(t, '07a_transition');
      await _settle(t, 3200);
      await _shot(t, name);
      nav.pop();
      await _settle(t, 700);
    }

    // a ride detail
    final firstRide = EmbeddedBackend.backend.store.rides.values.firstWhere((r) => !r.active);
    nav.pushNamed(Routes.rideDetailRoute, arguments: {'id': firstRide.id});
    await _settle(t, 2500);
    await _shot(t, '16_ride_detail');
    nav.pop();
    await _settle(t, 700);

    // end the ride
    await t.runAsync(() => ble.lock());
    await _settle(t, 1000);
    final endLabel = Platform.environment['LOCALE'] == 'ar' ? 'إنهاء الرحلة' : 'End ride';
    final end = find.text(endLabel);
    await t.scrollUntilVisible(end, 400, scrollable: find.byType(Scrollable).first);
    await _settle(t, 300);
    await t.tap(end.last);
    await _settle(t, 900);
    await _shot(t, '17_end_sheet');
    final confirm = find.text('End ride and lock').evaluate().isNotEmpty ? find.text('End ride and lock') : find.text('إنهاء الرحلة والقفل');
    await t.tap(confirm);
    await _settle(t, 4000);
    expect(AppSettings.sessionId, 0);
    await _shot(t, '18_trip_summary');

    await t.runAsync(() => ble.disconnectFromDevice());
    await t.pumpWidget(const SizedBox());
    await t.runAsync(() => EmbeddedBackend.reset());
    await _pumpFor(t, const Duration(milliseconds: 500));
  });
}
