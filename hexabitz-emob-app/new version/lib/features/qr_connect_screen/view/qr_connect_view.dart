import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:lottie/lottie.dart';
import 'package:provider/provider.dart';
import 'package:scooter_app/core/app/settings/app_settings.dart';
import 'package:scooter_app/core/data/provider/ble_provider.dart';
import 'package:scooter_app/features/resources/assets_manager.dart';
import 'package:scooter_app/features/resources/routes_manager.dart';
import 'package:scooter_app/features/resources/values_manager.dart';

class QrConnectScreen extends StatefulWidget {
  const QrConnectScreen({super.key});

  @override
  State<QrConnectScreen> createState() => _QrConnectScreenState();
}

class _QrConnectScreenState extends State<QrConnectScreen> {
  bool isConnectingToOta = false;
  bool isAutoConnecting = true;
  bool isDisconnecting = false;
  bool isScanning = false;

  // final FlutterBluePlus flutterBlue = FlutterBluePlus.instance;

  final List<BluetoothDevice> scanResults = [];

  @override
  Widget build(BuildContext context) {
    final bleConnection = Provider.of<BleProvider>(context);
    return WillPopScope(
      onWillPop: () {
        //trigger leaving and use own data
        Navigator.of(context).pushReplacementNamed(Routes.qrViewRout);
        //we need to return a future
        return Future.value(false);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            'Qr connection',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          leading: IconButton(
            onPressed: () {
              // widget.screenClosed();
              Navigator.of(context).pushReplacementNamed(Routes.qrViewRout);
            },
            icon: const Icon(
              Icons.arrow_back_outlined,
            ),
          ),
        ),
        body: Padding(
          padding: const EdgeInsets.all(8.0),
          child: SizedBox(
            child: DecoratedBox(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.all(Radius.circular(AppSize.s20)),
              ),
              child: Center(child: connectionWidget(bleConnection)),
            ),
          ),
        ),
      ),
    );
  }

  void showFailDialog(
      BleProvider bleConnection, BluetoothDevice device, Function retry) {
    showDialog(
      barrierDismissible: true,
      context: context,
      builder: (context) => Dialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          elevation: AppSize.s1_5,
          backgroundColor: Colors.transparent,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.rectangle,
              borderRadius: BorderRadius.circular(15),
              boxShadow: const [BoxShadow(color: Colors.black26)],
            ),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SizedBox(
                    height: 50,
                    width: 50,
                    child: Lottie.asset(JsonAssets.failed),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'Connecting failed...',
                        style: TextStyle(
                            fontSize: 16.0, fontWeight: FontWeight.w500),
                      ),
                      TextButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                            retry(bleConnection, device);
                          },
                          child: const Text('Try again'))
                    ],
                  ),
                ],
              ),
            ),
          )),
    );
  }

  void disconnectFromOta(BleProvider ble) async {
    setState(() {
      isDisconnecting = true;
    });
    try {
      await ble.disconnectFromDevice().then((value) {
        setState(() {
          isDisconnecting = false;
        });
      });
    } catch (e) {
      setState(() {
        isDisconnecting = false;
      });
    }
  }

  Widget connectionWidget(BleProvider ble) {
    if (isScanning) {
      return const ScanningWidget();
    } else {
      if (scanResults.isNotEmpty) {
        if (isAutoConnecting) {
          isAutoConnecting = false;
          Future.delayed(const Duration(milliseconds: 200)).then((value) {
            connectToOta(ble, scanResults.first);
          });
        }
        return ConnectionWidget(
          bleConnection: ble,
          device: scanResults.first,
          connect: connectToOta,
          disconnect: disconnectFromOta,
          isConnected: ble.isReady,
          isDisconnecting: isDisconnecting,
        );
      } else {
        return NotFoundWidget(scanForOta);
      }
    }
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

  connectToOta(BleProvider bleConnection, BluetoothDevice device) async {
    showLoadingIndicator();
    try {
      setState(() {
        isConnectingToOta = true;
      });
      await bleConnection.connectToDevice(device, isOta: true);
    } catch (e) {
      if (kDebugMode) {
        print('----------------------------error $e');
      }
      Navigator.of(context).pop();
      showFailDialog(bleConnection, device, connectToOta);
      setState(() {
        isConnectingToOta = false;
        isAutoConnecting = false;
      });
    } finally {
      if (kDebugMode) {
        print('--------------------------finally');
      }
      if (bleConnection.isReady) {
        Navigator.of(context).pop();
        Navigator.of(context).pushNamedAndRemoveUntil(
            Routes.mainRout,
                (Route<dynamic> route) => false);
     //   Navigator.of(context).pushReplacementNamed(Routes.mainRout);
      }
      isConnectingToOta = false;
      isAutoConnecting = false;
    }
  }

  void scanForOta() async {
    await FlutterBluePlus.stopScan();
    scanResults.clear();
    setState(() {
      isScanning = true;
    });
    FlutterBluePlus.startScan().timeout(
      const Duration(seconds: 10),
      onTimeout: () async {
        //await flutterBlue.stopScan();
        if (kDebugMode) {
          print(scanResults);
        }
        setState(() {
          isScanning = false;
        });
      },
    );
    FlutterBluePlus.scanResults.listen((results) async {
      for (var result in results) {
        if (result.device.remoteId.str.toString() ==
                AppSettings
                    .mac /*||
          result.device.name == widget.qrObject.scooterName*/
            ) {
          scanResults.add(result.device);
          if (kDebugMode) {
            print(scanResults);
          }
          await FlutterBluePlus.stopScan();
          setState(() {
            isScanning = false;
          });
        }
      }
    });
  }
}

class ScanningWidget extends StatelessWidget {
  const ScanningWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        SizedBox(
          height: 60,
          width: 60,
          child: Lottie.asset(JsonAssets.scaning),
        ),
        const SizedBox(
          height: 20,
        ),
        const Text(
          'Scaning for blutooth device ...',
          style: TextStyle(fontSize: 16.0, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}

class NotFoundWidget extends StatelessWidget {
  final Function retry;

  const NotFoundWidget(this.retry, {super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        SizedBox(
          height: 60,
          width: 60,
          child: Lottie.asset(JsonAssets.warning),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'Bluetooth device not found...',
              style: TextStyle(fontSize: 16.0, fontWeight: FontWeight.w500),
            ),
            TextButton(
                onPressed: () {
                  retry();
                },
                child: const Text('Try again'))
          ],
        ),
      ],
    );
  }
}

class ConnectionWidget extends StatefulWidget {
  final BleProvider bleConnection;
  final BluetoothDevice device;
  final Function connect;
  final Function disconnect;
  final bool isConnected;
  final bool isDisconnecting;

  const ConnectionWidget(
      {required this.bleConnection,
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              backgroundColor: const Color(0xff5e81f4).withOpacity(0.5),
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
                Text(
                  widget.device.localName == ''
                      ? 'Unknown'
                      : widget.device.localName,
                  style: const TextStyle(
                      fontSize: 16,
                      color: Color.fromRGBO(45, 62, 95, 1),
                      fontWeight: FontWeight.w500),
                ),
                Text(
                  widget.device.remoteId.toString(),
                  style: const TextStyle(
                      color: Color.fromRGBO(45, 62, 95, 1),
                      fontWeight: FontWeight.w300),
                ),
              ],
            )
          ],
        ),
        Center(
          child: SizedBox(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: widget.isConnected
                      ? null
                      : () {
                          widget.connect(widget.bleConnection, widget.device);
                        },
                  child: const Text('Connect'),
                ),
                const SizedBox(
                  width: 5,
                ),
                ElevatedButton(
                  onPressed: !widget.isConnected
                      ? null
                      : () {
                          widget.disconnect(widget.bleConnection);
                        },
                  child: const Text('Disconnect'),
                ),
              ],
            ),
          ),
        )
      ],
    );
  }
}
