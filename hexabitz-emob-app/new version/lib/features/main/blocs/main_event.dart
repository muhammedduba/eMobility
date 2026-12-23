part of 'main_bloc.dart';

abstract class MainEvent {
  const MainEvent();
}

class StartSession extends MainEvent {
  final int scooterId;

  StartSession({required this.scooterId});
}

class PostRead extends MainEvent {
  final ReadModel read;

  PostRead({required this.read});
}

class EndUserSession extends MainEvent {

  EndUserSession();
}
