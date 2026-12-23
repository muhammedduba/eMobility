part of 'dashboard_bloc.dart';

abstract class DashboardEvent {}

class FetchDashboardData extends DashboardEvent {
  FetchDashboardData();
}

class FetchScooterData extends DashboardEvent {
  FetchScooterData();
}


