import '../../../core/data/network/result/result.dart';
import '../../../core/data/network/services/api/api_service.dart';
import '../../../core/data/network/services/api/api_urls.dart';
import '../models/read_model.dart';

class MainServices {
  static const String startSessionName = 'startSessionName';
  static Future<FinalResult> startSession({required int scooterId}) => ApiService.sendRequest(
      url: ApiUrls.startScooterSession, method: HttpMethods.post, queryParameters: {'scooterId': scooterId});

  static const String postReadingName = 'postReadingName';
  static Future<FinalResult> postReading({required ReadModel readModel}) =>
      ApiService.sendRequest(url: ApiUrls.postReading, method: HttpMethods.post, body: readModel.toJson());

  static const String endUserSessionName = 'endUserSessionName';
  static Future<FinalResult> endUserSession() =>
      ApiService.sendRequest(url: ApiUrls.endUserSession, method: HttpMethods.post);

  static const String pricingName = 'pricing';
  static Future<FinalResult> pricing() => ApiService.sendRequest(url: ApiUrls.pricing);

  static const String scooterName = 'scooter';
  static Future<FinalResult> scooter(int id) =>
      ApiService.sendRequest(url: ApiUrls.scooter, queryParameters: {'scooterId': id});

  static const String activeName = 'active';
  static Future<FinalResult> activeSession() => ApiService.sendRequest(url: ApiUrls.activeSession);
}
