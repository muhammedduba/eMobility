
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/app/settings/app_settings.dart';
import '../../../core/data/network/services/parallel/parallel_service.dart';
import '../../../core/data/network/services/api/error_types.dart';
import '../../../core/data/network/services/parallel/parallel_model.dart';
import '../models/read_model.dart';
import '../repositories/main_services.dart';

part 'main_event.dart';
part 'main_state.dart';

class MainBloc extends Bloc<MainEvent, MainState> {
  MainBloc() : super(MainInitial()) {
    on<StartSession>((event, emit) async {
      emit(MainLoading());

      ParallelService parallelService = ParallelService(services: [
        ParallelModel(
            service: MainServices.startSession(
              scooterId: event.scooterId
            ),
            name: MainServices.startSessionName),
      ]);
      var parallelServiceResult = await parallelService.getResults();
      if (parallelService.isServicesFailed()) {
        var errorItem = parallelServiceResult
            .firstWhere((element) => element.finalResult.hasError);
        emit(MainLoadError(error: errorItem.finalResult.error!));
      } else {
        AppSettings.sessionId = parallelServiceResult
            .firstWhere((element) => element.name == MainServices.startSessionName)
            .finalResult
            .responseData
            ?.data;
        emit(MainLoaded());
      }
    });

    on<PostRead>((event, emit) async {
      emit(MainLoading(rebuildNUmber: 1));

      ParallelService parallelService = ParallelService(services: [
        ParallelModel(
            service: MainServices.postReading(
                readModel: event.read
            ),
            name: MainServices.postReadingName),
      ]);
      var parallelServiceResult = await parallelService.getResults();
      if (parallelService.isServicesFailed()) {
        var errorItem = parallelServiceResult
            .firstWhere((element) => element.finalResult.hasError);
        emit(MainLoadError(error: errorItem.finalResult.error!));
      } else {
        emit(MainLoaded(rebuildNUmber: 1));
      }
    });

    on<EndUserSession>((event, emit) async {
      emit(MainLoading());

      ParallelService parallelService = ParallelService(services: [
        ParallelModel(
            service: MainServices.endUserSession(),
            name: MainServices.endUserSessionName),
      ]);
      var parallelServiceResult = await parallelService.getResults();
      if (parallelService.isServicesFailed()) {
        var errorItem = parallelServiceResult
            .firstWhere((element) => element.finalResult.hasError);
        emit(MainLoadError(error: errorItem.finalResult.error!));
      } else {
        emit(EndUserSessionSuccessfully());
      }
    });
  }
}
