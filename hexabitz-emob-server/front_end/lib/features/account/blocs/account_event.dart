part of 'account_bloc.dart';

abstract class AccountEvent {
  const AccountEvent();
}

class SignIn extends AccountEvent {
  final String userName;
  final String password;

  SignIn({required this.userName, required this.password});
}

class ChangePassword extends AccountEvent {
  final String oldPassword;
  final String newPassword;

  ChangePassword({required this.oldPassword, required this.newPassword});
}

class ChangeCredentials extends AccountEvent {
  final String newUserName;
  final String newFirstName;
  final String newLastName;

  ChangeCredentials(
      {required this.newUserName,
      required this.newFirstName,
      required this.newLastName});
}
