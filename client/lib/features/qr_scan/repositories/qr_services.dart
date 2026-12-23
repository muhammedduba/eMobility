import '../../../core/data/network/result/result.dart';
import '../../../core/data/network/services/api/api_service.dart';
import '../../../core/data/network/services/api/api_urls.dart';

class QRServices {
  static const String scanQrName = 'scanQrName';
  static Future<FinalResult> scanQr({required String organization, required String serialNumber}) =>
      ApiService.sendRequest(
          url: ApiUrls.scanQr,
          method: HttpMethods.post,
          queryParameters: {'OrgnizationName': organization, 'SerialNumber': serialNumber});

  static const String nearbyName = 'nearby';
  static Future<FinalResult> nearby() => ApiService.sendRequest(url: ApiUrls.nearby);
}
