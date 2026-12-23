import 'dart:async';
import 'dart:convert';

import 'dart:typed_data';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:intl/intl.dart';

class BleProvider with ChangeNotifier {

  //commands
  static int writePowerOff=101;
  static int writeRestart=100;
  static int writeLock=98;
  static int writeActivate=102;
  static int writeUnLock=99;
  static int normalMode=78;
  static int ecoMode=69;
  static int sportMode=83;
  static int writeLight=104;

  BuildContext ctx;
  BleProvider({required this.ctx});
  //scooter
  final String SERVICE_UUID = "f9db461d-cc63-45ed-b796-c4ec40818990";
  final String CHARACTERISTIC_WRITE_DATA_UUID =
      "b8a76511-6950-46c6-99a7-24729ce5a2e2";
  final String CHARACTERISTIC_READ_DATA_UUID =
      "972290f3-e0f6-4a44-8ace-e554f7392479";

  //messages
  String errorConnectionText = "Connection failed";
  String connectedSuccessfullyText = "Connected Successfully";
  String disconnectedText = "Disconnected";
  String connectingText = "Connecting";

  // final String SERVICE_OTA_UUDI = "d6f1d96d-594c-4c53-b1c6-144a1dfde6d8";
  // final String CHARACTERISTIC_OTA_DATA_UUDI =
  //     "23408888-1f40-4cd8-9b89-ca8d45f8a5b0"; //read
  // final String CHARACTERISTIC_OTA_CONTROL_UUDI =
  //     "7ad671aa-21c0-46a4-b722-270e3ae3d830";

  BluetoothCharacteristic? writeCharacteristic, readCharacteristic;
  StreamSubscription<List<int>>? readStreamSubscription;
  final StreamController _inputStreamController =
      StreamController<List<num>>.broadcast();
  Sink get inputtState => _inputStreamController.sink;
  Stream<List<num>> get outputState =>
      _inputStreamController.stream.map((data) => data);

  late BluetoothDevice bleDevice;
  int lastConnectedindex = 0;
  String displayDeviceName = 'No Device';
  String currentDeviceName = 'No Device';
  String currentFirmwareVresion = 'No Device';
  bool isReadingAuto = false;
  bool returnToAuto = false;
  bool isWriting = false;
  bool isRecivingOta = false;
  bool isReady = false;
  bool isReadyToUpdate = false;
  bool isInUpdateMode = false;
  bool isUpdateing = false;
  bool isTryingToConnect = false;
  bool getReadingsAutomatically = false;
  int interval = 10;
  StreamSubscription<List<int>>? sub;
  var flutterBlue = FlutterBluePlus.instance;
  late StreamSubscription _bleState;
  List<int> message = [];
  BluetoothConnectionState _bluetoothDeviceState =
      BluetoothConnectionState.disconnecting;

  setBuildContext(BuildContext context) {
    ctx = context;
  }

  setDeviceName(String dName, String cName) {
    displayDeviceName = dName;
    currentDeviceName = cName;
    notifyListeners();
  }

  //to connect with bracelet using BLE
  Future<void> connectToDevice(
    BluetoothDevice device, {
    bool isOta = false,
    bool isReadingConnection = false,
    int timeoutDuration = 20,
  }) async {
    isTryingToConnect = true;
    //Determine the maximum time needed to connect so that he doesn't keep trying to connect forever
    try {
      await device.connect().timeout(Duration(seconds: timeoutDuration),
          onTimeout: () {
        print('timeout');
        //showMessage(errorConnectionText, ctx);
        isTryingToConnect = false;
        //if (isOta) {
        if (!getReadingsAutomatically) {
          throw Exception();
        }
        //}
        //disconnectFromDevice(ctx);
        return;
      });
    } catch (e) {
      print(e);
      disconnectFromDevice();
    }

    if (isTryingToConnect) {
      bleDevice = device;
      _bleState = device.connectionState.listen((event) async {
        if (event == BluetoothConnectionState.connecting) {
          debugPrint('----------------------------connecting');
        }
        if (event == BluetoothConnectionState.connected) {
          //showMessage(connectedSuccessfullyText, ctx);
        }
        if (event == BluetoothConnectionState.disconnected) {
          //showMessage(disconnectedText, ctx);
          disconnectFromDevice();
        }
        _bluetoothDeviceState = event;
      });
      //await bleDevice.requestMtu(512);
      await discoverServices(isReadingConnection);
    }
  }

  Future<void> disconnectFromDevice() async {
    // if (isReady) {
    //   if (Platform.isAndroid) {
    //     await bleDevice.clearGattCache();
    //   }
    // }
    displayDeviceName = 'No Device';
    //currentFirmwareVresion = 'No Device';
    readCharacteristic = null;
    writeCharacteristic = null;
    if (sub != null) {
      sub!.cancel();
    }
    if(readStreamSubscription !=null) {
      readStreamSubscription!.cancel();
    }
    _bleState.cancel();

    isReady = false;
    isTryingToConnect = false;
    await bleDevice.disconnect();
    //showMessage(disconnectedText, ctx);
    notifyListeners();
  }

  Future<void> writeData(List<int> data) async {
    if (!isReady) {
      if (sub != null) {
        sub!.cancel();
      }
      return;
    }
    try {
      await writeCharacteristic!.write(data, withoutResponse: false);
     // print("{{{{{{{{{{{{$data}}}}}}}}}}}");
    } catch (e) {
      //   showToast(errorConnectionText);
    }
  }

  _receiveMessage() async {

    readStreamSubscription = readCharacteristic!.lastValueStream.listen((value) {
      //print('length:${value.length}');
      //print(value);
      if (value.isNotEmpty) {
        _handleMessage(value);
      }
      //for process message structure
      // for more information see the attached file (BLE messages)
    });
  }

  void _handleMessage(List<int> range) {
    //  print(range);
    message.addAll(range.toList());
    //print(' RX Message:${range}');
    while (message.length >= 220) {
      print(' Total Message (${message.length}):${message}');
      if (message[0] == 97 && //error code 16bit
              message[3] == 98 && //batt percentage 16bit
              message[6] == 99 && //actual mil 16bit
              message[9] == 100 && //pred mil 16bit
              message[12] == 101 && //current speed 32bit
              message[17] == 102 && //total rid mil 32bit
              message[22] == 103 && //total run tim 32bit
              message[27] == 104 && //total rid tim 32bit
              message[32] == 105 && //body temp 32bit
              message[37] == 106 && //mos temp 32bit
              message[42] == 107 && //driver volt 32bit
              message[47] == 108 && //motor current 32bit
              message[52] == 109 && //avg speed 32bit
              message[57] == 110 && //lock state 8bit
              message[59] == 111 && //speed limit 32bit
              message[64] == 112 && //full speed 32bit
              message[69] == 113 && //scooter power 16bit
              message[72] == 114 && //rid mil 16bit
              message[75] == 115 && //roll(x) 32bit
              message[80] == 116 && //pitch(y) 32bit
              message[85] == 117 && //rid tim 16bit
              message[88] == 118 && //run tim 16bit
              message[91] == 119 && //batt capacity 16bit
              message[94] == 120 && //total batt capacity 16bit
              message[97] == 121 && //batt design voltage 32bit
              message[102] == 122 && //batt cycle times 16bit
              message[105] == 65 && //batt charge times 16bit
              message[108] == 66 && //batt charge cap 32bit
              message[113] == 67 && //batt over dischrge times 8bit
              message[115] == 68 && //batt overflowing times 8bit
              message[117] == 69 && //batt remaining capacity 16bit
              message[120] == 70 && //batt remaining capacity percentage 16bit
              message[123] == 71 && //batt current 32bit
              message[128] == 72 && //batt volt 32bit
              message[133] == 73 && //batt temp S1 32bit
              message[138] == 74 && //batt temp S2 32bit
              message[143] == 75 && //batt cap culo 16bit
              message[146] == 76 && //batt cap vol 16bit
              message[149] == 77 && //batt health 16bit
              message[152] == 78 && //batt core volt1 32bit
              message[157] == 79 && //batt core volt2 32bit
              message[162] == 80 && //batt core volt3 32bit
              message[167] == 81 && //batt core volt4 32bit
              message[172] == 82 && //batt core volt5 32bit
              message[177] == 83 && //batt core volt6 32bit
              message[182] == 84 && //batt core volt7 32bit
              message[187] == 85 && //batt core volt8 32bit
              message[192] == 86 && //batt core volt9 32bit
              message[197] == 87 &&//batt core volt10 32bit
              message[202] == 88 && //Break
              message[204] == 89 &&   //Mode (normal = 0 , eco = 1 , sport = 2)
              message[206] == 90 &&  //batteryCalcDraCap
              message[211] == 91    // light (1: on, 2: off)
          ) {
        _getMessages(message.getRange(0, 220).toList());
        message.removeRange(0, 220);
      } else {
        // print(message.length);
        // print("<<<<<<<<<<<<<<<<<<<<<ERORR>>>>>>>>>>>>>>>>>>>>>");

        if (message.first == 97) {
          // print("<<<<<<<<<<<<<<<<<<<<<Start error>>>>>>>>>>>>>>>>>>>>>");
          message.removeAt(0);
          // print("<<<<<<<<<<<<<<<<<<<<<remove start $message>>>>>>>>>>>>>>>>>>>>>");
        }
        while (message.first != 97) {
          //print("<<<<<<<<<<<<<<<<<<<<<loop>>>>>>>>>>>>>>>>>>>>>");
          //  print(' Total Message:${message}');
          //   print("XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX");
          message.removeAt(0);
          if (message.isEmpty) {
            // print("<<<<<<<<<<<<<<<<<<<<<end loop>>>>>>>>>>>>>>>>>>>>>");

            break;
          }
        }
      }
    }
    //  print(range);
  }

  _getMessages(List<int> message) {
    var errorCode = _getInt16Value(message.getRange(1, 3).toList());//0
    var battPercentage = _getInt16Value(message.getRange(4, 6).toList());//1
    var actualMil = _getInt16Value(message.getRange(7, 9).toList());//2
    var predMil = _getInt16Value(message.getRange(10, 12).toList());//3
    var currentSpeed = _getDoubleValue(message.getRange(13, 17).toList());//4
    var totalRidMil = _getInt32Value(message.getRange(18, 22).toList());//5
    var totalRunTim = _getInt32Value(message.getRange(23, 27).toList());//6
    var totalRidTim = _getInt32Value(message.getRange(28, 32).toList());//7
    var bodyTemp = _getDoubleValue(message.getRange(33, 37).toList());//8
    var mosTemp = _getDoubleValue(message.getRange(38, 42).toList());//9
    var driverVolt = _getDoubleValue(message.getRange(43, 47).toList());//10
    var motorCurrent = _getDoubleValue(message.getRange(48, 52).toList());//11
    var avgSpeed = _getDoubleValue(message.getRange(53, 57).toList());//12
    var lockState = _getInt8Value(message.getRange(58, 59).toList());//13
    var speedLimit = _getDoubleValue(message.getRange(60, 64).toList());//14
    var fullSpeed = _getDoubleValue(message.getRange(65, 69).toList());//15
    var scooterPower = _getInt16Value(message.getRange(70, 72).toList());//16
    var ridMil = _getInt16Value(message.getRange(73, 75).toList());//17
    var roll = _getDoubleValue(message.getRange(76, 80).toList());//18
    var pitch = _getDoubleValue(message.getRange(81, 85).toList());//19
    var ridTim = _getInt16Value(message.getRange(86, 88).toList());//20
    var runTim = _getInt16Value(message.getRange(89, 91).toList());//21
    var battCapacity = _getInt16Value(message.getRange(92, 94).toList());//22
    var totalBattCapacity = _getInt16Value(message.getRange(95, 97).toList());//23
    var battDesignVoltage = _getDoubleValue(message.getRange(98, 102).toList());//24
    var battCycleTimes = _getInt16Value(message.getRange(103, 105).toList());//25
    var battChargeTimes = _getInt16Value(message.getRange(106, 108).toList());//26
    var battChargeCap = _getInt32Value(message.getRange(109, 113).toList());//27
    var battOverDischrgeTimes =
        _getInt8Value(message.getRange(114, 115).toList());//28
    var battOverflowingTimes =
        _getInt8Value(message.getRange(116, 117).toList());//29
    var battRemainingCapacity =
        _getInt16Value(message.getRange(118, 120).toList());//30
    var battRemainingCapacityPercentage =
        _getInt16Value(message.getRange(121, 123).toList());//31
    var battCurrent = _getDoubleValue(message.getRange(124, 128).toList());//32
    var battVolt = _getDoubleValue(message.getRange(129, 133).toList());//33
    var battTempS1 = _getDoubleValue(message.getRange(134, 138).toList());//34
    var battTempS2 = _getDoubleValue(message.getRange(139, 143).toList());//35
    var battCapCulo = _getInt16Value(message.getRange(144, 146).toList());//36
    var battCapVol = _getInt16Value(message.getRange(147, 149).toList());//37
    var battHealth = _getInt16Value(message.getRange(150, 152).toList());//38
    var battCoreVolt1 = _getDoubleValue(message.getRange(153, 157).toList());//39
    var battCoreVolt2 = _getDoubleValue(message.getRange(158, 162).toList());//40
    var battCoreVolt3 = _getDoubleValue(message.getRange(163, 167).toList());//41
    var battCoreVolt4 = _getDoubleValue(message.getRange(168, 172).toList());//42
    var battCoreVolt5 = _getDoubleValue(message.getRange(173, 177).toList());//43
    var battCoreVolt6 = _getDoubleValue(message.getRange(178, 182).toList());//44
    var battCoreVolt7 = _getDoubleValue(message.getRange(183, 187).toList());//45
    var battCoreVolt8 = _getDoubleValue(message.getRange(188, 192).toList());//46
    var battCoreVolt9 = _getDoubleValue(message.getRange(193, 197).toList());//47
    var battCoreVolt10 = _getDoubleValue(message.getRange(198, 202).toList());//48
    // break 49
    //mode 50
    var batteryCalcDraCap = _getDoubleValue(message.getRange(207, 211).toList());//51
    //light 52
    //+++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++++//
    inputtState.add([
      errorCode,     //0
      battPercentage,//1
      actualMil,     //2
      predMil,//3
      currentSpeed,//4
      totalRidMil,//5
      totalRunTim,//6
      totalRidTim,//7
      bodyTemp,//8
      mosTemp,//9
      driverVolt,//10
      motorCurrent,//11
      avgSpeed,//12
      lockState,//13
      speedLimit,//14
      fullSpeed,//15
      scooterPower,//16
      ridMil,//17
      roll,//18
      pitch,//19
      runTim,//20
      ridTim,//21
      battCapacity,//22
      totalBattCapacity,//23
      battDesignVoltage,//24
      battCycleTimes,//25
      battChargeTimes,//26
      battChargeCap,//27
      battOverDischrgeTimes,//28
      battOverflowingTimes,//29
      battRemainingCapacity,//30
      battRemainingCapacityPercentage,//31
      battCurrent,//32
      battVolt,//33
      battTempS1,//34
      battTempS2,//35
      battCapCulo,//36
      battCapVol,//37
      battHealth,//38
      battCoreVolt1,//39
      battCoreVolt2,//40
      battCoreVolt3,//41
      battCoreVolt4,//42
      battCoreVolt5,//43
      battCoreVolt6,//44
      battCoreVolt7,//45
      battCoreVolt8,//46
      battCoreVolt9,//47
      battCoreVolt10,//48
      message[203],//49
      message[205],//50
      batteryCalcDraCap,//51
      message[207],///52//wrong: not found
      message[212],//53
    ]);

    print('error Code: $errorCode,');
    print('batt Percentage: $battPercentage,');
    print('actual Mil: $actualMil,');
    print('pred Mil: $predMil,');
    print('current Speed: $currentSpeed,');
    print('total Rid Mil: $totalRidMil,');
    print('total Run Tim: $totalRunTim,');
    print('total Rid Tim: $totalRidTim,');
    print('rid Mil: $ridMil,');
    print('rid Tim: $ridTim,');
    print('run Tim: $runTim,');
    print('body Temp: $bodyTemp,');
    print('mos Temp: $mosTemp,');
    print('driver Volt: $driverVolt,');
    print('motor Current: $motorCurrent,');
    print('avg Speed: $avgSpeed,');
    print('lock State: $lockState,');
    print('speed Limit: $speedLimit,');
    print('full Speed: $fullSpeed,');
    print('scooter Power: $scooterPower,');
    print('roll: $roll,');
    print('pitch: $pitch,');
    print('batt Capacity: $battCapacity,');
    print('total Batt Capacity: $totalBattCapacity,');
    print('batt Design Voltage: $battDesignVoltage,');
    print('batt Cycle Times: $battCycleTimes,');
    print('batt charge Times: $battChargeTimes,');
    print('batt Charge Cap: $battChargeCap,');
    print('batt Over Dischrge Times: $battOverDischrgeTimes');
    print('batt Over flowing Times: $battOverflowingTimes,');
    print('batt Remaining Capacity: $battRemainingCapacity');
    print(
        'batt Remaining Capacity Percentage: $battRemainingCapacityPercentage');
    print('batt Current: $battCurrent,');
    print('batt Volt: $battVolt,');
    print('batt Temp S1: $battTempS1,');
    print('batt Temp S2: $battTempS2,');
    print('batt Cap Culo: $battCapCulo,');
    print('batt Cap Vol: $battCapVol,');
    print('batt Health: $battHealth,');
    print('batt Core Volt 1: $battCoreVolt1,');
    print('batt Core Volt 2: $battCoreVolt2,');
    print('batt Core Volt 3: $battCoreVolt3,');
    print('batt Core Volt 4: $battCoreVolt4,');
    print('batt Core Volt 5: $battCoreVolt5,');
    print('batt Core Volt 6: $battCoreVolt6,');
    print('batt Core Volt 7: $battCoreVolt7,');
    print('batt Core Volt 8: $battCoreVolt8,');
    print('batt Core Volt 9: $battCoreVolt9,');
    print('batt Core Volt 10: $battCoreVolt10');
    print('break: ${message[203]}');
    print('mode: ${message[205]}');
    print('battery Calculated Drain Capacity: ${batteryCalcDraCap}');
    print('light: ${message[212]}');
  }

  double _getDoubleValue(List<int> values) {
    if (values.length == 4) {
      final bytes = Uint8List.fromList(values);
      final byteData = ByteData.sublistView(bytes);
      double value = byteData.getFloat32(0, Endian.little);
      return value;
    }
    return 0.0;
  }

  int _getInt32Value(List<int> values) {
    if (values.length == 4) {
      final bytes = Uint8List.fromList(values);
      final byteData = ByteData.sublistView(bytes);
      int value = byteData.getInt32(0, Endian.little);
      return value;
    }
    return 0;
  }

  int _getInt16Value(List<int> values) {
    if (values.length == 2) {
      final bytes = Uint8List.fromList(values);
      final byteData = ByteData.sublistView(bytes);
      int value = byteData.getInt16(0, Endian.little);
      return value;
    }
    return 0;
  }

  int _getInt8Value(List<int> values) {
    if (values.length == 1) {
      final bytes = Uint8List.fromList(values);
      final byteData = ByteData.sublistView(bytes);
      int value = byteData.getInt8(0);
      return value;
    }
    return 0;
  }

  Future<double> receiveMessage(BluetoothCharacteristic characteristic,
      {String key = ''}) async {
    message = [];
    message = await characteristic.read();
    final data = message;
    final bytes = Uint8List.fromList(data);
    final byteData = ByteData.sublistView(bytes);
    double value = byteData.getFloat32(0, Endian.little);
   // print('>>>>>>>>>>>>>>>>>>$key$value<<<<<<<<<<<<<<<<<<<');
    return value;
  }

  // Future<void> receiveAllMessages(
  //   WheelSensorModel device, {
  //   bool emergencyMode = false,
  //   bool autoMode = false,
  //   bool reconnect = true,
  // }) async {
  //   if (emergencyMode) {
  //     print('--------------------------------------------emergency read');
  //   } else if (autoMode) {
  //     print('--------------------------------------------Automatic read');
  //   }
  //   var readingDone = false;
  //   var reading = WheelSensorReadingModel(
  //       wheelSensorId: device.id,
  //       s1: const SensorReadingModel(
  //           temperature: 0, pressure: 0, acceleration: 0),
  //       s2: const SensorReadingModel(
  //           temperature: 0, pressure: 0, acceleration: 0),
  //       batteryVoltag: 0,
  //       time: DateTime.now().toString());
  //   if (isReady &&
  //       ((device.displayName == displayDeviceName) &&
  //           (device.deviceName == currentDeviceName))) {
  //     var s1Acc = await receiveMessage(readSensor1AccelerationCharacteristic!,
  //         key: '1_Acc:');
  //     var s1Press = await receiveMessage(readSensor1PressureCharacteristic!,
  //         key: '1_Press:');
  //     var s1Temp = await receiveMessage(readSensor1TemperatureCharacteristic!,
  //         key: '1_Temp:');
  //     var s2Acc = await receiveMessage(readSensor2AccelerationCharacteristic!,
  //         key: '2_Acc:');
  //     var s2Press = await receiveMessage(readSensor2PressureCharacteristic!,
  //         key: '2_Press:');
  //     var s2Temp = await receiveMessage(readSensor2TemperatureCharacteristic!,
  //         key: '2_Temp:');
  //     var bV =
  //         await receiveMessage(readBatteryVoltageCharacteristic!, key: 'BV:');
  //     readingDone = true;
  //     DateTime now = DateTime.now();
  //     String formattedTime = DateFormat.Hms().format(now);
  //     reading = WheelSensorReadingModel(
  //         wheelSensorId: bleDevice.id.toString(),
  //         s1: SensorReadingModel(
  //             temperature: double.parse(s1Temp.toStringAsFixed(2)),
  //             pressure: double.parse(s1Press.toStringAsFixed(2)),
  //             acceleration: double.parse(s1Acc.toStringAsFixed(2))),
  //         s2: SensorReadingModel(
  //             temperature: double.parse(s2Temp.toStringAsFixed(2)),
  //             pressure: double.parse(s2Press.toStringAsFixed(2)),
  //             acceleration: double.parse(s2Acc.toStringAsFixed(2))),
  //         batteryVoltag: double.parse(bV.toStringAsFixed(2)),
  //         time: formattedTime);
  //     if (autoMode) {
  //       // autoPaired.keys
  //       //     .toList()
  //       //     .indexWhere((sensor) => sensor.device!.id == bleDevice.id);
  //       autoPaired[device] = true;
  //     }
  //   } else {
  //     showMessage(connectingText, ctx);
  //     if (reconnect) {
  //       if (autoMode) {
  //         await connectToDevice(device.device!,
  //             isReadingConnection: true, timeoutDuration: 2);
  //       } else {
  //         await connectToDevice(device.device!, isReadingConnection: true);
  //       }

  //       reading = await receiveAllMessages(device,
  //           emergencyMode: emergencyMode, autoMode: autoMode, reconnect: false);
  //     }
  //   }
  //   if (readingDone) {
  //     sensorsReadingsData.add(reading);
  //   }
  //   return reading;
  // }
  //}

  Future<void> discoverServices(bool readingConnection) async {
    List<BluetoothService> services = await bleDevice.discoverServices();
    for (var service in services) {
      if (service.uuid.toString() == SERVICE_UUID) {
        for (var characteristic in service.characteristics) {
          if (characteristic.uuid.toString() == CHARACTERISTIC_READ_DATA_UUID) {
            readCharacteristic = characteristic;
            await readCharacteristic!.setNotifyValue(true);
          }
          if (characteristic.uuid.toString() ==
              CHARACTERISTIC_WRITE_DATA_UUID) {
            writeCharacteristic = characteristic;
          }
        }
      }
    }

    if (readCharacteristic != null && writeCharacteristic != null) {
      isReady = true;
      isTryingToConnect = false;
      //await bleDevice.requestMtu(102);

      _receiveMessage();
      // bool isPaired = false;
      // if (!readingConnection) {
      //   await writeData([5]).then((value) async {
      //     await Future.delayed(Duration(milliseconds: 500));
      //     isPaired = await receiveVersionMessage();
      //   });
      // }

      notifyListeners();
      await Future.delayed(const Duration(milliseconds: 100));
      writeData([writeActivate]);
    } else {
      disconnectFromDevice();
    }
  }

  //for convert int to ASCII
  String _dataParser(List<int> dataFromDevice) {
    return utf8.decode(dataFromDevice);
  }
}
