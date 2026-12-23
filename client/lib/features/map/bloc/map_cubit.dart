import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/data/network/services/api/api_urls.dart';
import '../../../core/data/network/services/api/api_service.dart';
import '../../../core/data/network/services/parallel/parallel_model.dart';
import '../../../core/data/network/services/parallel/parallel_service.dart';

class MapData {
  const MapData({this.zones = const [], this.scooters = const [], this.loading = true, this.error});
  final List<Map<String, dynamic>> zones;
  final List<Map<String, dynamic>> scooters;
  final bool loading;
  final String? error;
}

/// Zones and the other scooters around, for the live map.
class MapCubit extends Cubit<MapData> {
  MapCubit() : super(const MapData());

  Future<void> load() async {
    final p = ParallelService(services: [
      ParallelModel(service: ApiService.sendRequest(url: ApiUrls.zones), name: 'zones'),
      ParallelModel(service: ApiService.sendRequest(url: ApiUrls.nearby), name: 'nearby'),
    ]);
    await p.getResults();
    if (p.isServicesFailed()) {
      emit(MapData(loading: false, error: p.firstError().finalResult.error!.msg));
      return;
    }
    emit(MapData(
      loading: false,
      zones: (p.dataOf('zones') as List).cast<Map<String, dynamic>>(),
      scooters: (p.dataOf('nearby') as List).cast<Map<String, dynamic>>(),
    ));
  }
}
