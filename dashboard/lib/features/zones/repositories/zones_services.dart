import '../../../core/data/network/result/result.dart';
import '../../../core/data/network/services/api/api_service.dart';
import '../../../core/data/network/services/api/api_urls.dart';

class ZonesServices {
  static const String zonesName = 'zones';
  static Future<FinalResult> zones() => ApiService.sendRequest(url: ApiUrls.zones);

  static Future<FinalResult> add(Map<String, dynamic> body) =>
      ApiService.sendRequest(url: ApiUrls.postZone, method: HttpMethods.post, body: body);

  static Future<FinalResult> update(Map<String, dynamic> body) =>
      ApiService.sendRequest(url: ApiUrls.putZone, method: HttpMethods.put, body: body);

  static Future<FinalResult> delete(int id) =>
      ApiService.sendRequest(url: ApiUrls.deleteZone, method: HttpMethods.delete, queryParameters: {'id': id});
}
