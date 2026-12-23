import '../../../../app/app_settings.dart';

class ApiUrls {
  static const String _define = String.fromEnvironment('EMOB_API');
  static const String _defineMode = String.fromEnvironment('EMOB_MODE');

  static String get defaultServer => _define.isNotEmpty ? _define : 'http://localhost:8080';

  static ConnectionMode get defaultMode => ConnectionMode.values.firstWhere((m) => m.name == _defineMode,
      orElse: () => _define.isNotEmpty ? ConnectionMode.server : ConnectionMode.demo);

  static String server = defaultServer;
  static String get root => server.replaceAll(RegExp(r'/+$'), '');
  static String get baseUrl => '$root/api/';
  static String get fleetSocket => '${root.replaceFirst('http', 'ws')}/ws/fleet';

  static const login = 'Account/Login';
  static const logout = 'Account/Logout';
  static const users = 'Account/GetUsers';
  static const postUser = 'Account/PostUser';
  static const putUser = 'Account/PutUser';
  static const deleteUser = 'Account/DeleteUser';

  static const overview = 'Dashboard/GetOverview';

  static const scooters = 'Fleet/GetScooters';
  static const scooter = 'Fleet/GetScooter';
  static const telemetry = 'Fleet/GetTelemetry';
  static const postScooter = 'Fleet/PostScooter';
  static const putScooter = 'Fleet/PutScooter';
  static const deleteScooter = 'Fleet/DeleteScooter';
  static const command = 'Fleet/Command';
  static const injectFault = 'Fleet/InjectFault';
  static const setBattery = 'Fleet/SetBattery';
  static const setStatus = 'Fleet/SetStatus';
  static const errorCodes = 'Fleet/GetErrorCodes';

  static const rides = 'Rides/GetRides';
  static const ride = 'Rides/GetRide';
  static const endRide = 'Rides/EndRide';

  static const orgs = 'Organizations/GetOrganizations';
  static const postOrg = 'Organizations/PostOrganization';
  static const putOrg = 'Organizations/PutOrganization';
  static const deleteOrg = 'Organizations/DeleteOrganization';

  static const zones = 'Zones/GetZones';
  static const postZone = 'Zones/PostZone';
  static const putZone = 'Zones/PutZone';
  static const deleteZone = 'Zones/DeleteZone';

  static const alerts = 'Alert/GetAllAlerts';
  static const markRead = 'Alert/MarkAsRead';
  static const markAllRead = 'Alert/MarkAllAsRead';
  static const deleteAlert = 'Alert/DeleteAlert';

  static const releases = 'Firmware/GetReleases';
  static const postRelease = 'Firmware/PostRelease';
  static const rollout = 'Firmware/Rollout';
  static const rollouts = 'Firmware/GetRollouts';

  static const settings = 'Setting/GetSettings';
  static const setSettings = 'Setting/SetSettings';
}
