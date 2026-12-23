import 'package:flutter/material.dart';
import 'package:scooter_app/presentation/resources/theme_manager.dart';

class ThemeProvider with ChangeNotifier {
  bool isLight = true;

  toggleAppTheme() {
    isLight = !isLight;
    notifyListeners();
  }

  void setAppTheme(bool mode) {
    isLight = mode;
    notifyListeners();
  }

  ThemeData getAppTheme() {
    return getApplicationTheme(isLight);
  }
}
