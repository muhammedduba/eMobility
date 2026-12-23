part of 'qr_bloc.dart';

abstract class QRState {
  final int rebuildNUmber;
  const QRState({this.rebuildNUmber = 0});
}

class QRInitial extends QRState {}

class QRLoading extends QRState {
  QRLoading({int rebuildNUmber = 0}) : super(rebuildNUmber: rebuildNUmber);
}

class QRLoaded extends QRState {
  QRLoaded({int rebuildNUmber = 0}) : super(rebuildNUmber: rebuildNUmber);
}

class QRLoadError extends QRState {
  final BaseError error;

  QRLoadError({required this.error, int rebuildNUmber = 0})
      : super(rebuildNUmber: rebuildNUmber);
}
