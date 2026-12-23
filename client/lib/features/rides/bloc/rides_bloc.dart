import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/network/services/api/error_types.dart';
import '../../../core/data/network/services/parallel/parallel_model.dart';
import '../../../core/data/network/services/parallel/parallel_service.dart';
import '../repositories/rides_services.dart';

abstract class RidesEvent {}

class LoadRides extends RidesEvent {}

abstract class RidesState {}

class RidesLoading extends RidesState {}

class RidesLoaded extends RidesState {
  RidesLoaded(this.rides, this.stats);
  final List<Map<String, dynamic>> rides;
  final Map<String, dynamic> stats;
}

class RidesError extends RidesState {
  RidesError(this.error);
  final BaseError error;
}

class RidesBloc extends Bloc<RidesEvent, RidesState> {
  RidesBloc() : super(RidesLoading()) {
    on<LoadRides>((event, emit) async {
      emit(RidesLoading());
      final p = ParallelService(services: [
        ParallelModel(service: RidesServices.myRides(), name: RidesServices.myRidesName),
        ParallelModel(service: RidesServices.myStats(), name: RidesServices.myStatsName),
      ]);
      await p.getResults(minDuration: const Duration(milliseconds: 350));
      if (p.isServicesFailed()) {
        emit(RidesError(p.firstError().finalResult.error!));
        return;
      }
      emit(RidesLoaded(
        (p.dataOf(RidesServices.myRidesName) as List).cast<Map<String, dynamic>>(),
        p.dataOf(RidesServices.myStatsName) as Map<String, dynamic>,
      ));
    });
  }
}
