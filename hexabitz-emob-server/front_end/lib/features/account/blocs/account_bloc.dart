import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/services/api/error_types.dart';
import '../../../core/services/parallel/parallel_model.dart';
import '../../../core/services/parallel/parallel_service.dart';
import '../../../core/services/storage_service.dart';
import '../../../core/settings/app_settings.dart';
import '../models/client_model.dart';
import '../repositories/account_services.dart';

part 'account_event.dart';
part 'account_state.dart';

class AccountBloc extends Bloc<AccountEvent, AccountState> {
  AccountBloc() : super(AccountInitial()) {
    on<SignIn>((event, emit) async {
      emit(AccountLoading());

      ParallelService parallelService = ParallelService(services: [
        ParallelModel(
            service: AccountServices.logIn(
              password: event.password,
              userName: event.userName,
            ),
            name: AccountServices.logInName),
      ]);
      var parallelServiceResult = await parallelService.getResults();
      if (parallelService.isServicesFailed()) {
        var errorItem = parallelServiceResult
            .firstWhere((element) => element.finalResult.hasError);
        emit(AccountLoadError(error: errorItem.finalResult.error!));
      } else {
        ClientModel clientModel = ClientModel.fromJson(parallelServiceResult
            .firstWhere((element) => element.name == AccountServices.logInName)
            .finalResult
            .responseData
            ?.data);
        StorageService().write("token", "clientModel.token!");
        StorageService()
            .write("clientModel", json.encode(clientModel.toJson()));
        AppSettings.token = "clientModel.token!";
        AppSettings.clientModel = clientModel;
        AppSettings.userType = clientModel.userRole!;
        emit(AccountLoaded());
      }
    });
  }
}
