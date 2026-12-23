import 'package:json_annotation/json_annotation.dart';

part 'dashborad_model.g.dart';

@JsonSerializable()
class DashboardModel {
  @JsonKey(name: "total_scooters_num")
  int? totalScootersNumber;

  @JsonKey(name: "total_millage")
  String? totalMillage;

  @JsonKey(name: "active_scooters")
  int? activeScootersNumber;

  @JsonKey(name: "low_battery_scooters")
  int? lowBatteryScootersNumber;

  @JsonKey(name: "scooters")
  List<ScooterDashboard>? scooters;

  DashboardModel(
      {this.totalScootersNumber,
      this.activeScootersNumber,
      this.lowBatteryScootersNumber,
      this.totalMillage,
      this.scooters});

  //fromJson
  factory DashboardModel.fromJson(Map<String, dynamic> json) =>
      _$DashboardModelFromJson(json);

  //toJson
  Map<String, dynamic> toJson() => _$DashboardModelToJson(this);

  static DashboardModel getDummyData(){
    return DashboardModel(
      activeScootersNumber: 5,
      totalScootersNumber: 7,
      lowBatteryScootersNumber: 2,
      totalMillage: '65',
      scooters: [
        ScooterDashboard(id: 1,latitude: '36.201',longitude: '37.141',state: 'none'),
        ScooterDashboard(id: 2,latitude: '36.202',longitude: '37.142',state: 'none'),
        ScooterDashboard(id: 3,latitude: '36.203',longitude: '37.143',state: 'none'),
        ScooterDashboard(id: 4,latitude: '36.204',longitude: '37.144',state: 'none'),
        ScooterDashboard(id: 5,latitude: '36.205',longitude: '37.145',state: 'none'),
        ScooterDashboard(id: 6,latitude: '36.206',longitude: '37.146',state: 'none'),
        ScooterDashboard(id: 7,latitude: '36.207',longitude: '37.147',state: 'none'),
      ]
    );
  }
}

@JsonSerializable(explicitToJson: true)
class ScooterDashboard {
  @JsonKey(name: "id")
  int id;

  @JsonKey(name: "state")
  String? state;

  @JsonKey(name: "latitude")
  String? latitude;

  @JsonKey(name: "longitude")
  String? longitude;

  ScooterDashboard(
      {required this.id, this.state, this.latitude, this.longitude});

  //fromJson
  factory ScooterDashboard.fromJson(Map<String, dynamic> json) =>
      _$ScooterDashboardFromJson(json);

  //toJson
  Map<String, dynamic> toJson() => _$ScooterDashboardToJson(this);
}

enum DropDownType {
  sensorName,
  lemna,
  groupBy,
  dateGroup,
}
