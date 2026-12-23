// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'dashborad_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

DashboardModel _$DashboardModelFromJson(Map<String, dynamic> json) =>
    DashboardModel(
      totalScootersNumber: json['total_scooters_num'] as int?,
      activeScootersNumber: json['active_scooters'] as int?,
      lowBatteryScootersNumber: json['low_battery_scooters'] as int?,
      totalMillage: json['total_millage'] as String?,
      scooters: (json['scooters'] as List<dynamic>?)
          ?.map((e) => ScooterDashboard.fromJson(e as Map<String, dynamic>))
          .toList(),
    );

Map<String, dynamic> _$DashboardModelToJson(DashboardModel instance) =>
    <String, dynamic>{
      'total_scooters_num': instance.totalScootersNumber,
      'total_millage': instance.totalMillage,
      'active_scooters': instance.activeScootersNumber,
      'low_battery_scooters': instance.lowBatteryScootersNumber,
      'scooters': instance.scooters,
    };

ScooterDashboard _$ScooterDashboardFromJson(Map<String, dynamic> json) =>
    ScooterDashboard(
      id: json['id'] as int,
      state: json['state'] as String?,
      latitude: json['latitude'] as String?,
      longitude: json['longitude'] as String?,
    );

Map<String, dynamic> _$ScooterDashboardToJson(ScooterDashboard instance) =>
    <String, dynamic>{
      'id': instance.id,
      'state': instance.state,
      'latitude': instance.latitude,
      'longitude': instance.longitude,
    };
