import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';

import '../../result/result.dart';
import 'error_types.dart';

class ErrorHandler {
  static FinalResult handleDioError(DioException error) {
    debugPrint('Dio error: ${error.type} ${error.message ?? ''}');
    final res = error.response;
    if (error.type == DioExceptionType.badResponse && res != null) {
      final data = res.data;
      final msg = data is Map && data['message'] is String ? data['message'] as String : null;
      return FinalResult(
          error: BaseError(
              code: res.statusCode, msg: msg, errorType: BaseError.typeFor(res.statusCode)));
    }
    return FinalResult(error: BaseError(errorType: ErrorType.internetConnectionError));
  }
}
