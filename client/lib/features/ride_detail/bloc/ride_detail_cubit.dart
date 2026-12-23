import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/network/services/parallel/parallel_model.dart';
import '../../../core/data/network/services/parallel/parallel_service.dart';
import '../../rides/repositories/rides_services.dart';

class RideDetailState {
  const RideDetailState({this.ride, this.error, this.loading = true});
  final Map<String, dynamic>? ride;
  final String? error;
  final bool loading;
}

class RideDetailCubit extends Cubit<RideDetailState> {
  RideDetailCubit(this.id) : super(const RideDetailState());
  final int id;

  Future<void> load() async {
    emit(const RideDetailState());
    final p = ParallelService(services: [ParallelModel(service: RidesServices.ride(id), name: RidesServices.rideName)]);
    await p.getResults(minDuration: const Duration(milliseconds: 300));
    if (p.isServicesFailed()) {
      emit(RideDetailState(loading: false, error: p.firstError().finalResult.error!.msg));
    } else {
      emit(RideDetailState(loading: false, ride: p.dataOf(RidesServices.rideName) as Map<String, dynamic>));
    }
  }
}
