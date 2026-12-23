class ReadModel {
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
    this.sessionId
  });

  ReadModel.fromJson(Map<String, dynamic> json) {
    latitude = json['latitude'];
    longitude = json['longitude'];
    totalRideTime = json['totalRideTime'];
    totalRideDistance = json['totalRideDistance'];
    scooterBodyTemp = json['scooterBodyTemp'];
    batteryTemp = json['batteryTemp'];
    pitch = json['pitch'];
    yaw = json['yaw'];
    currentSpeed = json['currentSpeed'];
    averageSpeed = json['averageSpeed'];
    limitSpeed = json['limitSpeed'];
    workMode = json['workMode'];
    batteryCycle = json['batteryCycle'];
    batteryPercentage = json['batteryPercentage'];
    batteryDrain = json['batteryDrain'];
    scooterLockState = json['scooterLockState'];
    errorCode = json['errorCode'];
    sessionId = json['sessionId'];
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = <String, dynamic>{};
    data['latitude'] = latitude;
    data['longitude'] = longitude;
    data['totalRideTime'] = totalRideTime;
    data['totalRideDistance'] = totalRideDistance;
    data['scooterBodyTemp'] = scooterBodyTemp;
    data['batteryTemp'] = batteryTemp;
    data['pitch'] = pitch;
    data['yaw'] = yaw;
    data['currentSpeed'] = currentSpeed;
    data['averageSpeed'] = averageSpeed;
    data['limitSpeed'] = limitSpeed;
    data['workMode'] = workMode;
    data['batteryCycle'] = batteryCycle;
    data['batteryPercentage'] = batteryPercentage;
    data['batteryDrain'] = batteryDrain;
    data['scooterLockState'] = scooterLockState;
    data['errorCode'] = errorCode;
    data['sessionId'] = sessionId;
    return data;
  }
}
