import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../app/app_settings.dart';
import '../../../demo/embedded_backend.dart';
import '../../result/response_data.dart';
import '../../result/result.dart';
import 'api_urls.dart';
import 'error_handler.dart';

enum HttpMethods { get, post, put, delete }

class ApiService {
  static Dio? _dio;
  static ConnectionMode? _dioMode;

  static Dio get dio {
    if (_dio == null || _dioMode != AppSettings.mode) {
      _dio = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 12),
        receiveTimeout: const Duration(seconds: 20),
        contentType: Headers.jsonContentType,
      ));
      if (AppSettings.mode == ConnectionMode.demo) {
        _dio!.httpClientAdapter = EmbeddedBackend.adapter;
      }
      _dioMode = AppSettings.mode;
    }
    return _dio!;
  }

  static Future<FinalResult> sendRequest({
    required String url,
    dynamic body,
    Map<String, dynamic>? queryParameters,
    HttpMethods method = HttpMethods.get,
  }) async {
    final full = '${ApiUrls.baseUrl}$url';
    if (kDebugMode) debugPrint('[api] ${method.name.toUpperCase()} $full $queryParameters');

    final headers = <String, String>{};
    if (AppSettings.token.isNotEmpty) {
      headers['Authorization'] = 'Bearer ${AppSettings.token}';
    }
    // browsers refuse a hand-set Cookie header; native keeps the old cookie
    if (!kIsWeb && AppSettings.cookies != null) headers['Cookie'] = AppSettings.cookies!;

    late Response response;
    try {
      final opts = Options(method: method.name.toUpperCase(), headers: headers);
      response = await dio.request(full, data: body, queryParameters: queryParameters, options: opts);
    } on DioException catch (e) {
      return ErrorHandler.handleDioError(e);
    }

    final setCookie = response.headers['set-cookie'];
    if (setCookie != null && setCookie.isNotEmpty) {
      AppSettings.cookies = setCookie.first.split(';').first;
    }
    final decoded = response.data;
    if (decoded is Map<String, dynamic>) {
      return FinalResult(responseData: ResponseData.fromJson(decoded));
    }
    return FinalResult(responseData: ResponseData.setData(decoded));
  }
}
