
import 'package:dio/browser.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../result/response_data.dart';
import '../../result/result.dart';
import '../../settings/app_settings.dart';
import 'api_urls.dart';
import 'error_handler.dart';

class ApiService {
  static Future<FinalResult> sendRequest(
      {String? url,
      dynamic body,
      Map<String, dynamic>? queryParameters,
        Map<String, dynamic>? pathParameters,
      HttpMethods? method,
      bool isPublic = false,
        bool havePathParameter = false,
      bool? externalService,
      bool? stringResponse}) async {
    if (kDebugMode) {
      print(
        "<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<< REQUEST URL >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>");
    }

    if(havePathParameter)
    {
      url="${url!}?";
      (pathParameters?? {}).forEach((key, value) => url="${url!}$key=${value.toString()}");
    }
    if (kDebugMode) {
      print("${ApiUrls.BASE_URL}$url");
      print(
          "<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<< REQUEST PARAMETERS >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>");
      print(queryParameters ?? {});
      print(
          "<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<< REQUEST BODY >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>");
      print(body ?? {});
    }


    externalService ??= false;



    var options = BaseOptions(
        baseUrl: externalService ? "" : ApiUrls.BASE_URL,
        connectTimeout:const Duration(milliseconds:40000 ) ,
        receiveTimeout: const Duration(milliseconds:40000 ),
        contentType: Headers.jsonContentType);

    var dio = Dio(options);
    var adapter = BrowserHttpClientAdapter();
    adapter.withCredentials = true;
    dio.httpClientAdapter = adapter;
    late Map<String, String> header;
    if (!isPublic) header = {'Authorization': "Bearer ${AppSettings.token}"};
    if (kDebugMode) {
      print('Headers : $header');
      print(
          "<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<< REQUEST HEADERS >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>");
    }


    late Response response;

    try {
      switch (method) {
        case HttpMethods.get:
          {
            response = await dio.get(
              url!,
              queryParameters: queryParameters,
              //options: Options(headers: header,),
            );
            break;
          }

        case HttpMethods.post:
          {
            response = await dio.post(url!,
                queryParameters: queryParameters,
                //options: Options(headers: header),
                data: body);
            break;
          }
        case HttpMethods.put:
          {
            response = await dio.put(url!,
                queryParameters: queryParameters,
               // options: Options(headers: header),
                data: body);
            break;
          }
        case HttpMethods.delete:
          {
            response = await dio.delete(url!,
                queryParameters: queryParameters,
              // options: Options(headers: header),
                data: body);
            break;
          }
        default:
          {
            break;
          }
      }
    } on DioException catch (e) {
      if (kDebugMode) {
        print(
          "------------------------ API Exception --------------------------------------");
      }

      return ErrorHandler.handleDioError(e);
    }

    var decodedJson = response.data;
    // final cookies = response.headers;
    // print("cookies >>>>>>$cookies");
    // final extra = response.extra;
    // print("extra >>>>>>$extra");
    //options: Options(extra:{"withCredentials": true} ),
    if (decodedJson is Map<String, dynamic>) {
      return FinalResult(responseData: ResponseData.fromJson(decodedJson));
    } else {
      return FinalResult(responseData: ResponseData.setData(decodedJson));
    }
  }
}

enum HttpMethods { get, post, put, delete }
