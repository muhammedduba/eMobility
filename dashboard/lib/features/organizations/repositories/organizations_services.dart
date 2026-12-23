import '../../../core/data/network/result/result.dart';
import '../../../core/data/network/services/api/api_service.dart';
import '../../../core/data/network/services/api/api_urls.dart';

class OrganizationsServices {
  static const String orgsName = 'orgs';
  static Future<FinalResult> orgs() => ApiService.sendRequest(url: ApiUrls.orgs);

  static Future<FinalResult> add(Map<String, dynamic> body) =>
      ApiService.sendRequest(url: ApiUrls.postOrg, method: HttpMethods.post, body: body);

  static Future<FinalResult> update(Map<String, dynamic> body) =>
      ApiService.sendRequest(url: ApiUrls.putOrg, method: HttpMethods.put, body: body);

  static Future<FinalResult> delete(int id) =>
      ApiService.sendRequest(url: ApiUrls.deleteOrg, method: HttpMethods.delete, queryParameters: {'id': id});
}
