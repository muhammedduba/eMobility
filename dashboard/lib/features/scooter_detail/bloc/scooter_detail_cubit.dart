import 'dart:async';

import '../../../core/data/load/load_cubit.dart';
import '../../../core/data/network/result/result.dart';
import '../repositories/scooter_detail_services.dart';

class ScooterDetailCubit extends LoadCubit {
  ScooterDetailCubit(this.id) {
    _timer = Timer.periodic(const Duration(seconds: 5), (_) => load(silent: true));
  }

  final int id;
  Timer? _timer;

  /// What the dashboard sent and what came back, newest first.
  final List<(DateTime, String, bool)> log = [];

  @override
  Map<String, Future<FinalResult> Function()> get calls => {
        ScooterDetailServices.scooterName: () => ScooterDetailServices.scooter(id),
        ScooterDetailServices.errorCodesName: ScooterDetailServices.errorCodes,
        ScooterDetailServices.orgsName: ScooterDetailServices.orgs,
      };

  Map<String, dynamic> get scooter => of<Map<String, dynamic>>(ScooterDetailServices.scooterName) ?? const {};
  List<Map<String, dynamic>> get errorCodes => listOf(ScooterDetailServices.errorCodesName);
  List<Map<String, dynamic>> get orgs => listOf(ScooterDetailServices.orgsName);

  void note(String what, bool ok) {
    log.insert(0, (DateTime.now(), what, ok));
    if (log.length > 8) log.removeLast();
  }

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
