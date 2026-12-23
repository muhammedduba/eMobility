import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../../../../app/settings/app_settings.dart';
import '../../result/response_data.dart';
import '../../result/result.dart';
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
    if (havePathParameter) {
      url = "${url!}?";
      (pathParameters ?? {})
          .forEach((key, value) => url = "${url!}$key=${value.toString()}");
    }
    externalService ??= false;

    if (kDebugMode) {
      print(
          "<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<< REQUEST URL >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>");
      print("${ApiUrls.baseUrl}$url");
      print(
          "<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<< REQUEST PARAMETERS >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>");
      print(queryParameters ?? {});
      print(
          "<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<< REQUEST BODY >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>");
      print(body ?? {});
    }

    var options = BaseOptions(
        baseUrl: externalService ? "" : ApiUrls.baseUrl,
        connectTimeout: const Duration(milliseconds: 40000),
        receiveTimeout: const Duration(milliseconds: 40000),
        contentType: Headers.jsonContentType);

    var dio = Dio(options);

    Map<String, String> header = {};
    if (AppSettings.cookies != null) {
      header = {'Cookie': AppSettings.cookies ?? ''};
      if (kDebugMode) {
        print(
            "<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<<< REQUEST Header >>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>");
        print(header);
      }
    }

    late Response response;
    try {
      switch (method) {
        case HttpMethods.get:
          {
            response = await dio.get(
              url!,
              queryParameters: queryParameters,
              options: Options(
                headers: header,
              ),
            );
            break;
          }

        case HttpMethods.post:
          {
            response = await dio.post(url!,
                queryParameters: queryParameters,
                options: Options(headers: header),
                data: body);
            break;
          }
        case HttpMethods.put:
          {
            response = await dio.put(url!,
                queryParameters: queryParameters,
                options: Options(headers: header),
                data: body);
            break;
          }
        case HttpMethods.delete:
          {
            response = await dio.delete(url!,
                queryParameters: queryParameters,
                options: Options(headers: header),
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
        print(e);
      }

      return ErrorHandler.handleDioError(e);
    }

    var decodedJson = response.data;
    if (kDebugMode) {
      print(
          "------------------------ API Response --------------------------------------");
      print(decodedJson);
      print(
          "------------------------ API Header --------------------------------------");
      print(response.headers);
    }
    if (response.headers['set-cookie'] != null) {
      AppSettings.cookies = response.headers['set-cookie'].toString().split(';').first;
    }
    if (decodedJson is Map<String, dynamic>) {
      return FinalResult(responseData: ResponseData.fromJson(decodedJson));
    } else {
      return FinalResult(responseData: ResponseData.setData(decodedJson));
    }
  }
}

enum HttpMethods { get, post, put, delete }
