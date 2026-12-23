import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:scooter_app/core/app/extensions.dart';
import 'package:scooter_app/core/app/shared_widgets.dart';
import 'package:scooter_app/core/data/provider/ble_provider.dart';
import 'package:scooter_app/features/resources/assets_manager.dart';
import 'package:scooter_app/features/resources/color_manager.dart';
import 'package:scooter_app/features/resources/strings_manager.dart';
import 'package:scooter_app/features/resources/values_manager.dart';
import 'package:syncfusion_flutter_gauges/gauges.dart';

class StatusScreenView extends StatefulWidget {
  const StatusScreenView({super.key});

  @override
  State<StatusScreenView> createState() => _StatusScreenViewState();
}

class _StatusScreenViewState extends State<StatusScreenView> {
  var errorCode = '0.0';
  var battPercentage = '0.0';
  var actualMil = '0.0';
  var predMil = '0.0';
  var currentSpeed = '0.0';
  var totalRidMil = '0.0';
  var totalRunTim = '0.0';
  var totalRidTim = '0.0';
  var bodyTemp = '0.0';
  var mosTemp = '0.0';
  var driverVolt = '0.0';
  var motorCurrent = '0.0';
  var avgSpeed = '0.0';
  var lockState = '0.0';
  var speedLimit = '0.0';
  var fullSpeed = '0.0';
  var scooterPower = '0.0';
  var ridMil = '0.0';
  var roll = '0.0';
  var pitch = '0.0';
  var ridTim = '0.0';
  var runTim = '0.0';
  var battCapacity = '0.0';
  var totalBattCapacity = '0.0';
  var battDesignVoltage = '0.0';
  var battCycleTimes = '0.0';
  var battChargeTimes = '0.0';
  var battChargeCap = '0.0';
  var battOverDischrgeTimes = '0.0';
  var battOverflowingTimes = '0.0';
  var battRemainingCapacity = '0.0';
  var battRemainingCapacityPercentage = '0.0';
  var battCurrent = '0.0';
  var battVolt = '0.0';
  var battTempS1 = '0.0';
  var battTempS2 = '0.0';
  var battCapCulo = '0.0';
  var battCapVol = '0.0';
  var battHealth = '0.0';
  var battCoreVolt1 = '0.0';
  var battCoreVolt2 = '0.0';
  var battCoreVolt3 = '0.0';
  var battCoreVolt4 = '0.0';
  var battCoreVolt5 = '0.0';
  var battCoreVolt6 = '0.0';
  var battCoreVolt7 = '0.0';
  var battCoreVolt8 = '0.0';
  var battCoreVolt9 = '0.0';
  var battCoreVolt10 = '0.0';
  String batteryCalculatedDrainCapacity = '0';
  // double speed = 0.0;
  // double avgSpeed = 0.0;
  // double xAngle = 0.0;
  // double yAngle = 0.0;
  // double currentMilage = 0.0;
  // double remainingMilage = 0.0;
  // String rideTime = '0:0';
  // String upTime = '0:0';
  // double bodyTemp = 0.0;
  // int errorCode = 0;
  // double driverVolt = 0.0;
  // double motorCurrent = 0.0;

  Color _getAnglePointerColor(double angle) {
    if (angle <= -60 || angle >= 60) {
      return ColorManager.lightRed;
    } else if (angle <= -20 && angle > -60 || angle >= 20 && angle < 60) {
      return ColorManager.lightOrange;
    } else {
      return ColorManager.lightGreen;
    }
  }

  void setVals(List<num> params) {
    print("<<<<<<<<<<<<<${params[6]}>>>>>>>>>>>>>");
//
    /*var tempUpTime = DateTime.fromMillisecondsSinceEpoch(params[20].toInt());
    var tempRideTime = DateTime.fromMillisecondsSinceEpoch(params[21].toInt());
    var tempUpTimeTotal =
        DateTime.fromMillisecondsSinceEpoch(params[6].toInt());
    var tempRideTimeTotal =
        DateTime.fromMillisecondsSinceEpoch(params[7].toInt());*/
    Duration tempUpTime=Duration(seconds: params[20].toInt());
    Duration tempRideTime=Duration(seconds: params[21].toInt());
    Duration tempUpTimeTotal=Duration(seconds: params[6].toInt());
    Duration tempRideTimeTotal=Duration(seconds: params[7].toInt());
    errorCode = params[0].toInt().toString();
    battPercentage = params[1].toInt().toString();
    actualMil = params[2].toInt().toString();
    predMil = params[3].toInt().toString();
    currentSpeed = params[4].toDouble().toStringAsFixed(2);
    totalRidMil = params[5].toInt().toString();
    totalRunTim =
        '${tempUpTimeTotal.inDaysRest!=0?(tempUpTimeTotal.inDaysRest.toString().padRight(2,':')):''}${tempUpTimeTotal.inHoursRest}:${tempUpTimeTotal.inMinutesRest}:${tempUpTimeTotal.inSecondsRest}';
    totalRidTim =
        '${tempRideTimeTotal.inDaysRest!=0?(tempRideTimeTotal.inDaysRest.toString().padRight(2,':')):''}${tempRideTimeTotal.inHoursRest}:${tempRideTimeTotal.inMinutesRest}:${tempRideTimeTotal.inSecondsRest}';
    bodyTemp = params[8].toDouble().toString();
    mosTemp = params[9].toInt().toString();
    driverVolt = params[10].toInt().toString();
    motorCurrent = params[11].toInt().toString();
    avgSpeed = params[12].toInt().toString();
    lockState = params[13].toInt().toString();
    speedLimit = params[14].toInt().toString();
    fullSpeed = params[15].toInt().toString();
    scooterPower = params[16].toInt().toString();
    ridMil = params[17].toInt().toString();
    roll = params[18].toDouble().toStringAsFixed(2);
    pitch = params[19].toDouble().toStringAsFixed(2);
    ridTim =
        '${tempRideTime.inDaysRest!=0?(tempRideTime.inDaysRest.toString().padRight(2,':')):''}${tempRideTime.inHoursRest}:${tempRideTime.inMinutesRest}:${tempRideTime.inSecondsRest}';
    runTim = '${tempUpTime.inHoursRest}:${tempUpTime.inMinutesRest}:${tempUpTime.inSecondsRest}';
    battCapacity = params[22].toInt().toString();
    totalBattCapacity = params[23].toInt().toString();
    battDesignVoltage = params[24].toInt().toString();
    battCycleTimes = params[25].toInt().toString();
    battChargeTimes = params[26].toInt().toString();
    battChargeCap = params[27].toInt().toStringAsFixed(2);
    battOverDischrgeTimes = params[28].toInt().toString();
    battOverflowingTimes = params[29].toInt().toString();
    battRemainingCapacity = params[30].toInt().toString();
    battRemainingCapacityPercentage = params[31].toInt().toStringAsFixed(2);
    battCurrent = params[32].toDouble().toStringAsFixed(2);
    battVolt = params[33].toDouble().toStringAsFixed(2);
    battTempS1 = params[34].toDouble().toStringAsFixed(2);
    battTempS2 = params[35].toDouble().toStringAsFixed(2);
    battCapCulo = params[36].toInt().toStringAsFixed(2);
    battCapVol = params[37].toInt().toString();
    battHealth = params[38].toInt().toString();
    battCoreVolt1 = params[39].toDouble().toStringAsFixed(2);
    battCoreVolt2 = params[40].toDouble().toStringAsFixed(2);
    battCoreVolt3 = params[41].toDouble().toStringAsFixed(2);
    battCoreVolt4 = params[42].toDouble().toStringAsFixed(2);
    battCoreVolt5 = params[43].toDouble().toStringAsFixed(2);
    battCoreVolt6 = params[44].toDouble().toStringAsFixed(2);
    battCoreVolt7 = params[45].toDouble().toStringAsFixed(2);
    battCoreVolt8 = params[46].toDouble().toStringAsFixed(2);
    battCoreVolt9 = params[47].toDouble().toStringAsFixed(2);
    battCoreVolt10 = params[48].toDouble().toStringAsFixed(2);
    batteryCalculatedDrainCapacity = params[51].toDouble().toStringAsFixed(2);
  }

  double angleNormalization(double val) {
    if (val > 1) {
      val = 1;
    } else if (val < -1) {
      val = -1;
    }
    return (val * 90);
  }

  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    final bleProvider = Provider.of<BleProvider>(context);
    final size = MediaQuery.of(context).size;
    return Scaffold(
        appBar: AppBar(
          backgroundColor:
              Theme.of(context).colorScheme.background.withOpacity(0.3),
          title: Text(
            AppStrings.status.tr(),
            style: Theme.of(context).textTheme.headlineLarge,
          ), // You can add title here
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios, color: ColorManager.primary),
            onPressed: () => Navigator.of(context).pop(),
          ),
          //You can make this transparent
          elevation: 0.0, //No shadow
        ),
        backgroundColor: Theme.of(context).colorScheme.background,
        body: _getContentWidget(bleProvider, size));
  }

  Widget _getContentWidget(BleProvider bleProvider, Size size) {
    return Padding(
      padding: const EdgeInsets.only(
          bottom: AppPadding.p8, left: AppPadding.p4, right: AppPadding.p4),
      child: SingleChildScrollView(
        child: Column(
          children: [
            Card(
              elevation: AppSize.s4,
              shape: RoundedRectangleBorder(
                borderRadius: const BorderRadius.all(
                  Radius.circular(AppSize.s12),
                ),
                side: BorderSide(
                    color: ColorManager.primary, width: AppSize.s1_5),
              ),
              child: Container(
                //width: double.infinity,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.secondary,
                  borderRadius: const BorderRadius.all(
                    Radius.circular(AppSize.s12),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: const BorderRadius.all(
                    Radius.circular(AppSize.s12),
                  ),
                  child: StreamBuilder<List<num>>(
                    stream: bleProvider.outputState,
                    builder: (context, snapshot) {
                      if (snapshot.data != null) {
                        print(">>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>");
                        setVals(snapshot.data!);
                      }
                      return SingleChildScrollView(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppPadding.p20,
                                  vertical: AppPadding.p12,
                                ),
                                child: _sfSpeedGaugeWidget()),
                            Padding(
                              padding: const EdgeInsets.only(
                                left: AppPadding.p40,
                                right: AppPadding.p40,
                                bottom: AppPadding.p8,
                                top: AppPadding.p20,
                              ),
                              child: Divider(
                                thickness: AppSize.s1_5,
                                color: ColorManager.dividerGrey,
                              ),
                            ),
                            Text(AppStrings.scooterAngle.tr(),
                                style:
                                    Theme.of(context).textTheme.headlineMedium),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  vertical: AppPadding.p20),
                              child: SizedBox(
                                child: Column(
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        SizedBox(
                                          height: size.height * 0.3,
                                          //width: 50,
                                          child:
                                              _sfLiniarVerticalAngleGaugeWidget(),
                                        ),
                                        SizedBox(
                                            height: size.height * 0.3,
                                            child: Image(
                                                image: AssetImage(
                                                    ImageAssets.axis))),
                                        SizedBox(
                                          height: 20,
                                        ),
                                        SizedBox(
                                          width: size.width * 0.5,
                                          child: _sfLiniarAngleGaugeWidget(),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Padding(
                                          padding: const EdgeInsets.all(
                                              AppPadding.p8),
                                          child: SizedBox(
                                            width: size.width * 0.3,
                                            child: Text(
                                              'pitch (Y): $pitch\u00B0',
                                              textAlign: TextAlign.center,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .headlineSmall,
                                            ),
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.all(
                                              AppPadding.p8),
                                          child: SizedBox(
                                            width: size.width * 0.5,
                                            child: Text(
                                              'roll(X): $roll\u00B0',
                                              textAlign: TextAlign.center,
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .headlineSmall,
                                            ),
                                          ),
                                        )
                                      ],
                                    )
                                  ],
                                ),
                              ),
                            ),
                            SizedBox(height: 20),
                            _getDetailsParametersWidget(bleProvider, size),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sfAngleGaugeWidget() {
    return SizedBox(
        height: AppSize.s220,
        //width: AppSize.s200,
        child: SfRadialGauge(
          title: GaugeTitle(
              text: AppStrings.scooterAngle.tr(),
              textStyle: Theme.of(context).textTheme.headlineMedium),
          axes: <RadialAxis>[
            RadialAxis(
                showAxisLine: false,
                ticksPosition: ElementsPosition.outside,
                labelsPosition: ElementsPosition.outside,
                startAngle: 180,
                endAngle: 0,
                canScaleToFit: true,
                useRangeColorForAxis: true,
                interval: 10,
                minimum: -90,
                maximum: 90,
                axisLabelStyle: const GaugeTextStyle(
                    fontWeight: FontWeight.w500, fontSize: 12),
                majorTickStyle: const MajorTickStyle(
                    length: 0.15,
                    lengthUnit: GaugeSizeUnit.factor,
                    thickness: 1),
                minorTicksPerInterval: 4,
                labelOffset: 15,
                minorTickStyle: const MinorTickStyle(
                    length: 0.04,
                    lengthUnit: GaugeSizeUnit.factor,
                    thickness: 1),
                ranges: <GaugeRange>[
                  GaugeRange(
                      startValue: -90,
                      endValue: -60,
                      color: ColorManager.lightRed, //Color(0xFFF8B195),
                      sizeUnit: GaugeSizeUnit.factor,
                      rangeOffset: 0.06,
                      startWidth: 0.15,
                      endWidth: 0.10),
                  GaugeRange(
                      startValue: -60,
                      endValue: -20,
                      color: ColorManager.lightOrange, //Color(0xFFF8B195),
                      sizeUnit: GaugeSizeUnit.factor,
                      rangeOffset: 0.06,
                      startWidth: 0.10,
                      endWidth: 0.10),
                  GaugeRange(
                      startValue: -20,
                      endValue: 20,
                      rangeOffset: 0.06,
                      sizeUnit: GaugeSizeUnit.factor,
                      color: ColorManager.lightGreen, // Color(0xFFC06C84),
                      startWidth: 0.10,
                      endWidth: 0.10),
                  GaugeRange(
                      startValue: 20,
                      endValue: 60,
                      color: ColorManager.lightOrange, //Color(0xFFF8B195),
                      sizeUnit: GaugeSizeUnit.factor,
                      rangeOffset: 0.06,
                      startWidth: 0.10,
                      endWidth: 0.10),
                  GaugeRange(
                    startValue: 60,
                    endValue: 90,
                    rangeOffset: 0.06,
                    sizeUnit: GaugeSizeUnit.factor,
                    color: ColorManager.lightRed, //Color(0xFF355C7D),
                    startWidth: 0.10,
                    endWidth: 0.15,
                  ),
                ],
                pointers: <GaugePointer>[
                  NeedlePointer(
                    value: double.parse(roll),
                    enableAnimation: true,
                    animationType: AnimationType.bounceOut,
                    needleColor:
                        Theme.of(context).textTheme.headlineSmall!.color,
                    knobStyle: KnobStyle(color: ColorManager.darkGrey),
                  ),
                ],
                annotations: <GaugeAnnotation>[
                  GaugeAnnotation(
                      widget: Padding(
                        padding: const EdgeInsets.only(left: 1),
                        child: Text(
                          '$roll\u00B0',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                      ),
                      angle: 90,
                      positionFactor: 0.25)
                ])
          ],
        ));
  }

  Widget _getDetailsParametersWidget(BleProvider bleProvider, Size size) {
    return Padding(
      padding: const EdgeInsets.only(left: AppPadding.p4, right: AppPadding.p4),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          getCardTitle('Details', context),
          const SizedBox(height: AppSize.s12),
          Container(
            //width: double.infinity,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.secondary,
              borderRadius: const BorderRadius.all(
                Radius.circular(AppSize.s12),
              ),
            ),
            child: ClipRRect(
                borderRadius: const BorderRadius.all(
                  Radius.circular(AppSize.s12),
                ),
                child: Padding(
                  padding: const EdgeInsets.only(top: AppPadding.p12),
                  child: Column(
                    children: [
                      parameterTile('errorCode :', errorCode),
                      parameterTile('battPercentage :', battPercentage),
                      parameterTile('actualMil :', actualMil),
                      parameterTile('predMil :', predMil),
                      parameterTile('currentSpeed :', currentSpeed),
                      parameterTile('totalRidMil :', totalRidMil),
                      parameterTile('totalRunTim :', totalRunTim),
                      parameterTile('totalRidTim :', totalRidTim),
                      parameterTile('bodyTemp :', bodyTemp),
                      parameterTile('mosTemp :', mosTemp),
                      parameterTile('driverVolt :', driverVolt),
                      parameterTile('motorCurrent :', motorCurrent),
                      parameterTile('avgSpeed :', avgSpeed),
                      parameterTile('lockState :', lockState),
                      parameterTile('speedLimit :', speedLimit),
                      parameterTile('fullSpeed :', fullSpeed),
                      parameterTile('scooterPower :', scooterPower),
                      parameterTile('ridMil :', ridMil),
                      parameterTile('roll :', roll),
                      parameterTile('pitch :', pitch),
                      parameterTile('ridTim :', ridTim),
                      parameterTile('runTim :', runTim),
                      parameterTile('battCapacity :', battCapacity),
                      parameterTile('totalBattCapacity :', totalBattCapacity),
                      parameterTile('battDesignVoltage :', battDesignVoltage),
                      parameterTile('Number of full charges :', battCycleTimes),
                      parameterTile('Number of charges :', battChargeTimes),
                      parameterTile('battChargeCap :', battChargeCap),
                      parameterTile(
                          'battOverDischrgeTimes :', battOverDischrgeTimes),
                      parameterTile(
                          'battOverflowingTimes :', battOverflowingTimes),
                      parameterTile(
                          'battRemainingCapacity :', battRemainingCapacity),
                      parameterTile('battRemainingCapacityPerc :',
                          battRemainingCapacityPercentage),
                      parameterTile('battCurrent :', battCurrent),
                      parameterTile('battVolt :', battVolt),
                      parameterTile('battTempS1 :', battTempS1),
                      parameterTile('battTempS2 :', battTempS2),
                      parameterTile('battCapCulo :', battCapCulo),
                      parameterTile('battCapVol :', battCapVol),
                      parameterTile('battHealth :', battHealth),
                      parameterTile('battCoreVolt1 :', battCoreVolt1),
                      parameterTile('battCoreVolt2 :', battCoreVolt2),
                      parameterTile('battCoreVolt3 :', battCoreVolt3),
                      parameterTile('battCoreVolt4 :', battCoreVolt4),
                      parameterTile('battCoreVolt5 :', battCoreVolt5),
                      parameterTile('battCoreVolt6 :', battCoreVolt6),
                      parameterTile('battCoreVolt7 :', battCoreVolt7),
                      parameterTile('battCoreVolt8 :', battCoreVolt8),
                      parameterTile('battCoreVolt9 :', battCoreVolt9),
                      parameterTile('battCoreVolt10 :', battCoreVolt10),
                      parameterTile('battery Calculated Drain Capacity (mA) :', batteryCalculatedDrainCapacity)

                    ],
                  ),
                )),
          ),
        ],
      ),
    );
  }

  Widget parameterTile(title, value) {
    return Column(
      children: [
        ListTile(
            title: Text(
              title,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            trailing: Container(
              width: 80,
              height: 50,
              decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.background,
                  borderRadius: BorderRadius.circular(AppSize.s8),
                  border: Border.fromBorderSide(
                    BorderSide(color: ColorManager.primary),
                  )),
              child: Center(child: Text(value)),
            )),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppPadding.p20),
          child:
              Divider(thickness: AppSize.s1_5, color: ColorManager.dividerGrey),
        ),
      ],
    );
  }

  Widget _sfSpeedGaugeWidget() {
    return SizedBox(
        height: AppSize.s220,
        //width: AppSize.s200,
        child: SfRadialGauge(
          title: GaugeTitle(
              text: AppStrings.currentSpeed.tr(),
              textStyle: Theme.of(context).textTheme.headlineMedium),
          axes: <RadialAxis>[
            RadialAxis(
                showAxisLine: false,
                ticksPosition: ElementsPosition.outside,
                labelsPosition: ElementsPosition.outside,
                startAngle: 180,
                endAngle: 360,
                canScaleToFit: true,
                useRangeColorForAxis: true,
                interval: 3,
                maximum: 35,
                axisLabelStyle: const GaugeTextStyle(
                    fontWeight: FontWeight.w500, fontSize: 12),
                majorTickStyle: const MajorTickStyle(
                    length: 0.15,
                    lengthUnit: GaugeSizeUnit.factor,
                    thickness: 1),
                minorTicksPerInterval: 4,
                labelOffset: 15,
                minorTickStyle: const MinorTickStyle(
                    length: 0.04,
                    lengthUnit: GaugeSizeUnit.factor,
                    thickness: 1),
                ranges: <GaugeRange>[
                  GaugeRange(
                      startValue: 0,
                      endValue: 10,
                      color: ColorManager.lightGreen, //Color(0xFFF8B195),
                      sizeUnit: GaugeSizeUnit.factor,
                      rangeOffset: 0.06,
                      startWidth: 0.05,
                      endWidth: 0.10),
                  GaugeRange(
                      startValue: 10,
                      endValue: 25,
                      rangeOffset: 0.06,
                      sizeUnit: GaugeSizeUnit.factor,
                      color: ColorManager.lightOrange, //Color(0xFFC06C84),
                      startWidth: 0.10,
                      endWidth: 0.15),
                  GaugeRange(
                      startValue: 25,
                      endValue: 35,
                      rangeOffset: 0.06,
                      sizeUnit: GaugeSizeUnit.factor,
                      color: ColorManager.lightRed, // Color(0xFF355C7D),
                      startWidth: 0.15,
                      endWidth: 0.25),
                ],
                pointers: <GaugePointer>[
                  NeedlePointer(
                    value: double.parse(currentSpeed),
                    enableAnimation: true,
                    animationType: AnimationType.bounceOut,
                    needleColor:
                        Theme.of(context).textTheme.headlineSmall!.color,
                    knobStyle: KnobStyle(color: ColorManager.darkGrey),
                  ),
                ],
                annotations: <GaugeAnnotation>[
                  GaugeAnnotation(
                      widget: Text(
                        '$currentSpeed ${AppStrings.kmPerHour.tr()}',
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      angle: 90,
                      positionFactor: 0.4)
                ])
          ],
        ));
  }

  Widget _sfLiniarAngleGaugeWidget() {
    return SizedBox(
      //height: AppSize.s220,
      //width: AppSize.s200,
      child: SfLinearGauge(
        isMirrored: true,
        maximum: 90,
        minimum: -90,
        animateAxis: true,
        animateRange: true,
        interval: 20,
        ranges: [
          LinearGaugeRange(
            startValue: -90,
            endValue: -60,
            color: ColorManager.lightRed,
          ),
          LinearGaugeRange(
            startValue: -60,
            endValue: -20,
            color: ColorManager.lightOrange,
          ),
          LinearGaugeRange(
            startValue: -20,
            endValue: 20,
            color: ColorManager.lightGreen,
          ),
          LinearGaugeRange(
            startValue: 20,
            endValue: 60,
            color: ColorManager.lightOrange,
          ),
          LinearGaugeRange(
            startValue: 60,
            endValue: 90,
            color: ColorManager.lightRed,
          ),
        ],
        markerPointers: [
          LinearShapePointer(
            value: double.parse(roll),
            offset: 25,
            shapeType: LinearShapePointerType.triangle,
            position: LinearElementPosition.inside,
            color: _getAnglePointerColor(double.parse(roll)),
          )
        ],
      ),
    );
  }

  Widget _sfLiniarVerticalAngleGaugeWidget() {
    return SizedBox(
      //height: AppSize.s220,
      //width: AppSize.s200,
      child: SfLinearGauge(
        isMirrored: true,
        maximum: 90,
        minimum: -90,
        animateAxis: true,
        animateRange: true,
        interval: 20,
        orientation: LinearGaugeOrientation.vertical,
        ranges: [
          LinearGaugeRange(
            startValue: -90,
            endValue: -60,
            color: ColorManager.lightRed,
          ),
          LinearGaugeRange(
            startValue: -60,
            endValue: -20,
            color: ColorManager.lightOrange,
          ),
          LinearGaugeRange(
            startValue: -20,
            endValue: 20,
            color: ColorManager.lightGreen,
          ),
          LinearGaugeRange(
            startValue: 20,
            endValue: 60,
            color: ColorManager.lightOrange,
          ),
          LinearGaugeRange(
            startValue: 60,
            endValue: 90,
            color: ColorManager.lightRed,
          ),
        ],
        markerPointers: [
          LinearShapePointer(
            value: double.parse(pitch),
            offset: 25,
            shapeType: LinearShapePointerType.triangle,
            position: LinearElementPosition.inside,
            color: _getAnglePointerColor(double.parse(pitch)),
          )
        ],
      ),
    );
  }
}
