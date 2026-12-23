// ignore_for_file: use_build_context_synchronously

import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';
import 'package:scooter_app/app/shared_widgets.dart';
import 'package:scooter_app/data/provider/ble_provider.dart';
import 'package:scooter_app/presentation/resources/assets_manager.dart';

import 'package:scooter_app/presentation/resources/color_manager.dart';
import 'package:scooter_app/presentation/resources/routes_manager.dart';
import 'package:scooter_app/presentation/resources/strings_manager.dart';
import 'package:scooter_app/presentation/resources/values_manager.dart';

class ConnectionScreenView extends StatefulWidget {
  const ConnectionScreenView({super.key});

  @override
  State<ConnectionScreenView> createState() => _ConnectionScreenViewState();
}

class _ConnectionScreenViewState extends State<ConnectionScreenView> {
  //final FlutterBluePlus flutterBlue = FlutterBluePlus.instance;
  final List<ScanResult> scanResults = [];
  bool isScaning = false;
  bool isTryToConnect = false;

  void scanForDevices() async {
    await FlutterBluePlus.stopScan();
    scanResults.clear();
    setState(() {
      isScaning = true;
    });
    FlutterBluePlus.startScan().timeout(
      const Duration(seconds: 10),
      onTimeout: () async {
        await FlutterBluePlus.stopScan();
        if (kDebugMode) {
          print(scanResults);
        }
        if (mounted) {
          setState(
            () {
              isScaning = false;
            },
          );
        }
      },
    );
    FlutterBluePlus.scanResults.listen((result) async {
      if (mounted) {
        _addDeviceToList(result);
      }
    });
  }

  void showLoadingIndicator() {
    showDialog(
      barrierDismissible: false,
      context: context,
      builder: (context) => Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          elevation: 1.5,
          backgroundColor: Colors.transparent,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.rectangle,
              borderRadius: BorderRadius.circular(15),
              boxShadow: const [BoxShadow(color: Colors.black26)],
            ),
            child: SizedBox(
              height: 100,
              width: 100,
              child: Lottie.asset(JsonAssets.connectingAnimation),
            ),
          )),
    );
  }

  Future<void> connectToDevice(
      BleProvider bleConnection, BluetoothDevice device) async {
    FlutterBluePlus.stopScan();
    if (!bleConnection.isTryingToConnect) {
      setState(() {
        //isTryToConnect = true;
        isScaning = false;
      });

      try {
        showLoadingIndicator();
        await bleConnection.connectToDevice(device);
      } catch (e) {
        Navigator.of(context).pop();
        if (e != 'already_connected') {
          debugPrint('already_connected');
          rethrow;
        }
      } finally {
        if (bleConnection.isReady) {
          Navigator.of(context).pop();
        }
        // Navigator.of(context).pop(
        //     /*MaterialPageRoute(builder: (_) {
        //   return BleTest2();
        // })*/
        //     );

        setState(() {
          isTryToConnect = false;
        });
      }
    }
  }

  _addDeviceToList(final List<ScanResult> device) {
    /* if (!scanResults.contains(device)) {
      scanResults.add(device);
    }*/
    if (scanResults.isNotEmpty) {
      scanResults.clear();
    }
    scanResults.addAll(device);
    setState(() {});
  }

  @override
  void initState() {
    scanForDevices();
    super.initState();
  }

  @override
  void dispose() {
    FlutterBluePlus.stopScan();
    scanResults.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bleConnection = Provider.of<BleProvider>(context);
    bleConnection.setBuildContext(context);
    if (bleConnection.isReady) {
      isTryToConnect = false;
      isScaning = false;
      setState(() {});
      FlutterBluePlus.stopScan();
    }
    final appbar = AppBar(
      title: Text(
        AppStrings.connection.tr(),
        style: Theme.of(context).textTheme.headlineLarge,
      ),
      actions: [
        IconButton(
          onPressed: scanForDevices,
          icon: isScaning
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: Center(
                    child: CircularProgressIndicator(),
                  ),
                )
              : Icon(
                  FontAwesomeIcons.arrowsRotate,
                  color: ColorManager.darkPrimary,
                  size: AppSize.s20,
                ),
        )
      ],
    );
    final bleProvider = Provider.of<BleProvider>(context);
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: appbar,
      body: _getContentWidget(
          context, bleProvider, (size.height - appbar.preferredSize.height)),
    );
  }

  Widget _getContentWidget(
      BuildContext context, BleProvider bleProvider, double cardHeight) {
    return SizedBox(
      height: cardHeight,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: customCard(
              context,
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppPadding.p12),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.max,
                    children: scanResults
                        .map(
                          (device) => Column(
                            children: [
                              ConnectionWidget(
                                  bleProvider: bleProvider,
                                  device: BluetoothDevice.fromId(
                                    device.device.remoteId.toString(),
                                    // localName: device.device.localName.isEmpty
                                    //     ? 'Unknown'
                                    //     : device.device.localName,
                                  ),
                                  connect: () {
                                    connectToDevice(bleProvider, device.device)
                                        .then((_) {
                                      if (bleProvider.isReady) {
                                        Navigator.of(context)
                                            .pushReplacementNamed(
                                                Routes.mainRout);
                                      }
                                    });
                                  },
                                  disconnect: () {
                                    bleProvider.disconnectFromDevice();
                                  }),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppPadding.p50,
                                  vertical: AppPadding.p4,
                                ),
                                child: Divider(
                                  color: ColorManager.dividerGrey,
                                  thickness: AppSize.s2,
                                ),
                              ),
                            ],
                          ),
                        )
                        .toList(),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            child: Column(
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppPadding.p16),
                  child: Divider(
                    color: ColorManager.dividerGrey,
                    thickness: AppSize.s2,
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      AppStrings.or.tr(),
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pushNamed(Routes.qrViewRout);
                      },
                      style: TextButton.styleFrom(elevation: 0),
                      child: Text(
                        AppStrings.connectUsingQrCode.tr(),
                        style: Theme.of(context)
                            .textTheme
                            .labelLarge!
                            .copyWith(color: Colors.blue[500]),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          )
        ],
      ),
    );
  }
}

class ConnectionWidget extends StatefulWidget {
  final BleProvider bleProvider;
  final BluetoothDevice device;
  final Function connect;
  final Function disconnect;
  final bool isConnected;
  final bool isDisconnecting;
  const ConnectionWidget(
      {required this.bleProvider,
      required this.device,
      required this.connect,
      required this.disconnect,
      this.isConnected = false,
      this.isDisconnecting = false,
      super.key});

  @override
  State<ConnectionWidget> createState() => _ConnectionWidgetState();
}

class _ConnectionWidgetState extends State<ConnectionWidget> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(
          top: AppPadding.p12, left: AppPadding.p12, right: AppPadding.p12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                CircleAvatar(
                  backgroundColor: ColorManager.primary.withOpacity(0.5),
                  child: const Icon(
                    Icons.bluetooth,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(
                  width: 15,
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 180,
                      child: Text(
                        widget.device.platformName == ''
                            ? 'Unknown'
                            : widget.device.localName,
                        overflow: TextOverflow.ellipsis,
                        maxLines: 1,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ),
                    Text(
                      widget.device.remoteId.toString(),
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ],
                )
              ],
            ),
          ),
          Center(
            child: SizedBox(
              child: ElevatedButton(
                onPressed: widget.isConnected
                    ? null
                    : () {
                        widget.connect();
                        // Navigator.of(context)
                        //     .pushReplacementNamed(Routes.mainRout);
                      },
                child: Text(
                  AppStrings.connect.tr(),
                  style: TextStyle(color: ColorManager.white),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }
}
