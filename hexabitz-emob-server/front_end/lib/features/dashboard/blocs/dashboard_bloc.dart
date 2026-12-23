

import 'package:emob_front/core/services/api/error_types.dart';
import 'package:emob_front/features/dashboard/models/dashborad_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'dashboard_event.dart';

part 'dashboard_state.dart';

class DashboardBloc
    extends Bloc<DashboardEvent, DashboardState> {
  DashboardBloc() : super(DashboardInitialState()) {

    on<FetchDashboardData>((event, emit) async {
      emit(const DashboardLoadingState());
      /*ParallelService parallelService = ParallelService(services: [
        ParallelModel(
            service: LemnasServices.setLemnaLed(lemnaId:event.lemnasId ),
            name: LemnasServices.setLemnaLedName),
      ]);
      var parallelServiceResult = await parallelService.getResults();
      if (parallelService.isServicesFailed()) {
        var errorItem = parallelServiceResult
            .firstWhere((element) => element.finalResult.hasError);
        emit(DashboardFailureState(error: errorItem.finalResult.error!));
      } else {
        emit(const DashboardSuccessState());
      }*/
      await Future.delayed(const Duration(seconds: 2));
      emit( DashboardSuccessState(dashboardModel:DashboardModel.getDummyData() ));
    });

  }
}
