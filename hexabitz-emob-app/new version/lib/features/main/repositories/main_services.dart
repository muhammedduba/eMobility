

import '../../../core/data/network/result/result.dart';
import '../../../core/data/network/services/api/api_service.dart';
import '../../../core/data/network/services/api/api_urls.dart';
import '../models/read_model.dart';

class MainServices {
  static String startSessionName = 'startSessionName';
  static Future<FinalResult> startSession({required int scooterId}) async {
    FinalResult finalResult = await ApiService.sendRequest(
        url: ApiUrls.startScooterSession,
        method: HttpMethods.post,
        queryParameters: {
          'scooterId': scooterId
        });

    return finalResult;
  }

  static String postReadingName = 'postReadingName';
  static Future<FinalResult> postReading({required ReadModel readModel}) async {
    FinalResult finalResult = await ApiService.sendRequest(
        url: ApiUrls.postReading,
        method: HttpMethods.post,
        body:readModel.toJson());

    return finalResult;
  }

  static String endUserSessionName = 'endUserSessionName';
  static Future<FinalResult> endUserSession() async {
    FinalResult finalResult = await ApiService.sendRequest(
        url: ApiUrls.endUserSession,
        method: HttpMethods.post);
    return finalResult;
  }
}
