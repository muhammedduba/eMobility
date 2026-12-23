part of 'qr_bloc.dart';

abstract class QREvent {
  const QREvent();
}

class ScanQr extends QREvent {
  ScanQr(this.qr);
  final ScooterQr qr;
}

class LoadNearby extends QREvent {}
