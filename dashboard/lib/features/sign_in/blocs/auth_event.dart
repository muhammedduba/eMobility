part of 'auth_bloc.dart';

abstract class AuthEvent {
  const AuthEvent();
}

class SignIn extends AuthEvent {
  const SignIn({required this.userName, required this.password});
  final String userName;
  final String password;
}
