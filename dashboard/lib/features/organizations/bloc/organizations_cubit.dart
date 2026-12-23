import '../../../core/data/load/load_cubit.dart';
import '../../../core/data/network/result/result.dart';
import '../repositories/organizations_services.dart';

class OrganizationsCubit extends LoadCubit {
  @override
  Map<String, Future<FinalResult> Function()> get calls => {OrganizationsServices.orgsName: OrganizationsServices.orgs};

  List<Map<String, dynamic>> get orgs => listOf(OrganizationsServices.orgsName);
}
