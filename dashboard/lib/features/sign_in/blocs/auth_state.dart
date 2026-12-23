part of 'auth_bloc.dart';

abstract class AuthState {
  const AuthState();
}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

class AuthDone extends AuthState {}

class AuthError extends AuthState {
  const AuthError(this.message);
  final String message;
}
