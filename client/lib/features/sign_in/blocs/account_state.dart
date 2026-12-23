part of 'account_bloc.dart';

abstract class AccountState {
  const AccountState();
}

class AccountInitial extends AccountState {}

class AccountLoading extends AccountState {}

class AccountLoaded extends AccountState {
  AccountLoaded(this.client);
  final ClientModel client;
}

class AccountLoadError extends AccountState {
  AccountLoadError({required this.error});
  final BaseError error;
}
