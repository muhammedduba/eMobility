import 'dart:typed_data';

/// The 220-byte telemetry frame the scooter controller notifies over BLE.
///
/// Layout is kept byte-for-byte compatible with the original Hexabitz
/// scooter firmware: every field is preceded by a one-byte tag, multi-byte
/// values are little endian. Total payload is 213 bytes, padded to 220.
class ScooterFrame {
  ScooterFrame({
    this.errorCode = 0,
    this.batteryPercentage = 0,
    this.actualMileage = 0,
    this.predictedMileage = 0,
    this.currentSpeed = 0,
    this.totalRideMileage = 0,
    this.totalRunTime = 0,
    this.totalRideTime = 0,
    this.bodyTemp = 0,
    this.mosTemp = 0,
    this.driverVolt = 0,
    this.motorCurrent = 0,
    this.avgSpeed = 0,
    this.lockState = lockLocked,
    this.speedLimit = 0,
    this.fullSpeed = 0,
    this.scooterPower = 0,
    this.rideMileage = 0,
    this.roll = 0,
    this.pitch = 0,
    this.rideTime = 0,
    this.runTime = 0,
    this.batteryCapacity = 0,
    this.totalBatteryCapacity = 0,
    this.batteryDesignVoltage = 0,
    this.batteryCycleTimes = 0,
    this.batteryChargeTimes = 0,
    this.batteryChargeCapacity = 0,
    this.overDischargeTimes = 0,
    this.overflowingTimes = 0,
    this.remainingCapacity = 0,
    this.remainingCapacityPercentage = 0,
    this.batteryCurrent = 0,
    this.batteryVolt = 0,
    this.batteryTempS1 = 0,
    this.batteryTempS2 = 0,
    this.capacityCoulomb = 0,
    this.capacityVoltage = 0,
    this.batteryHealth = 0,
    List<double>? cellVolts,
    this.brake = 0,
    this.mode = modeNormal,
    this.calculatedDrainCapacity = 0,
    this.light = 0,
  }) : cellVolts = cellVolts ?? List<double>.filled(10, 0);

  static const int lockLocked = 0;
  static const int lockUnlocked = 1;

  static const int modeNormal = 0;
  static const int modeEco = 1;
  static const int modeSport = 2;

  int errorCode;
  int batteryPercentage;

  /// Metres ridden on the current charge.
  int actualMileage;

  /// Predicted range left, in metres.
  int predictedMileage;

  /// km/h
  double currentSpeed;

  /// Metres, lifetime.
  int totalRideMileage;

  /// Seconds, lifetime powered.
  int totalRunTime;

  /// Seconds, lifetime riding.
  int totalRideTime;
  double bodyTemp;
  double mosTemp;
  double driverVolt;
  double motorCurrent;
  double avgSpeed;
  int lockState;
  double speedLimit;
  double fullSpeed;

  /// Watts.
  int scooterPower;

  /// Metres, this ride.
  int rideMileage;
  double roll;
  double pitch;

  /// Seconds, this ride.
  int rideTime;

  /// Seconds since power on.
  int runTime;

  /// mAh
  int batteryCapacity;
  int totalBatteryCapacity;
  double batteryDesignVoltage;
  int batteryCycleTimes;
  int batteryChargeTimes;
  int batteryChargeCapacity;
  int overDischargeTimes;
  int overflowingTimes;
  int remainingCapacity;
  int remainingCapacityPercentage;
  double batteryCurrent;
  double batteryVolt;
  double batteryTempS1;
  double batteryTempS2;
  int capacityCoulomb;
  int capacityVoltage;
  int batteryHealth;
  final List<double> cellVolts;
  int brake;
  int mode;
  double calculatedDrainCapacity;
  int light;

  bool get isLocked => lockState == lockLocked;
  bool get isLightOn => light == 1;
  bool get isBraking => brake != 0;

  ScooterFrame copy() => ScooterFrame.fromJson(toJson());

  Map<String, dynamic> toJson() => {
        'errorCode': errorCode,
        'batteryPercentage': batteryPercentage,
        'actualMileage': actualMileage,
        'predictedMileage': predictedMileage,
        'currentSpeed': currentSpeed,
        'totalRideMileage': totalRideMileage,
        'totalRunTime': totalRunTime,
        'totalRideTime': totalRideTime,
        'bodyTemp': bodyTemp,
        'mosTemp': mosTemp,
        'driverVolt': driverVolt,
        'motorCurrent': motorCurrent,
        'avgSpeed': avgSpeed,
        'lockState': lockState,
        'speedLimit': speedLimit,
        'fullSpeed': fullSpeed,
        'scooterPower': scooterPower,
        'rideMileage': rideMileage,
        'roll': roll,
        'pitch': pitch,
        'rideTime': rideTime,
        'runTime': runTime,
        'batteryCapacity': batteryCapacity,
        'totalBatteryCapacity': totalBatteryCapacity,
        'batteryDesignVoltage': batteryDesignVoltage,
        'batteryCycleTimes': batteryCycleTimes,
        'batteryChargeTimes': batteryChargeTimes,
        'batteryChargeCapacity': batteryChargeCapacity,
        'overDischargeTimes': overDischargeTimes,
        'overflowingTimes': overflowingTimes,
        'remainingCapacity': remainingCapacity,
        'remainingCapacityPercentage': remainingCapacityPercentage,
        'batteryCurrent': batteryCurrent,
        'batteryVolt': batteryVolt,
        'batteryTempS1': batteryTempS1,
        'batteryTempS2': batteryTempS2,
        'capacityCoulomb': capacityCoulomb,
        'capacityVoltage': capacityVoltage,
        'batteryHealth': batteryHealth,
        'cellVolts': cellVolts,
        'brake': brake,
        'mode': mode,
        'calculatedDrainCapacity': calculatedDrainCapacity,
        'light': light,
      };

  factory ScooterFrame.fromJson(Map<String, dynamic> j) {
    double d(String k) => (j[k] as num? ?? 0).toDouble();
    int i(String k) => (j[k] as num? ?? 0).toInt();
    return ScooterFrame(
      errorCode: i('errorCode'),
      batteryPercentage: i('batteryPercentage'),
      actualMileage: i('actualMileage'),
      predictedMileage: i('predictedMileage'),
      currentSpeed: d('currentSpeed'),
      totalRideMileage: i('totalRideMileage'),
      totalRunTime: i('totalRunTime'),
      totalRideTime: i('totalRideTime'),
      bodyTemp: d('bodyTemp'),
      mosTemp: d('mosTemp'),
      driverVolt: d('driverVolt'),
      motorCurrent: d('motorCurrent'),
      avgSpeed: d('avgSpeed'),
      lockState: i('lockState'),
      speedLimit: d('speedLimit'),
      fullSpeed: d('fullSpeed'),
      scooterPower: i('scooterPower'),
      rideMileage: i('rideMileage'),
      roll: d('roll'),
      pitch: d('pitch'),
      rideTime: i('rideTime'),
      runTime: i('runTime'),
      batteryCapacity: i('batteryCapacity'),
      totalBatteryCapacity: i('totalBatteryCapacity'),
      batteryDesignVoltage: d('batteryDesignVoltage'),
      batteryCycleTimes: i('batteryCycleTimes'),
      batteryChargeTimes: i('batteryChargeTimes'),
      batteryChargeCapacity: i('batteryChargeCapacity'),
      overDischargeTimes: i('overDischargeTimes'),
      overflowingTimes: i('overflowingTimes'),
      remainingCapacity: i('remainingCapacity'),
      remainingCapacityPercentage: i('remainingCapacityPercentage'),
      batteryCurrent: d('batteryCurrent'),
      batteryVolt: d('batteryVolt'),
      batteryTempS1: d('batteryTempS1'),
      batteryTempS2: d('batteryTempS2'),
      capacityCoulomb: i('capacityCoulomb'),
      capacityVoltage: i('capacityVoltage'),
      batteryHealth: i('batteryHealth'),
      cellVolts: ((j['cellVolts'] as List?) ?? const [])
          .map((e) => (e as num).toDouble())
          .toList()
        ..addAll(List<double>.filled(
            10 - (((j['cellVolts'] as List?) ?? const []).length).clamp(0, 10),
            0)),
      brake: i('brake'),
      mode: i('mode'),
      calculatedDrainCapacity: d('calculatedDrainCapacity'),
      light: i('light'),
    );
  }
}

enum _T { i8, i16, i32, f32 }

class _Field {
  const _Field(this.tag, this.type);
  final int tag;
  final _T type;
  int get size => switch (type) { _T.i8 => 1, _T.i16 => 2, _T.i32 => 4, _T.f32 => 4 };
}

/// Encodes and decodes [ScooterFrame] to the wire format.
class FrameCodec {
  static const int frameLength = 220;
  static const int startTag = 97;

  static const List<_Field> _fields = [
    _Field(97, _T.i16), // errorCode
    _Field(98, _T.i16), // battPercentage
    _Field(99, _T.i16), // actualMil
    _Field(100, _T.i16), // predMil
    _Field(101, _T.f32), // currentSpeed
    _Field(102, _T.i32), // totalRidMil
    _Field(103, _T.i32), // totalRunTim
    _Field(104, _T.i32), // totalRidTim
    _Field(105, _T.f32), // bodyTemp
    _Field(106, _T.f32), // mosTemp
    _Field(107, _T.f32), // driverVolt
    _Field(108, _T.f32), // motorCurrent
    _Field(109, _T.f32), // avgSpeed
    _Field(110, _T.i8), // lockState
    _Field(111, _T.f32), // speedLimit
    _Field(112, _T.f32), // fullSpeed
    _Field(113, _T.i16), // scooterPower
    _Field(114, _T.i16), // ridMil
    _Field(115, _T.f32), // roll
    _Field(116, _T.f32), // pitch
    _Field(117, _T.i16), // ridTim
    _Field(118, _T.i16), // runTim
    _Field(119, _T.i16), // battCapacity
    _Field(120, _T.i16), // totalBattCapacity
    _Field(121, _T.f32), // battDesignVoltage
    _Field(122, _T.i16), // battCycleTimes
    _Field(65, _T.i16), // battChargeTimes
    _Field(66, _T.i32), // battChargeCap
    _Field(67, _T.i8), // overDischarge
    _Field(68, _T.i8), // overflowing
    _Field(69, _T.i16), // remainingCapacity
    _Field(70, _T.i16), // remainingCapacityPercentage
    _Field(71, _T.f32), // battCurrent
    _Field(72, _T.f32), // battVolt
    _Field(73, _T.f32), // tempS1
    _Field(74, _T.f32), // tempS2
    _Field(75, _T.i16), // capCulo
    _Field(76, _T.i16), // capVol
    _Field(77, _T.i16), // health
    _Field(78, _T.f32), _Field(79, _T.f32), _Field(80, _T.f32),
    _Field(81, _T.f32), _Field(82, _T.f32), _Field(83, _T.f32),
    _Field(84, _T.f32), _Field(85, _T.f32), _Field(86, _T.f32),
    _Field(87, _T.f32), // cell volts 1..10
    _Field(88, _T.i8), // brake
    _Field(89, _T.i8), // mode
    _Field(90, _T.f32), // calculated drain capacity
    _Field(91, _T.i8), // light
  ];

  /// Name of each tagged field, in frame order (for frame inspectors).
  static const List<String> fieldNames = [
    'errorCode', 'batteryPercentage', 'actualMileage', 'predictedMileage',
    'currentSpeed', 'totalRideMileage', 'totalRunTime', 'totalRideTime',
    'bodyTemp', 'mosTemp', 'driverVolt', 'motorCurrent', 'avgSpeed',
    'lockState', 'speedLimit', 'fullSpeed', 'scooterPower', 'rideMileage',
    'roll', 'pitch', 'rideTime', 'runTime', 'batteryCapacity',
    'totalBatteryCapacity', 'batteryDesignVoltage', 'batteryCycleTimes',
    'batteryChargeTimes', 'batteryChargeCapacity', 'overDischargeTimes',
    'overflowingTimes', 'remainingCapacity', 'remainingCapacityPercentage',
    'batteryCurrent', 'batteryVolt', 'batteryTempS1', 'batteryTempS2',
    'capacityCoulomb', 'capacityVoltage', 'batteryHealth',
    'cell1', 'cell2', 'cell3', 'cell4', 'cell5', 'cell6', 'cell7', 'cell8',
    'cell9', 'cell10', 'brake', 'mode', 'calculatedDrainCapacity', 'light',
  ];

  /// Value size in bytes of each field, in frame order.
  static List<int> get fieldSizes => [for (final f in _fields) f.size];

  /// Byte offset of each tag in the frame.
  static final List<int> tagOffsets = () {
    final out = <int>[];
    var o = 0;
    for (final f in _fields) {
      out.add(o);
      o += 1 + f.size;
    }
    return out;
  }();

  static List<num> _values(ScooterFrame f) => [
        f.errorCode,
        f.batteryPercentage,
        f.actualMileage,
        f.predictedMileage,
        f.currentSpeed,
        f.totalRideMileage,
        f.totalRunTime,
        f.totalRideTime,
        f.bodyTemp,
        f.mosTemp,
        f.driverVolt,
        f.motorCurrent,
        f.avgSpeed,
        f.lockState,
        f.speedLimit,
        f.fullSpeed,
        f.scooterPower,
        f.rideMileage,
        f.roll,
        f.pitch,
        f.rideTime,
        f.runTime,
        f.batteryCapacity,
        f.totalBatteryCapacity,
        f.batteryDesignVoltage,
        f.batteryCycleTimes,
        f.batteryChargeTimes,
        f.batteryChargeCapacity,
        f.overDischargeTimes,
        f.overflowingTimes,
        f.remainingCapacity,
        f.remainingCapacityPercentage,
        f.batteryCurrent,
        f.batteryVolt,
        f.batteryTempS1,
        f.batteryTempS2,
        f.capacityCoulomb,
        f.capacityVoltage,
        f.batteryHealth,
        ...f.cellVolts.take(10),
        f.brake,
        f.mode,
        f.calculatedDrainCapacity,
        f.light,
      ];

  static Uint8List encode(ScooterFrame frame) {
    final bytes = Uint8List(frameLength);
    final data = ByteData.sublistView(bytes);
    final values = _values(frame);
    var o = 0;
    for (var k = 0; k < _fields.length; k++) {
      final f = _fields[k];
      final v = values[k];
      bytes[o] = f.tag;
      switch (f.type) {
        case _T.i8:
          data.setInt8(o + 1, v.toInt().clamp(-128, 127));
        case _T.i16:
          data.setInt16(o + 1, v.toInt().clamp(-32768, 32767), Endian.little);
        case _T.i32:
          data.setInt32(o + 1, v.toInt(), Endian.little);
        case _T.f32:
          data.setFloat32(o + 1, v.toDouble(), Endian.little);
      }
      o += 1 + f.size;
    }
    return bytes;
  }

  /// True when [bytes] (at least [frameLength] long from [start]) carries
  /// every tag at its expected offset.
  static bool isValidAt(List<int> bytes, [int start = 0]) {
    if (bytes.length - start < frameLength) return false;
    for (var k = 0; k < _fields.length; k++) {
      if (bytes[start + tagOffsets[k]] != _fields[k].tag) return false;
    }
    return true;
  }

  static ScooterFrame decode(List<int> raw) {
    final bytes = Uint8List.fromList(raw.take(frameLength).toList());
    final data = ByteData.sublistView(bytes);
    final values = <num>[];
    for (var k = 0; k < _fields.length; k++) {
      final f = _fields[k];
      final o = tagOffsets[k] + 1;
      values.add(switch (f.type) {
        _T.i8 => data.getInt8(o),
        _T.i16 => data.getInt16(o, Endian.little),
        _T.i32 => data.getInt32(o, Endian.little),
        _T.f32 => data.getFloat32(o, Endian.little),
      });
    }
    var n = 0;
    num v() => values[n++];
    return ScooterFrame(
      errorCode: v().toInt(),
      batteryPercentage: v().toInt(),
      actualMileage: v().toInt(),
      predictedMileage: v().toInt(),
      currentSpeed: v().toDouble(),
      totalRideMileage: v().toInt(),
      totalRunTime: v().toInt(),
      totalRideTime: v().toInt(),
      bodyTemp: v().toDouble(),
      mosTemp: v().toDouble(),
      driverVolt: v().toDouble(),
      motorCurrent: v().toDouble(),
      avgSpeed: v().toDouble(),
      lockState: v().toInt(),
      speedLimit: v().toDouble(),
      fullSpeed: v().toDouble(),
      scooterPower: v().toInt(),
      rideMileage: v().toInt(),
      roll: v().toDouble(),
      pitch: v().toDouble(),
      rideTime: v().toInt(),
      runTime: v().toInt(),
      batteryCapacity: v().toInt(),
      totalBatteryCapacity: v().toInt(),
      batteryDesignVoltage: v().toDouble(),
      batteryCycleTimes: v().toInt(),
      batteryChargeTimes: v().toInt(),
      batteryChargeCapacity: v().toInt(),
      overDischargeTimes: v().toInt(),
      overflowingTimes: v().toInt(),
      remainingCapacity: v().toInt(),
      remainingCapacityPercentage: v().toInt(),
      batteryCurrent: v().toDouble(),
      batteryVolt: v().toDouble(),
      batteryTempS1: v().toDouble(),
      batteryTempS2: v().toDouble(),
      capacityCoulomb: v().toInt(),
      capacityVoltage: v().toInt(),
      batteryHealth: v().toInt(),
      cellVolts: List<double>.generate(10, (_) => v().toDouble()),
      brake: v().toInt(),
      mode: v().toInt(),
      calculatedDrainCapacity: v().toDouble(),
      light: v().toInt(),
    );
  }

  /// Splits a frame into BLE-sized notification packets (default ATT MTU
  /// 23 leaves 20 bytes of payload), like the real controller does.
  static List<Uint8List> chunk(Uint8List frame, {int mtuPayload = 20}) {
    final out = <Uint8List>[];
    for (var i = 0; i < frame.length; i += mtuPayload) {
      out.add(Uint8List.sublistView(
          frame, i, (i + mtuPayload).clamp(0, frame.length)));
    }
    return out;
  }

  static String toHex(List<int> bytes) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(' ');
}

/// Collects notification packets and emits complete frames, re-syncing on
/// the start tag exactly like the original app's message handler.
class FrameAssembler {
  final List<int> _buffer = [];
  int droppedBytes = 0;

  /// Feeds one packet and returns every frame it completes.
  List<ScooterFrame> add(List<int> packet) {
    _buffer.addAll(packet);
    final out = <ScooterFrame>[];
    while (_buffer.length >= FrameCodec.frameLength) {
      if (FrameCodec.isValidAt(_buffer)) {
        out.add(FrameCodec.decode(_buffer.sublist(0, FrameCodec.frameLength)));
        _buffer.removeRange(0, FrameCodec.frameLength);
      } else {
        // drop until the next start tag
        _buffer.removeAt(0);
        droppedBytes++;
        while (_buffer.isNotEmpty && _buffer.first != FrameCodec.startTag) {
          _buffer.removeAt(0);
          droppedBytes++;
        }
      }
    }
    return out;
  }

  void reset() => _buffer.clear();
}
