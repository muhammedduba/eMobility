import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;

class CurrentPlatform {
  static bool isMobile() {
    if (kIsWeb) {
      return false;
    } else if (Platform.isAndroid || Platform.isIOS) {
      return true;
    } else {
      return false;
    }
  }

  static bool isDesktop() {
    if (kIsWeb) {
      return false;
    } else if (Platform.isWindows || Platform.isMacOS) {
      return true;
    } else {
      return false;
    }
  }

  static bool isWeb() {
    if (kIsWeb) {
      return true;
    } else {
      return false;
    }
  }
}
