import 'package:emob_core/emob_core.dart';

/// One telemetry reading posted to the server, same fields as the original
/// app's ReadModel.
class ReadModel {
  ReadModel({
    this.latitude,
    this.longitude,
    this.totalRideTime,
    this.totalRideDistance,
    this.scooterBodyTemp,
    this.batteryTemp,
    this.pitch,
    this.yaw,
    this.currentSpeed,
    this.averageSpeed,
    this.limitSpeed,
    this.workMode,
    this.batteryCycle,
    this.batteryPercentage,
    this.batteryDrain,
    this.scooterLockState,
    this.errorCode,
    this.sessionId,
  });

  double? latitude;
  double? longitude;
  int? totalRideTime;
  int? totalRideDistance;
  double? scooterBodyTemp;
  double? batteryTemp;
  double? pitch;
  double? yaw;
  double? currentSpeed;
  double? averageSpeed;
  double? limitSpeed;
  int? workMode;
  int? batteryCycle;
  int? batteryPercentage;
  int? batteryDrain;
  bool? scooterLockState;
  int? errorCode;
  int? sessionId;

  /// Builds a reading from a decoded frame. workMode keeps the original
  /// server's numbering (0 sport, 1 eco, 2 normal).
  factory ReadModel.fromFrame(ScooterFrame f, {required int sessionId, LatLngD? at}) => ReadModel(
        sessionId: sessionId,
        latitude: at?.lat,
        longitude: at?.lng,
        errorCode: f.errorCode,
        batteryPercentage: f.batteryPercentage,
        currentSpeed: f.currentSpeed,
        totalRideDistance: f.totalRideMileage,
        totalRideTime: f.totalRideTime,
        scooterBodyTemp: f.bodyTemp,
        averageSpeed: f.avgSpeed,
        scooterLockState: f.isLocked,
        limitSpeed: f.speedLimit,
        yaw: f.roll,
        pitch: f.pitch,
        batteryCycle: f.batteryCycleTimes,
        batteryTemp: f.batteryTempS1,
        workMode: f.mode == ScooterFrame.modeNormal ? 2 : (f.mode == ScooterFrame.modeSport ? 0 : 1),
        batteryDrain: f.calculatedDrainCapacity.round(),
      );

  Map<String, dynamic> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
        'totalRideTime': totalRideTime,
        'totalRideDistance': totalRideDistance,
        'scooterBodyTemp': scooterBodyTemp,
        'batteryTemp': batteryTemp,
        'pitch': pitch,
        'yaw': yaw,
        'currentSpeed': currentSpeed,
        'averageSpeed': averageSpeed,
        'limitSpeed': limitSpeed,
        'workMode': workMode,
        'batteryCycle': batteryCycle,
        'batteryPercentage': batteryPercentage,
        'batteryDrain': batteryDrain,
        'scooterLockState': scooterLockState,
        'errorCode': errorCode,
        'sessionId': sessionId,
      };
}
