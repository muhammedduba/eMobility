class ApiUrls {
/*  static String URL = 'http://10.0.0.100';
//  static String BASE_URL = 'https://localhost:5186/api/';

  static String BASE_URL = '$URL/api/';
  static String BASE_URL_SIGNALR = '$URL/readsHub';*/


  static String URL = 'http://localhost:5000';
//  static String BASE_URL = 'https://localhost:5186/api/';

  static String BASE_URL = '$URL/api/';
  static String BASE_URL_SIGNALR = '$URL/readsHub';

  //Read
  static const String LOGIN = 'Account/Login';
  // static const String CHANGE_PASSWORD = 'Read/ChangePassword';
  //static const String CHANGE_CREDENTIALS = 'Read/ChangeUserCredentials';
  static const String GET_CURENT_USERS_DATA = 'Account/GetUsers';
  static const String SET_USER_DATA = 'Account/PostUser';
  static const String UPDATE_USER_DATA = 'Account/PutUser';
  static const String DELETE_USER_DATA = 'Account/DeleteUser';
  static const String END_CONSUMER_PROPERTY_DATA = 'Account/EndConsumerProperty';

  //lemnas
  static const String SET_LEMNASID_LED = 'Hardware/PostLemnaId';
  static const String RESET_ALL_LEMNAS = 'Hardware/PostReset';
  static const String UPDATE_ALL_LEMNAS = 'Hardware/PostFirmwareFile';
  static const String IS_UPDATED_ALL_LEMNAS = 'Hardware/GetUpdateFirmwareStatus';

  //Analysis
  static const String GET_SENSOR_VALUE = 'Consumption/GetSensorValue';
  static const String GET_LEMNAS_DATA = 'Hardware/GetLemnas';

  //Dashboard
  static const String GET_DASHBOARD_CONTROL = 'Hardware/GetControl';
  static const String SET_DASHBOARD_CONTROL = 'Hardware/PostControls';

  //Setting
  static const String SET_TIME = "Hardware/PostTime";
  static const String SET_IP = "Hardware/PostIP";
  static const String GET_IP = "Hardware/GetIP";
  static const String SET_SERVER_NAME ="Hardware/PostServerName" ;
  static const String GET_SERVER_NAME = "Hardware/GetServerName";
  static const String GET_SETTINGS_DATA = "Setting/GetSettings";
  static const String SET_SETTINGS_DATA = "Setting/SetSetting";

  //Permission
  static const String GET_PERMISSION_DATA = "Permission/GetRolesContents";
  static const String SET_PERMISSION_DATA = "Permission/ActionPermission";

  //Alert
  static const String GET_ALL_ALERTS = 'Alert/GetAllAlerts';
  static const String SET_ALERT_READ_AS_READ = 'Alert/MarkAsRead';
  static const String DELETE_ALERT_DATA = 'Alert/DeleteAlert';

  //Report
  static const String GET_REPORT = 'Reporting/GetReport';
  static const String GET_ALL_REPORTS = 'Reporting/GetReports';
  static const String SET_REPORT_DATA = 'Reporting/SetReport';
  static const String DELETE_REPORT_DATA = 'Reporting/DeleteReport';

  ///
  static const String GET_READINGS_DATA = 'Meter/GetReads';
}
