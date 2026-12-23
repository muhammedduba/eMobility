import '../../../core/data/load/load_cubit.dart';
import '../../../core/data/network/result/result.dart';
import '../repositories/settings_services.dart';

class SettingsCubit extends LoadCubit {
  @override
  Map<String, Future<FinalResult> Function()> get calls => {SettingsServices.settingsName: SettingsServices.settings};

  Map<String, dynamic> get settings => of<Map<String, dynamic>>(SettingsServices.settingsName) ?? const {};
}
