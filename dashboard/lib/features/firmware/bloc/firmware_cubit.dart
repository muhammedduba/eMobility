import 'dart:async';

import '../../../core/data/load/load_cubit.dart';
import '../../../core/data/network/result/result.dart';
import '../repositories/firmware_services.dart';

class FirmwareCubit extends LoadCubit {
  FirmwareCubit() {
    _timer = Timer.periodic(const Duration(milliseconds: 1200), (_) {
      if (rollouts.any((r) => r['done'] != true)) load(silent: true);
    });
  }

  Timer? _timer;

  @override
  Map<String, Future<FinalResult> Function()> get calls => {
        FirmwareServices.releasesName: FirmwareServices.releases,
        FirmwareServices.rolloutsName: FirmwareServices.rollouts,
        FirmwareServices.scootersName: FirmwareServices.scooters,
      };

  List<Map<String, dynamic>> get releases => listOf(FirmwareServices.releasesName);
  List<Map<String, dynamic>> get rollouts => listOf(FirmwareServices.rolloutsName);
  List<Map<String, dynamic>> get scooters => listOf(FirmwareServices.scootersName);

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
