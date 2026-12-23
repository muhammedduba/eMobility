import 'package:material_ui/material_ui.dart';

import '../../app/app_preferences.dart';
import '../../app/di.dart';

class ThemeProvider with ChangeNotifier {
  ThemeProvider() : _mode = instance<AppPreferences>().themeMode;

  ThemeMode _mode;
  ThemeMode get mode => _mode;

  Future<void> setMode(ThemeMode m) async {
    _mode = m;
    notifyListeners();
    await instance<AppPreferences>().setThemeMode(m);
  }
}
