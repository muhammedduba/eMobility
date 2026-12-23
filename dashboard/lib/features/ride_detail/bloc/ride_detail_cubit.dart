import 'dart:async';

import '../../../core/data/load/load_cubit.dart';
import '../../../core/data/network/result/result.dart';
import '../../rides/repositories/rides_services.dart';

class RideDetailCubit extends LoadCubit {
  RideDetailCubit(this.id) {
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (ride['active'] == true) load(silent: true);
    });
  }

  final int id;
  Timer? _timer;

  @override
  Map<String, Future<FinalResult> Function()> get calls => {RidesServices.rideName: () => RidesServices.ride(id)};

  Map<String, dynamic> get ride => of<Map<String, dynamic>>(RidesServices.rideName) ?? const {};

  /// [t, lat, lng, speed, battery] per point.
  List<List<double>> get track =>
      ((ride['track'] as List?) ?? const []).map((p) => (p as List).map((e) => (e as num).toDouble()).toList()).toList();

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
