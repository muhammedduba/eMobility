import '../../../core/data/network/result/result.dart';
import '../../../core/data/network/services/api/api_service.dart';
import '../../../core/data/network/services/api/api_urls.dart';

class FirmwareServices {
  static const String releasesName = 'releases';
  static Future<FinalResult> releases() => ApiService.sendRequest(url: ApiUrls.releases);

  static const String rolloutsName = 'rollouts';
  static Future<FinalResult> rollouts() => ApiService.sendRequest(url: ApiUrls.rollouts);

  static const String scootersName = 'scooters';
  static Future<FinalResult> scooters() => ApiService.sendRequest(url: ApiUrls.scooters);

  static Future<FinalResult> addRelease(Map<String, dynamic> body) =>
      ApiService.sendRequest(url: ApiUrls.postRelease, method: HttpMethods.post, body: body);

  static Future<FinalResult> rollout(int releaseId, List<int> scooterIds) => ApiService.sendRequest(
      url: ApiUrls.rollout, method: HttpMethods.post, body: {'releaseId': releaseId, 'scooterIds': scooterIds});
}
