import '../../../core/data/network/result/result.dart';
import '../../../core/data/network/services/api/api_service.dart';
import '../../../core/data/network/services/api/api_urls.dart';

class OverviewServices {
  static const String overviewName = 'overview';
  static Future<FinalResult> overview() => ApiService.sendRequest(url: ApiUrls.overview);

  static const String zonesName = 'zones';
  static Future<FinalResult> zones() => ApiService.sendRequest(url: ApiUrls.zones);
}
