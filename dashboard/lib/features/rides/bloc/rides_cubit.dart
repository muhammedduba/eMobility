import 'dart:async';

import '../../../core/data/load/load_cubit.dart';
import '../../../core/data/network/result/result.dart';
import '../repositories/rides_services.dart';

class RidesCubit extends LoadCubit {
  RidesCubit({this.userId}) {
    _timer = Timer.periodic(const Duration(seconds: 8), (_) => load(silent: true));
  }

  final int? userId;
  Timer? _timer;

  @override
  Map<String, Future<FinalResult> Function()> get calls => {
        RidesServices.ridesName: () => RidesServices.rides(userId: userId),
      };

  List<Map<String, dynamic>> get rides => listOf(RidesServices.ridesName);

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
