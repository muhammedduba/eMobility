import '../../../core/data/load/load_cubit.dart';
import '../../../core/data/network/result/result.dart';
import '../repositories/riders_services.dart';

class RidersCubit extends LoadCubit {
  @override
  Map<String, Future<FinalResult> Function()> get calls => {
        RidersServices.usersName: RidersServices.users,
        RidersServices.orgsName: RidersServices.orgs,
      };

  List<Map<String, dynamic>> get users => listOf(RidersServices.usersName);
  List<Map<String, dynamic>> get orgs => listOf(RidersServices.orgsName);
}
