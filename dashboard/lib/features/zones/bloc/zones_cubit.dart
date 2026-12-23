import '../../../core/data/load/load_cubit.dart';
import '../../../core/data/network/result/result.dart';
import '../repositories/zones_services.dart';

class ZonesCubit extends LoadCubit {
  @override
  Map<String, Future<FinalResult> Function()> get calls => {ZonesServices.zonesName: ZonesServices.zones};

  List<Map<String, dynamic>> get zones => listOf(ZonesServices.zonesName);
}
