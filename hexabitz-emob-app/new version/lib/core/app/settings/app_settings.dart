

import '../../../features/account/models/client_model.dart';

class AppSettings {
  static bool isReleaseWeb = false;

  static String language = 'en';
  static String token = '';
  static int userId = 0;
  static int userType = 0;
  static int scooterId = 0;
  static int sessionId = 0;
  // 0: undefined, 1: admin, 2:operator, 3:owner, 4:renter

  static ClientModel? clientModel;
  static String? cookies;
//  static String token = '';

//connection
  static String? mac;

}
