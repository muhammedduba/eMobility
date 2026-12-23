part of 'main_bloc.dart';

abstract class MainEvent {
  const MainEvent();
}

class StartSession extends MainEvent {
  StartSession({required this.scooterId});
  final int scooterId;
}

class PostRead extends MainEvent {
  PostRead({required this.read});
  final ReadModel read;
}

class EndUserSession extends MainEvent {}
