part of 'account_bloc.dart';

abstract class AccountEvent {
  const AccountEvent();
}

class SignIn extends AccountEvent {
  SignIn({required this.userName, required this.password});
  final String userName;
  final String password;
}

class Register extends AccountEvent {
  Register({required this.userName, required this.password, required this.firstName, required this.lastName});
  final String userName;
  final String password;
  final String firstName;
  final String lastName;
}
