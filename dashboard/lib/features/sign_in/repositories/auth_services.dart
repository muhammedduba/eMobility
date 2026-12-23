import '../../../core/data/network/result/result.dart';
import '../../../core/data/network/services/api/api_service.dart';
import '../../../core/data/network/services/api/api_urls.dart';

class AuthServices {
  static const String logInName = 'logIn';
  static Future<FinalResult> logIn({required String userName, required String password}) => ApiService.sendRequest(
      url: ApiUrls.login, method: HttpMethods.post, queryParameters: {'username': userName, 'password': password});

  static Future<FinalResult> logOut() => ApiService.sendRequest(url: ApiUrls.logout, method: HttpMethods.post);
}
