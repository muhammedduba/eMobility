import '../../../core/data/network/result/result.dart';
import '../../../core/data/network/services/api/api_service.dart';
import '../../../core/data/network/services/api/api_urls.dart';

class RidesServices {
  static const String ridesName = 'rides';
  static Future<FinalResult> rides({String? status, int? userId, int? scooterId, int limit = 400}) => ApiService.sendRequest(
        url: ApiUrls.rides,
        queryParameters: {'status': ?status, 'userId': ?userId, 'scooterId': ?scooterId, 'limit': limit},
      );

  static const String rideName = 'ride';
  static Future<FinalResult> ride(int id) => ApiService.sendRequest(url: ApiUrls.ride, queryParameters: {'id': id});

  static Future<FinalResult> end(int id) =>
      ApiService.sendRequest(url: ApiUrls.endRide, method: HttpMethods.post, queryParameters: {'id': id});
}
