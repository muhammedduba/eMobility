import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/app/app_preferences.dart';
import '../../../core/app/app_settings.dart';
import '../../../core/app/di.dart';
import '../../../core/data/network/result/result.dart';
import '../../../core/data/network/services/api/error_types.dart';
import '../../../core/data/network/services/parallel/parallel_model.dart';
import '../../../core/data/network/services/parallel/parallel_service.dart';
import '../models/client_model.dart';
import '../repositories/account_services.dart';

part 'account_event.dart';
part 'account_state.dart';

class AccountBloc extends Bloc<AccountEvent, AccountState> {
  AccountBloc() : super(AccountInitial()) {
    on<SignIn>((event, emit) => _run(
        emit, AccountServices.logInName, AccountServices.logIn(userName: event.userName, password: event.password)));
    on<Register>((event, emit) => _run(
        emit,
        AccountServices.registerName,
        AccountServices.register(
            userName: event.userName, password: event.password, firstName: event.firstName, lastName: event.lastName)));
  }

  Future<void> _run(Emitter<AccountState> emit, String name, Future<FinalResult> call) async {
    emit(AccountLoading());
    final p = ParallelService(services: [ParallelModel(service: call, name: name)]);
    await p.getResults(minDuration: const Duration(milliseconds: 500));
    if (p.isServicesFailed()) {
      emit(AccountLoadError(error: p.firstError().finalResult.error!));
      return;
    }
    final client = ClientModel.fromJson(p.dataOf(name) as Map<String, dynamic>);
    AppSettings.clientModel = client;
    AppSettings.token = client.token ?? '';
    AppSettings.userId = client.userId ?? 0;
    AppSettings.userType = client.userRole ?? 0;
    await instance<AppPreferences>().saveClient(client);
    emit(AccountLoaded(client));
  }
}
