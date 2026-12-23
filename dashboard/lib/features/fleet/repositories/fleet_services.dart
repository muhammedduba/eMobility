import '../../../core/data/network/result/result.dart';
import '../../../core/data/network/services/api/api_service.dart';
import '../../../core/data/network/services/api/api_urls.dart';

class FleetServices {
  static const String scootersName = 'scooters';
  static Future<FinalResult> scooters() => ApiService.sendRequest(url: ApiUrls.scooters);

  static const String orgsName = 'orgs';
  static Future<FinalResult> orgs() => ApiService.sendRequest(url: ApiUrls.orgs);

  static const String zonesName = 'zones';
  static Future<FinalResult> zones() => ApiService.sendRequest(url: ApiUrls.zones);

  static Future<FinalResult> add(Map<String, dynamic> body) =>
      ApiService.sendRequest(url: ApiUrls.postScooter, method: HttpMethods.post, body: body);

  static Future<FinalResult> update(Map<String, dynamic> body) =>
      ApiService.sendRequest(url: ApiUrls.putScooter, method: HttpMethods.put, body: body);

  static Future<FinalResult> delete(int id) =>
      ApiService.sendRequest(url: ApiUrls.deleteScooter, method: HttpMethods.delete, queryParameters: {'id': id});

  static Future<FinalResult> command(int id, String command, {int? value}) => ApiService.sendRequest(
      url: ApiUrls.command, method: HttpMethods.post, body: {'scooterId': id, 'command': command, 'value': ?value});

  static Future<FinalResult> setStatus(int id, String status) =>
      ApiService.sendRequest(url: ApiUrls.setStatus, method: HttpMethods.post, body: {'scooterId': id, 'status': status});
}
