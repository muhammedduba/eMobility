import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:provider/provider.dart';
import 'package:rxdart/rxdart.dart';
import 'package:scooter_app/core/data/provider/ble_provider.dart';

class SettingsViewModel with SettingsViewModelInputs, SettingsViewModelOutputs {
  final StreamController _areAllValidStreamController = BehaviorSubject<void>();

  final StreamController _speedStreamController = BehaviorSubject<void>();
  final StreamController _dateStreamController = BehaviorSubject<List<num>>();
  final StreamController _modeStreamController = BehaviorSubject<int>();
  late final BleProvider bleProvider ;

  List<num> data=[];

  int _mode = -1;
  int _modeTem = -1;

  int _speed = 0;
  int _speedTem = 0;

  //functions

  void dispose() {
    _areAllValidStreamController.close();
    _speedStreamController.close();
    _dateStreamController.close();
    _modeStreamController.close();
  }

  void start(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      bleProvider = Provider.of<BleProvider>(context,listen: false);
      _startGetData();
    });

  }

  _startGetData( ) {
    bleProvider.outputState.listen((inputData) {
      if(data.isEmpty){
        data.add(inputData[14].toInt()); //Speed limit
        data.add(inputData[50]); // Mode
        inputDataFromScooter.add(data.toList());
        inputMode.add(inputData[50]);
        _mode = _modeTem= inputData[50] as int;
        _speed =  _speedTem =  inputData[14].toInt();
        inputLimitedSpeed.add(null);
      }else{
        if(data[0] != inputData[14] || data[1] != inputData[50]){

          data.clear();
          data.add(inputData[14].toInt()); //Speed limit
          data.add(inputData[50]); // Mode
          //inputDataFromScooter.add(data.toList());
          // inputDataFromScooter.add(data.toList());
          // inputMode.add(inputData[50]);
          // _mode = _modeTem= inputData[50] as int;
          // _speed =  _speedTem =  inputData[14].toInt();
          // inputLimitedSpeed.add(null);
        }
      }
    });
  }


  @override
  Sink get inputAreAllInputsValid => _areAllValidStreamController.sink;


  @override
  Sink get inputLimitedSpeed => _speedStreamController.sink;

  @override
  Sink get inputDataFromScooter => _dateStreamController.sink;

  @override
  Sink get inputMode => _modeStreamController.sink;

  //input

  @override
  save() async {
    _speed=_speedTem;
    _mode=_modeTem;
    inputAreAllInputsValid.add(null);
    //print("speed: $_speed");
    //print("mode: $_mode");
    bleProvider.writeData([_getMode(_mode)]);
    await Future.delayed(const Duration(milliseconds: 100));
    bleProvider.writeData([_speed]);
  }

  @override
  setLimitSpeed(int speed) {
    _speedTem = speed;
    inputAreAllInputsValid.add(null);
  }

  @override
  setMode(int mode) {
    _modeTem = mode;
    inputMode.add(mode);
    inputLimitedSpeed.add(null);
    inputAreAllInputsValid.add(null);
  }

  //output

  @override
  Stream<bool> get outAreAllInputsValid =>
      _areAllValidStreamController.stream.map((_) => _areAllInputValid());

  @override
  Stream<bool> get outLimitSpeedShouldWork =>
      _speedStreamController.stream.map((_) => _limitSpeedShouldWork());


  @override
  Stream<List<num>> get outData => _dateStreamController.stream.map((data) => data);

  @override
  Stream<int> get outMode => _modeStreamController.stream.map((mode) {
    return mode;
  });

  _areAllInputValid() {
    if (_mode != _modeTem || _speed != _speedTem) {
      return true;
    } else {
      return false;
    }
  }
  _limitSpeedShouldWork(){
    if(_modeTem==1) {
      return false;
    }
    return true;
  }

 int _getMode(int mode){
    switch (mode) {
      case 0 : return BleProvider.normalMode;
      case 1 : return BleProvider.ecoMode;
      case 2 : return BleProvider.sportMode;
      default:  return BleProvider.normalMode;

    }
  }
}

abstract class SettingsViewModelInputs {
  setLimitSpeed(int speed);

  setMode(int mode);

  save();

  Sink get inputAreAllInputsValid;

  Sink get inputDataFromScooter;

  Sink get inputLimitedSpeed;

  Sink get inputMode;
}

abstract class SettingsViewModelOutputs {
  Stream<bool> get outAreAllInputsValid;

  Stream<bool> get outLimitSpeedShouldWork;

  Stream<int> get outMode;

  Stream<List<num>> get outData;
}
