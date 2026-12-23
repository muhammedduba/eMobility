

import '../../../core/data/network/result/result.dart';
import '../../../core/data/network/services/api/api_service.dart';
import '../../../core/data/network/services/api/api_urls.dart';

class QRServices {
  static String scanQrName = 'scanQrName';
  static Future<FinalResult> scanQr({String? organization, String? serialNumber}) async {
    FinalResult finalResult = await ApiService.sendRequest(
        url: ApiUrls.scanQr,
        method: HttpMethods.post,
        queryParameters: {
          "OrgnizationName": organization,
          "SerialNumber": serialNumber,
        });

    return finalResult;
  }

}
