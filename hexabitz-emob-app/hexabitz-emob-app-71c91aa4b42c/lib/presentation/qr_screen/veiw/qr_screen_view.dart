import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';
import 'package:scooter_app/data/provider/ble_provider.dart';
import 'package:scooter_app/domain/models/models.dart';
import 'package:scooter_app/presentation/qr_connect_screen/view/qr_connect_view.dart';
import 'package:scooter_app/presentation/resources/assets_manager.dart';
import 'package:scooter_app/presentation/resources/color_manager.dart';
import 'package:scooter_app/presentation/resources/routes_manager.dart';
import 'package:scooter_app/presentation/resources/strings_manager.dart';
import 'package:scooter_app/presentation/resources/values_manager.dart';

class QrScreenView extends StatefulWidget {
  const QrScreenView({super.key});

  @override
  State<QrScreenView> createState() => _QrScreenViewState();
}

class _QrScreenViewState extends State<QrScreenView> {
  late MobileScannerController controller = MobileScannerController();
  Barcode? barcode;
  BarcodeCapture? capture;
  final macRegularExp = RegExp(r'[0-9a-fA-F:,\b]');
  bool isShowingDialog = false;
  bool _screenOpened = false;

  void _screenWasClosed() {
    _screenOpened = false;
  }

  Future<void> onDetect(BarcodeCapture barcode) async {
    if (!isShowingDialog && !_screenOpened) {
      capture = barcode;
      setState(() => this.barcode = barcode.barcodes.first);
      try {
        print(this.barcode!.displayValue);
        Map<String, dynamic> jsonScooter =
            jsonDecode(this.barcode!.displayValue ?? '');
        print(jsonScooter);
        var scooterFromBarcode =
            ScooterQrModel.fromJson(this.barcode!.displayValue ?? '');
        if (macRegularExp.hasMatch(scooterFromBarcode.macAdress) ||
            scooterFromBarcode.password.isNotEmpty ||
            scooterFromBarcode.scooterName.isNotEmpty) {
          print('correct mac');
          _screenOpened = true;
          Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => QrConnectScreen(
                    qrObject: scooterFromBarcode,
                    screenClosed: _screenWasClosed),
              ));
        } else {
          _screenOpened = false;
          _showInvalidCodeDialog(this.barcode!.displayValue ?? '');
        }
      } catch (e) {
        _screenOpened = false;
        _showInvalidCodeDialog(this.barcode!.displayValue ?? '');
      }
    }
  }

  void _showInvalidCodeDialog(String code) {
    isShowingDialog = true;
    showDialog(
      barrierDismissible: false,
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSize.s14)),
        elevation: AppSize.s1_5,
        backgroundColor: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.secondary,
            shape: BoxShape.rectangle,
            borderRadius: BorderRadius.circular(AppSize.s14),
            boxShadow: const [BoxShadow(color: Colors.black26)],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                  height: AppSize.s80,
                  width: AppSize.s80,
                  child: LottieBuilder.asset(JsonAssets.warning)),
              Text(
                AppStrings.invalidQr.tr(),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal: AppPadding.p50, vertical: AppPadding.p4),
                child: Divider(
                  thickness: AppSize.s1_5,
                  color: ColorManager.dividerGrey,
                ),
              ),
              ElevatedButton(
                  onPressed: () {
                    isShowingDialog = false;
                    Navigator.of(context).pop();
                  },
                  child: Text(
                    AppStrings.ok.tr(),
                    style: Theme.of(context)
                        .textTheme
                        .headlineMedium!
                        .copyWith(color: ColorManager.white),
                  ))
            ],
          ),
        ),
      ),
    );
  }

  MobileScannerArguments? arguments;

  @override
  Widget build(BuildContext context) {
    final scanWindow = Rect.fromCenter(
      center: MediaQuery.of(context).size.center(Offset.zero),
      width: 200,
      height: 200,
    );
    final appbar = AppBar(
      title: Text(
        AppStrings.qrScanner.tr(),
        style: Theme.of(context).textTheme.headlineLarge,
      ),
      actions: [
        IconButton(
          color: Colors.white,
          icon: ValueListenableBuilder(
            valueListenable: controller.torchState,
            builder: (context, state, child) {
              switch (state as TorchState) {
                case TorchState.off:
                  return const Icon(Icons.flash_off_rounded,
                      color: Colors.grey);
                case TorchState.on:
                  return const Icon(Icons.flash_on_rounded,
                      color: Colors.yellow);
              }
            },
          ),
          iconSize: 32.0,
          onPressed: () => controller.toggleTorch(),
        ),
      ],
    );
    final bleProvider = Provider.of<BleProvider>(context);
    //final size = MediaQuery.of(context).size;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.background,
      appBar: appbar,
      body: _getContentWidget(context, bleProvider, scanWindow),
    );
  }

  Widget _getContentWidget(
      BuildContext context, BleProvider bleProvider, Rect scanWindow) {
    return Center(
        child: Stack(
      fit: StackFit.expand,
      children: [
        MobileScanner(
          fit: BoxFit.cover,
          scanWindow: scanWindow,
          controller: controller,
          onScannerStarted: (arguments) {
            setState(() {
              this.arguments = arguments;
            });
          },
          onDetect: onDetect,
        ),
        if (barcode != null && barcode?.corners != null && arguments != null)
          CustomPaint(
            painter: BarcodeOverlay(
              barcode: barcode!,
              arguments: arguments!,
              boxFit: BoxFit.contain,
              capture: capture!,
            ),
          ),
        CustomPaint(
          painter: ScannerOverlay(scanWindow),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Container(
            alignment: Alignment.bottomCenter,
            height: 100,
            color: Colors.black.withOpacity(0.4),
            child: Center(
              child: SizedBox(
                //width: MediaQuery.of(context).size.width - 120,
                //height: 50,
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: AppPadding.p8),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Text(
                        AppStrings.scanToEnableText.tr(),
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium!
                            .copyWith(
                              color: Colors.white,
                            ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          SizedBox(
                            width: AppSize.s100,
                            child: Image.asset(
                              ImageAssets.hexaLogoHrz,
                              fit: BoxFit.fitWidth,
                            ),
                          ),
                          SizedBox(
                            width: AppSize.s100,
                            child: Image.asset(
                              ImageAssets.moreTechLogoNoBackground,
                              fit: BoxFit.fitWidth,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned.fromRect(
          rect: scanWindow,
          child: CustomPaint(
            foregroundPainter: BorderPainter(),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Container(
                color: Colors.blue.withOpacity(0.2),
              ),
            ),
          ),
        ),
        Positioned.fromRect(
          rect: scanWindow,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LottieBuilder.asset(
              JsonAssets.scanLine,
              frameRate: FrameRate.max,
              fit: BoxFit.fill,
              repeat: true,
            ),
          ),
        )
      ],
    ));
  }
}

class ScannerOverlay extends CustomPainter {
  ScannerOverlay(this.scanWindow);

  final Rect scanWindow;

  @override
  void paint(Canvas canvas, Size size) {
    final backgroundPath = Path()..addRect(Rect.largest);
    final cutoutPath = Path()
      ..addRRect(RRect.fromRectAndRadius(scanWindow, Radius.circular(20)));

    final backgroundPaint = Paint()
      ..color = Colors.black.withOpacity(0.65)
      ..style = PaintingStyle.fill
      ..blendMode = BlendMode.dstOut;

    final backgroundWithCutout = Path.combine(
      PathOperation.difference,
      backgroundPath,
      cutoutPath,
    );
    canvas.drawPath(backgroundWithCutout, backgroundPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}

class BarcodeOverlay extends CustomPainter {
  BarcodeOverlay({
    required this.barcode,
    required this.arguments,
    required this.boxFit,
    required this.capture,
  });

  final BarcodeCapture capture;
  final Barcode barcode;
  final MobileScannerArguments arguments;
  final BoxFit boxFit;

  @override
  void paint(Canvas canvas, Size size) {
    if (barcode.corners == null) return;
    final adjustedSize = applyBoxFit(boxFit, arguments.size, size);

    double verticalPadding = size.height - adjustedSize.destination.height;
    double horizontalPadding = size.width - adjustedSize.destination.width;
    if (verticalPadding > 0) {
      verticalPadding = verticalPadding / 2;
    } else {
      verticalPadding = 0;
    }

    if (horizontalPadding > 0) {
      horizontalPadding = horizontalPadding / 2;
    } else {
      horizontalPadding = 0;
    }

    final ratioWidth =
        (Platform.isIOS ? capture.width! : arguments.size.width) /
            adjustedSize.destination.width;
    final ratioHeight =
        (Platform.isIOS ? capture.height! : arguments.size.height) /
            adjustedSize.destination.height;

    final List<Offset> adjustedOffset = [];
    for (final offset in barcode.corners!) {
      adjustedOffset.add(
        Offset(
          offset.dx / ratioWidth + horizontalPadding,
          offset.dy / ratioHeight + verticalPadding,
        ),
      );
    }
    final cutoutPath = Path()..addPolygon(adjustedOffset, true);

    final backgroundPaint = Paint()
      ..color = Colors.red.withOpacity(0.3)
      ..style = PaintingStyle.fill
      ..blendMode = BlendMode.dstOut;

    canvas.drawPath(cutoutPath, backgroundPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}

class BorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    double sh = size.height; // for convenient shortage
    double sw = size.width; // for convenient shortage
    double cornerSide = sh * 0.1; // desirable value for corners side

    Paint paint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    Path path = Path()
      ..moveTo(cornerSide, 0)
      ..quadraticBezierTo(0, 0, 0, cornerSide)
      ..moveTo(0, sh - cornerSide)
      ..quadraticBezierTo(0, sh, cornerSide, sh)
      ..moveTo(sw - cornerSide, sh)
      ..quadraticBezierTo(sw, sh, sw, sh - cornerSide)
      ..moveTo(sw, cornerSide)
      ..quadraticBezierTo(sw, 0, sw - cornerSide, 0);

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(BorderPainter oldDelegate) => false;

  @override
  bool shouldRebuildSemantics(BorderPainter oldDelegate) => false;
}

class BorderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    double sh = size.height; // for convenient shortage
    double sw = size.width; // for convenient shortage
    double cornerSide = sh * 0.1;

    Path path = Path()
      ..moveTo(cornerSide, 0)
      ..quadraticBezierTo(0, 0, 0, cornerSide)
      ..moveTo(0, sh - cornerSide)
      ..quadraticBezierTo(0, sh, cornerSide, sh)
      ..moveTo(sw - cornerSide, sh)
      ..quadraticBezierTo(sw, sh, sw, sh - cornerSide)
      ..moveTo(sw, cornerSide)
      ..quadraticBezierTo(sw, 0, sw - cornerSide, 0);
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
