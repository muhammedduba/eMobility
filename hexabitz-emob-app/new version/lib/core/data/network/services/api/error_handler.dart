import 'dart:io';
import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import '../../../../../features/resources/strings_manager.dart';
import '../../result/result.dart';
import 'error_types.dart';

class ErrorHandler {
  static FinalResult handleDioError<T>(DioException error) {
    debugPrint("Dio error : ${error.message ??''}");
    debugPrint("Dio error : ${error.type ??''}");

    if (error.type == DioExceptionType.unknown ||
        error.type == DioExceptionType.badResponse) {
      if (error is SocketException) {
        return FinalResult(error: BaseError(code: error.response!.statusCode));
      }

      if (error.type == DioExceptionType.badResponse) {
        if(error.response==null)
          {
            return FinalResult(
                error: BaseError(
                    code: 503,
                    msg: AppStrings.somethingWentWrong.tr()));
          }
        if (error.response!.statusCode == 400) {
          return FinalResult(
              error: BaseError(
                  code: error.response!.statusCode,
                  msg: error.response!.data.toString().contains('message')
                      ? error.response!.data["message"]
                      : error.response!.data.toString()));
        } else {
          return FinalResult(
              error: BaseError(
                  code: error.response!.statusCode,
                  msg: (error.response!.data != null &&
                          error.response!.data is Map)
                      ? error.response!.data["message"] ??
                      AppStrings.somethingWentWrong.tr()
                      : AppStrings.somethingWentWrong.tr()));
        }
      } else if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        return FinalResult(
            error: BaseError(errorType: ErrorType.internetConnectionError));
      } else if (error.type == DioExceptionType.cancel) {
        return FinalResult(
            error: BaseError(errorType: ErrorType.internetConnectionError));
      } else {
        return FinalResult(
            error: BaseError(errorType: ErrorType.internetConnectionError));
      }
    }
    return FinalResult(
        error: BaseError(errorType: ErrorType.internetConnectionError));
  }
}
