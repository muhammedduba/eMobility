import '../../../core/data/load/load_cubit.dart';
import '../../../core/data/network/result/result.dart';
import '../repositories/fleet_services.dart';

class FleetCubit extends LoadCubit {
  @override
  Map<String, Future<FinalResult> Function()> get calls => {
        FleetServices.scootersName: FleetServices.scooters,
        FleetServices.orgsName: FleetServices.orgs,
        FleetServices.zonesName: FleetServices.zones,
      };

  List<Map<String, dynamic>> get scooters => listOf(FleetServices.scootersName);
  List<Map<String, dynamic>> get orgs => listOf(FleetServices.orgsName);
  List<Map<String, dynamic>> get zones => listOf(FleetServices.zonesName);
}
