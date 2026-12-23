import '../services/api/error_types.dart';
import 'response_data.dart';

class FinalResult {
  FinalResult({this.responseData, this.error});

  ResponseData? responseData;
  final BaseError? error;

  bool get hasError => error != null;
  bool get hasData => responseData != null;
}
