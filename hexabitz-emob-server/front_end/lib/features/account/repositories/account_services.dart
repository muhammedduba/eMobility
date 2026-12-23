import '../../../core/result/result.dart';
import '../../../core/services/api/api_service.dart';
import '../../../core/services/api/api_urls.dart';

class AccountServices {
  static String logInName = 'logIn';
  static Future<FinalResult> logIn({String? password, String? userName}) async {
    FinalResult finalResult = await ApiService.sendRequest(
        url: ApiUrls.LOGIN,
        method: HttpMethods.post,
        queryParameters: {
          "username": userName,
          "password": password,
        });

    return finalResult;
  }

  static String changeCredentialsName = 'changeCredentials';
}
