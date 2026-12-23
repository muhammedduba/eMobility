import 'dart:async';
import 'dart:io';

import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:location/location.dart' as loc;
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';
import 'package:scooter_app/core/app/app_perfrences/app_prefrences.dart';
import 'package:scooter_app/core/app/di.dart';
import 'package:scooter_app/core/data/provider/theme_provider.dart';
import 'package:scooter_app/features/resources/assets_manager.dart';
import 'package:scooter_app/features/resources/color_manager.dart';
import 'package:scooter_app/features/resources/constants_manager.dart';
import 'package:scooter_app/features/resources/routes_manager.dart';
import 'package:scooter_app/features/resources/values_manager.dart';

class SplashView extends StatefulWidget {
  const SplashView({super.key});

  @override
  State<SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<SplashView> {
  Timer? _timer;
  final AppPrefrences _appPrefrences = instance<AppPrefrences>();
  final fbInstance = FlutterBluePlus.instance;
  loc.Location location = loc.Location();

  Future<int> getAndroidSDK(BuildContext ctx) async {
    //This for check Location permission
    //if IOS app did not work check this code (permission.locationWhenInUse.status)
    if (Platform.isAndroid) {
      DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
      AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
      //print('Running on ${androidInfo.version.sdkInt}');
      int androidVersion = androidInfo.version.sdkInt;
      return androidVersion;
    } else {
      return 0;
    }
  }

  Future<bool> checkPermissionBluetooth(BuildContext ctx) async {
    int sdkNumber = await getAndroidSDK(ctx);
    bool bluetooth = await Permission.bluetooth.request().isGranted;
    bool bluetoothConnect =
        await Permission.bluetoothConnect.request().isGranted;
    bool bluetoothScan = await Permission.bluetoothScan.request().isGranted;

    if (sdkNumber > 30) {
      bluetooth = true;
    }

    if (bluetooth && bluetoothConnect && bluetoothScan) {
      return Future<bool>.value(true);
    } else {
      PermissionStatus statusBluetooth = await Permission.bluetooth.status;
      PermissionStatus statusBluetoothConnect =
          await Permission.bluetoothConnect.status;
      PermissionStatus statusBluetoothScan =
          await Permission.bluetoothScan.status;

      if (sdkNumber > 30) {
        statusBluetooth = PermissionStatus.granted;
      }

      if (ctx.mounted) {
        if (statusBluetooth.isDenied ||
            statusBluetooth.isPermanentlyDenied ||
            statusBluetooth.isRestricted ||
            statusBluetoothConnect.isDenied ||
            statusBluetoothConnect.isPermanentlyDenied ||
            statusBluetoothConnect.isRestricted ||
            statusBluetoothScan.isDenied ||
            statusBluetoothScan.isPermanentlyDenied ||
            statusBluetoothScan.isRestricted) {
          showDialog(
              context: ctx,
              builder: (BuildContext context) => CupertinoAlertDialog(
                    title: const Text('Bluetooth Permission'),
                    content: const Text(
                        'This app needs Bluetooth access for connection  '),
                    actions: <Widget>[
                      CupertinoDialogAction(
                        child: const Text(
                          'Deny',
                          style: TextStyle(color: Colors.redAccent),
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                      CupertinoDialogAction(
                          child: const Text('Settings'),
                          onPressed: () {
                            Navigator.of(context).pop();
                            openAppSettings();
                          }),
                    ],
                  ));
        }
      }
      if (statusBluetooth.isGranted &&
          statusBluetoothConnect.isGranted &&
          statusBluetoothScan.isGranted) {
        return Future<bool>.value(true);
      }
    }
    return Future<bool>.value(false);
    //print(status);
  }

  Future<void> _checkLocationPermission() async {
    if (await Permission.location.serviceStatus.isEnabled) {
      //permission is enabled
      await _requestLocationPermission();
    } else if (await Permission.location.serviceStatus.isDisabled) {
      //permission is disabled
      await _enableLocationService().then((value) async {
        await _requestLocationPermission();
      });
    } else if (await Permission.location.isPermanentlyDenied) {
      openAppSettings();
    }
  }

  Future<bool> bluetoothIsEnable(BuildContext ctx) async {
    bool bluetoothIsEnable = await FlutterBluePlus.adapterState.first == BluetoothAdapterState.on;
    if (kDebugMode) {
      print(
        'bluetoothIsEnable:................................$bluetoothIsEnable');
    }
    if (bluetoothIsEnable) {
      //bluetoothConnection(ctx);
      return true;
    } else {
      return false;
    }
  }

  Future<bool> checkAll(Function retry, BuildContext ctx) async {
    bool check = false;

    if (!Platform.isIOS) {
      check = await checkPermissionBluetooth(ctx);
      if (!check) {
        retry();
        return Future<bool>.value(false);
      }
    }

    check = await bluetoothIsEnable(ctx);
    if (!check) {
      showAlertDialog("Bluetooth is not enable", retry, ctx);
      return Future<bool>.value(false);
    }
    return Future<bool>.value(true);
  }

  Future<bool> checkBluetooth(Function retry, BuildContext ctx) async {
    bool check = false;

    check = await bluetoothIsEnable(ctx);
    if (!check) {
      showAlertDialog("Bluetooth is not enable", retry, ctx);
      return Future<bool>.value(false);
    }
    return Future<bool>.value(true);
  }

  Future<void> _requestLocationPermission() async {
    var status = Permission.location.status;
    if (await status.isGranted) {
      return;
    } else if (await status.isDenied) {
      await Permission.location.request();
      await _requestLocationPermission();
    }
  }

  Future<void> _enableLocationService() async {
    bool serviceEnabled = await location.serviceEnabled();
    if (!serviceEnabled) {
      serviceEnabled = await location.requestService();
      if (!serviceEnabled) {
        debugPrint('Location Denied once');
        await _enableLocationService();
      } else {
        return;
      }
    }
  }

  void _goNext(BuildContext ctx) async {
    await _checkLocationPermission();
    await checkAll(
      () {
        _goNext(ctx);
      },
      ctx,
    ).then((value) {
      if (value) {
        Navigator.of(context).pushReplacementNamed(Routes.qrViewRout);
        //Navigator.of(context).pushReplacementNamed(Routes.connectionViewRout);
        //Navigator.of(context).pushReplacementNamed(Routes.mainRout);
      }
    });
  }

  void _startDelay(BuildContext ctx) {
    _timer = Timer(const Duration(seconds: AppConstants.splashDelay), () {
      _goNext(ctx);
    });
  }

  void showAlertDialog(String text, Function retry, BuildContext context) {
    showGeneralDialog(
      barrierLabel: "Label",
      barrierDismissible: false,
      barrierColor: Colors.black.withOpacity(0.5),
      transitionDuration: const Duration(milliseconds: 400),
      context: context,
      pageBuilder: (context, anim1, anim2) {
        return Align(
          alignment: Alignment.center,
          child: Container(
            height: 150,
            width: 350,
            margin: const EdgeInsets.only(bottom: 50, left: 12, right: 12),
            decoration: BoxDecoration(
              color: const Color(0xffeceaea),
              borderRadius: BorderRadius.circular(40),
            ),
            // padding: const EdgeInsets.all(30),
            child: SizedBox.expand(child: StatefulBuilder(
              builder: (context, setState) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Material(
                      color: Colors.transparent,
                      child: SizedBox(
                        width: 250,
                        //height: 50,
                        child: Text(text,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                color: ColorManager.darkGrey,
                                fontSize: 22,
                                fontWeight: FontWeight.w500)),
                      ),
                    ),
                    //AbsordPointer
                    Center(
                      child: ElevatedButton(
                        style: ButtonStyle(
                            backgroundColor: MaterialStateProperty.all(
                                ColorManager.primary)),
                        child: const Padding(
                          padding: EdgeInsets.all(8.0),
                          child: Text('Retry',
                              style:
                                  TextStyle(color: Colors.white, fontSize: 14)),
                        ),
                        onPressed: () {
                          retry();
                          Navigator.pop(context);
                        },
                      ),
                    ),
                  ],
                );
              },
            )),
          ),
        );
      },
      transitionBuilder: (context, anim1, anim2, child) {
        return SlideTransition(
          position: Tween(begin: const Offset(0, -1), end: const Offset(0, 0))
              .animate(anim1),
          child: child,
        );
      },
    );
  }

  Future<bool> getMode() async {
    return  await _appPrefrences.getAppTheme();
  }

  @override
  void initState() {
    getMode().then((value) {
      Provider.of<ThemeProvider>(context, listen: false).setAppTheme(value);

    });
    super.initState();
    _startDelay(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      body: const Padding(
        padding: EdgeInsets.all(AppPadding.p100),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image(
                image: AssetImage(ImageAssets.splashLogo),
              ),
              SizedBox(
                height: AppSize.s50,
              ),
              Image(
                image: AssetImage(ImageAssets.moreTechLogoNoBackground),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    // TODO: implement dispose
    _timer!.cancel();
    super.dispose();
  }
}
