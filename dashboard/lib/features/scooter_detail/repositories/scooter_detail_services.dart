import '../../../core/data/network/result/result.dart';
import '../../../core/data/network/services/api/api_service.dart';
import '../../../core/data/network/services/api/api_urls.dart';

class ScooterDetailServices {
  static const String scooterName = 'scooter';
  static Future<FinalResult> scooter(int id) => ApiService.sendRequest(url: ApiUrls.scooter, queryParameters: {'id': id});

  static const String errorCodesName = 'errorCodes';
  static Future<FinalResult> errorCodes() => ApiService.sendRequest(url: ApiUrls.errorCodes);

  static const String orgsName = 'orgs';
  static Future<FinalResult> orgs() => ApiService.sendRequest(url: ApiUrls.orgs);

  static Future<FinalResult> injectFault(int id, int code) =>
      ApiService.sendRequest(url: ApiUrls.injectFault, method: HttpMethods.post, body: {'scooterId': id, 'code': code});

  static Future<FinalResult> setBattery(int id, int percent) =>
      ApiService.sendRequest(url: ApiUrls.setBattery, method: HttpMethods.post, body: {'scooterId': id, 'percent': percent});
}
