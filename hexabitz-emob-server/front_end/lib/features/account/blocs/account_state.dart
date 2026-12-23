part of 'account_bloc.dart';

abstract class AccountState {
  final int rebuildNUmber;
  const AccountState({this.rebuildNUmber = 0});
}

class AccountInitial extends AccountState {}

class AccountLoading extends AccountState {
  AccountLoading({int rebuildNUmber = 0}) : super(rebuildNUmber: rebuildNUmber);
}

class AccountLoaded extends AccountState {
  //final ClientModel clientModel;

  AccountLoaded({int rebuildNUmber = 0}) : super(rebuildNUmber: rebuildNUmber);
}

class AccountLoadError extends AccountState {
  final BaseError error;

  AccountLoadError({required this.error, int rebuildNUmber = 0})
      : super(rebuildNUmber: rebuildNUmber);
}
