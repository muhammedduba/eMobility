part of 'qr_bloc.dart';

abstract class QREvent {
  const QREvent();
}

class ScanQr extends QREvent {
  final String organization;
  final String serialNumber;

  ScanQr({required this.organization, required this.serialNumber});
}