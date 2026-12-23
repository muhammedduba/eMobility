import 'package:easy_localization/easy_localization.dart' hide TextDirection;

enum ErrorType {
  internetConnectionError,
  unauthorized,
  notFound,
  conflict,
  badRequest,
  serverError,
  unknown,
}

class BaseError {
  BaseError({this.code, String? msg, this.errorType = ErrorType.unknown}) : _msg = msg; // ignore: prefer_initializing_formals

  final int? code;
  final String? _msg;
  final ErrorType errorType;

  String get msg =>
      _msg ??
      switch (errorType) {
        ErrorType.internetConnectionError => 'noInternetError'.tr(),
        ErrorType.unauthorized => 'unauthorizedError'.tr(),
        ErrorType.notFound => 'notFoundError'.tr(),
        ErrorType.conflict => 'conflictError'.tr(),
        ErrorType.badRequest => 'badRequestError'.tr(),
        ErrorType.serverError => 'internalServerError'.tr(),
        ErrorType.unknown => 'somethingWentWrong'.tr(),
      };

  static ErrorType typeFor(int? code) => switch (code) {
        400 => ErrorType.badRequest,
        401 || 403 => ErrorType.unauthorized,
        404 => ErrorType.notFound,
        409 => ErrorType.conflict,
        int c when c >= 500 => ErrorType.serverError,
        _ => ErrorType.unknown,
      };
}
