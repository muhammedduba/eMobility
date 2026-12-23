part of 'main_bloc.dart';

abstract class MainState {
  const MainState({this.rebuildNumber = 0});

  /// 0 for states that change the whole page, 1 for background updates.
  final int rebuildNumber;
}

class MainInitial extends MainState {}

class MainLoading extends MainState {
  const MainLoading({super.rebuildNumber});
}

class MainLoaded extends MainState {
  const MainLoaded({super.rebuildNumber, this.zone, this.zoneCap});
  final Map<String, dynamic>? zone;
  final double? zoneCap;
}

class EndUserSessionSuccessfully extends MainState {
  const EndUserSessionSuccessfully(this.ride);
  final Map<String, dynamic> ride;
}

class MainLoadError extends MainState {
  const MainLoadError({required this.error, super.rebuildNumber});
  final BaseError error;
}
