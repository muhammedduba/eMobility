part of 'dashboard_bloc.dart';

abstract class DashboardState {
  final bool rebuild;

  const DashboardState({this.rebuild = true});
}

class DashboardInitialState extends DashboardState {}

class DashboardLoadingState extends DashboardState {
  const DashboardLoadingState({bool rebuild = true}) : super(rebuild: rebuild);
}

class DashboardFailureState extends DashboardState {
  final BaseError error;

  const DashboardFailureState({required this.error, bool rebuild = true})
      : super(rebuild: rebuild);
}

class DashboardSuccessState extends DashboardState {
  final DashboardModel dashboardModel;
  const DashboardSuccessState({ required this.dashboardModel,bool rebuild = true})
      : super(rebuild: rebuild);
}

class DashboardEmptyState extends DashboardState {
  const DashboardEmptyState({bool rebuild = false}) : super(rebuild: rebuild);
}

class DashboardLoadedState extends DashboardState {
  final bool isSuccess;

  const DashboardLoadedState(
      {required this.isSuccess, bool rebuild = false})
      : super(rebuild: rebuild);
}

class FetchScooterDataSuccessState extends DashboardState {
  final bool isSuccess;

  const FetchScooterDataSuccessState(
      {required this.isSuccess, bool rebuild = false})
      : super(rebuild: rebuild);
}
