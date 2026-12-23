import 'dart:async';

import '../../../core/data/load/load_cubit.dart';
import '../../../core/data/network/result/result.dart';
import '../repositories/overview_services.dart';

class OverviewCubit extends LoadCubit {
  OverviewCubit() {
    _timer = Timer.periodic(const Duration(seconds: 6), (_) => load(silent: true));
  }

  Timer? _timer;

  @override
  Map<String, Future<FinalResult> Function()> get calls => {
        OverviewServices.overviewName: OverviewServices.overview,
        OverviewServices.zonesName: OverviewServices.zones,
      };

  Map<String, dynamic> get overview => of<Map<String, dynamic>>(OverviewServices.overviewName) ?? const {};
  List<Map<String, dynamic>> get zones => listOf(OverviewServices.zonesName);

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
