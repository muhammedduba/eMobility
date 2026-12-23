import '../../../core/data/network/result/result.dart';
import '../../../core/data/network/services/api/api_service.dart';
import '../../../core/data/network/services/api/api_urls.dart';

class RidesServices {
  static const String myRidesName = 'myRides';
  static Future<FinalResult> myRides() => ApiService.sendRequest(url: ApiUrls.myRides);

  static const String myStatsName = 'myStats';
  static Future<FinalResult> myStats() => ApiService.sendRequest(url: ApiUrls.myStats);

  static const String rideName = 'ride';
  static Future<FinalResult> ride(int id) => ApiService.sendRequest(url: ApiUrls.ride, queryParameters: {'id': id});
}
