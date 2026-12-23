import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:emob_core/emob_core.dart' show UserRole;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/app/app_preferences.dart';
import '../../../core/app/app_settings.dart';
import '../../../core/app/di.dart';
import '../../../core/data/network/services/parallel/parallel_model.dart';
import '../../../core/data/network/services/parallel/parallel_service.dart';
import '../repositories/auth_services.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc() : super(AuthInitial()) {
    on<SignIn>((event, emit) async {
      emit(AuthLoading());
      final p = ParallelService(services: [
        ParallelModel(
            service: AuthServices.logIn(userName: event.userName, password: event.password),
            name: AuthServices.logInName),
      ]);
      await p.getResults(minDuration: const Duration(milliseconds: 600));
      if (p.isServicesFailed()) {
        emit(AuthError(p.firstError().finalResult.error!.msg));
        return;
      }
      final user = p.dataOf(AuthServices.logInName) as Map<String, dynamic>;
      if (!UserRole.canManage((user['userRole'] as num?)?.toInt() ?? 0)) {
        emit(AuthError('rider_cannot_manage'.tr()));
        return;
      }
      AppSettings.user = user;
      AppSettings.token = user['token'] as String? ?? '';
      await instance<AppPreferences>().saveSession();
      emit(AuthDone());
    });
  }
}
