import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/app/app_settings.dart';
import '../../../core/data/network/services/api/error_types.dart';
import '../../../core/data/network/services/parallel/parallel_model.dart';
import '../../../core/data/network/services/parallel/parallel_service.dart';
import '../models/read_model.dart';
import '../repositories/main_services.dart';

part 'main_event.dart';
part 'main_state.dart';

class MainBloc extends Bloc<MainEvent, MainState> {
  MainBloc() : super(MainInitial()) {
    on<StartSession>((event, emit) async {
      emit(const MainLoading());
      final p = ParallelService(services: [
        ParallelModel(service: MainServices.startSession(scooterId: event.scooterId), name: MainServices.startSessionName),
        ParallelModel(service: MainServices.pricing(), name: MainServices.pricingName),
        ParallelModel(service: MainServices.scooter(event.scooterId), name: MainServices.scooterName),
      ]);
      await p.getResults();
      if (p.isServicesFailed()) {
        emit(MainLoadError(error: p.firstError().finalResult.error!));
        return;
      }
      AppSettings.sessionId = (p.dataOf(MainServices.startSessionName) as num).toInt();
      pricing = p.dataOf(MainServices.pricingName) as Map<String, dynamic>;
      scooter = p.dataOf(MainServices.scooterName) as Map<String, dynamic>;
      startedAt = DateTime.now();
      emit(const MainLoaded());
    });

    on<PostRead>((event, emit) async {
      final p = ParallelService(services: [
        ParallelModel(service: MainServices.postReading(readModel: event.read), name: MainServices.postReadingName),
      ]);
      await p.getResults();
      if (p.isServicesFailed()) {
        emit(MainLoadError(error: p.firstError().finalResult.error!, rebuildNumber: 1));
        return;
      }
      final r = p.dataOf(MainServices.postReadingName);
      if (r is Map<String, dynamic>) {
        emit(MainLoaded(
            rebuildNumber: 1,
            zone: r['zone'] as Map<String, dynamic>?,
            zoneCap: (r['zoneCap'] as num?)?.toDouble()));
      }
    });

    on<EndUserSession>((event, emit) async {
      emit(const MainLoading());
      final p = ParallelService(services: [
        ParallelModel(service: MainServices.endUserSession(), name: MainServices.endUserSessionName),
      ]);
      await p.getResults(minDuration: const Duration(milliseconds: 600));
      if (p.isServicesFailed()) {
        emit(MainLoadError(error: p.firstError().finalResult.error!));
        return;
      }
      AppSettings.sessionId = 0;
      emit(EndUserSessionSuccessfully(p.dataOf(MainServices.endUserSessionName) as Map<String, dynamic>));
    });
  }

  Map<String, dynamic> pricing = const {};
  Map<String, dynamic> scooter = const {};
  DateTime startedAt = DateTime.now();

  double costSoFar(Duration elapsed) {
    final fee = (pricing['unlockFee'] as num?)?.toDouble() ?? 0;
    final perMin = (pricing['perMinute'] as num?)?.toDouble() ?? 0;
    return fee + perMin * elapsed.inSeconds / 60;
  }

  String get currency => pricing['currency'] as String? ?? '';
}
