import 'package:emob_core/emob_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/app/app_settings.dart';
import '../../../core/data/network/services/api/error_types.dart';
import '../../../core/data/network/services/parallel/parallel_model.dart';
import '../../../core/data/network/services/parallel/parallel_service.dart';
import '../repositories/qr_services.dart';

part 'qr_event.dart';
part 'qr_state.dart';

class QRBloc extends Bloc<QREvent, QRState> {
  QRBloc() : super(QRInitial()) {
    on<LoadNearby>((event, emit) async {
      final p = ParallelService(services: [ParallelModel(service: QRServices.nearby(), name: QRServices.nearbyName)]);
      await p.getResults();
      if (p.isServicesFailed()) {
        emit(QRNearby(const [], error: p.firstError().finalResult.error));
      } else {
        final list = (p.dataOf(QRServices.nearbyName) as List).cast<Map<String, dynamic>>();
        emit(QRNearby(list));
      }
    });

    on<ScanQr>((event, emit) async {
      emit(QRLoading());
      final p = ParallelService(services: [
        ParallelModel(
            service: QRServices.scanQr(organization: event.qr.organization, serialNumber: event.qr.serialNumber),
            name: QRServices.scanQrName),
      ]);
      await p.getResults(minDuration: const Duration(milliseconds: 650));
      if (p.isServicesFailed()) {
        emit(QRLoadError(error: p.firstError().finalResult.error!));
        return;
      }
      AppSettings.scooterId = (p.dataOf(QRServices.scanQrName) as num).toInt();
      AppSettings.serialNumber = event.qr.serialNumber;
      AppSettings.mac = event.qr.mac;
      AppSettings.organization = event.qr.organization;
      emit(QRLoaded(event.qr));
    });
  }
}
