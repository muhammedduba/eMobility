import '../../../core/data/network/result/result.dart';
import '../../../core/data/network/services/api/api_service.dart';
import '../../../core/data/network/services/api/api_urls.dart';

class AlertsServices {
  static const String alertsName = 'alerts';
  static Future<FinalResult> alerts() => ApiService.sendRequest(url: ApiUrls.alerts, queryParameters: {'limit': 300});

  static Future<FinalResult> markRead(int id) =>
      ApiService.sendRequest(url: ApiUrls.markRead, method: HttpMethods.post, queryParameters: {'id': id});

  static Future<FinalResult> markAllRead() => ApiService.sendRequest(url: ApiUrls.markAllRead, method: HttpMethods.post);

  static Future<FinalResult> delete(int id) =>
      ApiService.sendRequest(url: ApiUrls.deleteAlert, method: HttpMethods.delete, queryParameters: {'id': id});
}
