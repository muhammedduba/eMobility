

import '../../../core/data/network/result/result.dart';
import '../../../core/data/network/services/api/api_service.dart';
import '../../../core/data/network/services/api/api_urls.dart';

class AccountServices {
  static String logInName = 'logIn';
  static Future<FinalResult> logIn({String? password, String? userName}) async {
    FinalResult finalResult = await ApiService.sendRequest(
        url: ApiUrls.login,
        method: HttpMethods.post,
        queryParameters: {
          "username": userName,
          "password": password,
     //     'scooterId': scooterId
        });

    return finalResult;
  }

  static String changeCredentialsName = 'changeCredentials';
}
