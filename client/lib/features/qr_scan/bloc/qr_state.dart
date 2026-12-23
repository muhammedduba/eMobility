part of 'qr_bloc.dart';

abstract class QRState {
  const QRState();
}

class QRInitial extends QRState {}

class QRNearby extends QRState {
  const QRNearby(this.scooters, {this.error});
  final List<Map<String, dynamic>> scooters;
  final BaseError? error;
}

class QRLoading extends QRState {}

class QRLoaded extends QRState {
  QRLoaded(this.qr);
  final ScooterQr qr;
}

class QRLoadError extends QRState {
  QRLoadError({required this.error});
  final BaseError error;
}
