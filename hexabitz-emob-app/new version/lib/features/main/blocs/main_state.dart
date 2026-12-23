part of 'main_bloc.dart';

abstract class MainState {
  final int rebuildNUmber;
  const MainState({this.rebuildNUmber = 0});
}

class MainInitial extends MainState {}

class MainLoading extends MainState {
  MainLoading({int rebuildNUmber = 0}) : super(rebuildNUmber: rebuildNUmber);
}

class MainLoaded extends MainState {
  //final ClientModel clientModel;

  MainLoaded({int rebuildNUmber = 0}) : super(rebuildNUmber: rebuildNUmber);
}

class EndUserSessionSuccessfully extends MainState {
  //final ClientModel clientModel;

  EndUserSessionSuccessfully({int rebuildNUmber = 0}) : super(rebuildNUmber: rebuildNUmber);
}

class MainLoadError extends MainState {
  final BaseError error;

  MainLoadError({required this.error, int rebuildNUmber = 0})
      : super(rebuildNUmber: rebuildNUmber);
}
