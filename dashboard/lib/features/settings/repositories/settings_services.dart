import '../../../core/data/network/result/result.dart';
import '../../../core/data/network/services/api/api_service.dart';
import '../../../core/data/network/services/api/api_urls.dart';

class SettingsServices {
  static const String settingsName = 'settings';
  static Future<FinalResult> settings() => ApiService.sendRequest(url: ApiUrls.settings);

  static Future<FinalResult> save(Map<String, dynamic> body) =>
      ApiService.sendRequest(url: ApiUrls.setSettings, method: HttpMethods.post, body: body);
}
