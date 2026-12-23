import 'dart:async';

import '../../../core/data/live/fleet_live.dart';
import '../../../core/data/load/load_cubit.dart';
import '../../../core/data/network/result/result.dart';
import '../repositories/alerts_services.dart';

class AlertsCubit extends LoadCubit {
  AlertsCubit(this.live) {
    _sub = live.eventStream.where((e) => e['type'] == 'alert').listen((_) => load(silent: true));
  }

  final FleetLive live;
  StreamSubscription? _sub;

  @override
  Map<String, Future<FinalResult> Function()> get calls => {AlertsServices.alertsName: AlertsServices.alerts};

  List<Map<String, dynamic>> get alerts => listOf(AlertsServices.alertsName);

  @override
  Future<void> load({bool silent = false}) async {
    await super.load(silent: silent);
    if (!isClosed && state.ready) live.setUnread(alerts.where((a) => a['read'] != true).length);
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
