
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/app/settings/app_settings.dart';
import '../../../core/data/network/services/parallel/parallel_service.dart';
import '../../../core/data/network/services/api/error_types.dart';
import '../../../core/data/network/services/parallel/parallel_model.dart';
import '../repositories/qr_services.dart';

part 'qr_event.dart';
part 'qr_state.dart';

class QRBloc extends Bloc<QREvent, QRState> {
  QRBloc() : super(QRInitial()) {
    on<ScanQr>((event, emit) async {
      emit(QRLoading());
      ParallelService parallelService = ParallelService(services: [
        ParallelModel(
            service: QRServices.scanQr(
              organization:  event.organization,
              serialNumber: event.serialNumber,
            ),
            name: QRServices.scanQrName),
      ]);
      var parallelServiceResult = await parallelService.getResults();
      if (parallelService.isServicesFailed()) {
        var errorItem = parallelServiceResult
            .firstWhere((element) => element.finalResult.hasError);
        emit(QRLoadError(error: errorItem.finalResult.error!));
      } else {
        AppSettings.scooterId = parallelServiceResult
            .firstWhere((element) => element.name == QRServices.scanQrName)
            .finalResult
            .responseData
            ?.data;
        emit(QRLoaded());
      }
    });
  }
}
