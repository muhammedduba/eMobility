import '../../../core/data/network/result/result.dart';
import '../../../core/data/network/services/api/api_service.dart';
import '../../../core/data/network/services/api/api_urls.dart';

class AccountServices {
  static const String logInName = 'logIn';
  static Future<FinalResult> logIn({required String userName, required String password}) =>
      ApiService.sendRequest(
          url: ApiUrls.login,
          method: HttpMethods.post,
          queryParameters: {'username': userName, 'password': password});

  static const String registerName = 'register';
  static Future<FinalResult> register(
          {required String userName, required String password, required String firstName, required String lastName}) =>
      ApiService.sendRequest(url: ApiUrls.register, method: HttpMethods.post, body: {
        'username': userName,
        'password': password,
        'firstName': firstName,
        'lastName': lastName,
      });

  static Future<FinalResult> logOut() =>
      ApiService.sendRequest(url: ApiUrls.logout, method: HttpMethods.post);
}
