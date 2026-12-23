import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:location/location.dart';
import 'package:lottie/lottie.dart' as lottie;
import 'package:provider/provider.dart';
import 'package:scooter_app/core/app/app_perfrences/app_prefrences.dart';
import 'package:scooter_app/core/app/di.dart';
import 'package:scooter_app/core/app/settings/app_settings.dart';
import 'package:scooter_app/core/app/shared_widgets.dart';
import 'package:scooter_app/core/data/provider/ble_provider.dart';
import 'package:scooter_app/core/data/provider/theme_provider.dart';
import 'package:scooter_app/features/resources/assets_manager.dart';
import 'package:scooter_app/features/resources/color_manager.dart';
import 'package:scooter_app/features/resources/font_manager.dart';
import 'package:scooter_app/features/resources/routes_manager.dart';
import 'package:scooter_app/features/resources/strings_manager.dart';
import 'package:scooter_app/features/resources/values_manager.dart';
import 'package:syncfusion_flutter_gauges/gauges.dart';

import '../../../core/app/keys.dart';
import '../../../core/app/shared_widget/error_widget.dart';
import '../../../core/app/shared_widget/loading_screen.dart';
import '../../../core/app/utilities.dart';
import '../blocs/main_bloc.dart';
import '../models/read_model.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});

  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  @override
  Widget build(BuildContext context) {
    return BlocProvider(
        create: (context) =>
            MainBloc()..add(StartSession(scooterId: AppSettings.scooterId)),
        child: Builder(builder: (context) {
          return BlocBuilder(
            buildWhen: (_, current) =>
                (current as MainState).rebuildNUmber == 0,
            bloc: BlocProvider.of<MainBloc>(context),
            builder: (context, state) {
              if (state is MainLoading) {
                return const LoadingScreen();
              } else if (state is MainLoaded) {
                return const MainView();
              } else if (state is EndUserSessionSuccessfully) {
                WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
                  Navigator.of(context).pushNamedAndRemoveUntil(
                      Routes.qrViewRout,
                          (Route<dynamic> route) => false);  });
                return const SizedBox();
              }else if (state is MainLoadError) {
                return SimpleErrorWidget(
                  type: state.error.errorType,
                  body: state.error.msg,
                  canClose: false,
                  tryAgainFunction: () {
                    BlocProvider.of<MainBloc>(context)
                        .add(StartSession(scooterId: AppSettings.scooterId));
                  },
                );
              }
              return const SizedBox();
            },
          );
        }));
  }
}

class MainView extends StatefulWidget {
  const MainView({super.key});

  @override
  State<MainView> createState() => _MainViewState();
}

class _MainViewState extends State<MainView> with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final Timer _LocationUpdateTimer;
  bool isForwarde = true;
  bool firstBuild = true;
  bool isLoading = true;
  bool isLight = true;
  bool isgettinglocation = false;
  bool isBreaksOn = false;
  bool statusFullMode = false;
  AppPrefrences _appPrefrences = instance<AppPrefrences>();
  Location location = new Location();
  late LocationData _locationData;
  String currentSpeed = '0.0';
  double maxSpeed = 22.0;
  double batteryLevel = 0;
  double distanceLeft = 0;
  int lockState = 2;
  int mode = -1;

  void setSpeed(double val) {
    currentSpeed = val.toStringAsFixed(2);
    // setState(() {
    // });
  }

  void setBatt(double val) {
    batteryLevel = val;
  }

  void setDist(double val) {
    distanceLeft = val;
  }

  void setlockState(int val) {
    lockState = val;
  }

  Future<void> getHeading() async {
    setState(() {
      isgettinglocation = true;
    });
    _locationData = await location.getLocation();
  }

  Future<void> getLocation() async {
    setState(() {
      isgettinglocation = true;
    });
    _locationData = await location.getLocation();
  }

  Future<void> updateLocation() async {
    //isgettinglocation = true;
    _locationData = await location.getLocation();
  }

  _changeLanguage() async {
    _appPrefrences.changeAppLanguage();
    // Phoenix.rebirth(context);
    await Provider.of<BleProvider>(context, listen: false)
        .disconnectFromDevice();
    if (mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil(
          Routes.splashRout, (Route<dynamic> route) => false);
    }
  }

  Future<bool> getMode() async {
    firstBuild = false;
    return isLight = await _appPrefrences.getAppTheme();
  }

  @override
  void initState() {
    _LocationUpdateTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      updateLocation().then((value) {
        if (mounted) {
          setState(() {
            isgettinglocation = false;
          });
        }
      });
    });
    _controller = AnimationController(vsync: this);
    getMode().then((value) {
      Provider.of<ThemeProvider>(context, listen: false).setAppTheme(value);
      isLight = value;
      isForwarde = value;
      setState(() {
        isLoading = false;
      });
    });
    getLocation().then((_) {
      setState(() {
        isgettinglocation = false;
      });
    });
    super.initState();
  }

  @override
  void dispose() {
    _LocationUpdateTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bleProvider = Provider.of<BleProvider>(context);
    return SafeArea(
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.background,
        // floatingActionButton: FloatingActionButton(
        //   backgroundColor: ColorManager.primary,
        //   onPressed: () {},
        //   child: const SizedBox(
        //     height: AppSize.s28,
        //     child: Image(
        //         image: AssetImage(
        //       ImageAssets.headlight_dark,
        //     )),
        //   ),
        // ),
        //floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        body: isLoading
            ? Center(
                child: CircularProgressIndicator(
                  color: ColorManager.primary,
                ),
              )
            : _getContentWidget(bleProvider),
        bottomSheet: BottomSheet(
          backgroundColor: Theme.of(context).colorScheme.secondary,
          onClosing: () {},
          enableDrag: false,
          builder: (context) {
            return Padding(
              padding: const EdgeInsets.all(
                AppPadding.p4,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor:
                                Theme.of(context).colorScheme.background,
                            child: Icon(Icons.lock,
                                color: ColorManager.lightGreen),
                          ),
                          Text(
                            'Scooter lock',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                      StreamBuilder<List<num>>(
                        stream: bleProvider.outputState,
                        builder: (context, snapshot) {
                          return ElevatedButton(
                            onPressed: lockState == 2
                                ? null
                                : () async {
                                    if (lockState == 0) {
                                      await bleProvider
                                          .writeData([BleProvider.writeLock]);
                                    } else {
                                      await bleProvider
                                          .writeData([BleProvider.writeUnLock]);
                                    }
                                  },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  vertical: AppPadding.p8),
                              child: lockState == 2
                                  ? Center(
                                      child: SizedBox(
                                          width: 20,
                                          height: 20,
                                          child: CircularProgressIndicator(
                                            color: ColorManager.white,
                                          )),
                                    )
                                  : Text(
                                      lockState == 0 ? 'Lock' : 'Unlock',
                                      style:
                                          TextStyle(color: ColorManager.white),
                                    ),
                            ),
                          );
                        },
                      )
                    ],
                  ),
               /*   Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: AppPadding.p28),
                    child: Divider(
                      thickness: AppSize.s1_5,
                      color: ColorManager.dividerGrey,
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor:
                                Theme.of(context).colorScheme.background,
                            child: Icon(Icons.bluetooth_connected_rounded,
                                color: ColorManager.lightGreen),
                          ),
                          Text(
                            AppStrings.connected.tr(),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ],
                      ),
                      ElevatedButton(
                        onPressed: () {
                          bleProvider.disconnectFromDevice().then((_) {
                            Navigator.of(context).pushReplacementNamed(
                                Routes.connectionViewRout);
                          });
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              vertical: AppPadding.p8),
                          child: Text(
                            AppStrings.disconnect.tr(),
                            style: TextStyle(color: ColorManager.white),
                          ),
                        ),
                      ),
                    ],
                  ),*/
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _getContentWidget(BleProvider bleProvider) {
    final size = MediaQuery.of(context).size;
    return Column(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.only(top: AppPadding.p8),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.background,
            ),
            child: Center(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Consumer<ThemeProvider>(
                          builder: (context, themeProvider, child) => SizedBox(
                                //color: Colors.red,
                                width: AppSize.s40,
                                //height: AppSize.s100,
                                child: IconButton(
                                    onPressed: () {
                                      if (!isForwarde) {
                                        _controller.forward().then((_) {
                                          isForwarde = true;
                                          themeProvider.toggleAppTheme();
                                        });
                                        _appPrefrences.changeAppTheme();
                                      } else {
                                        _controller.reverse().then((_) {
                                          isForwarde = false;
                                          themeProvider.toggleAppTheme();
                                        });
                                        _appPrefrences.changeAppTheme();
                                      }
                                    },
                                    icon: lottie.LottieBuilder.asset(
                                      JsonAssets.modeChange5,
                                      frameRate: lottie.FrameRate.max,
                                      fit: BoxFit.fill,
                                      repeat: false,
                                      controller: _controller,
                                      onLoaded: (composition) {
                                        _controller.duration =
                                            composition.duration;
                                        if (isLight && firstBuild) {
                                          _controller.forward();
                                          isForwarde = true;
                                          firstBuild = false;
                                        }
                                      },
                                    )
                                    // Icon(
                                    //   Icons.sunny,
                                    //   color: Theme.of(context)
                                    //       .colorScheme
                                    //       .outline,
                                    // ),
                                    ),
                              )),
                      Column(
                        children: [
                          Text(
                            'Scooter 1',
                            style: Theme.of(context).textTheme.headlineLarge,
                          ),
                          /*Container(
                            //color: Colors.red,
                            child: Text(
                              'Mac: ${'00:00:00:00:00:00'}',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),*/
                        ],
                      ),
                      IconButton(
                          onPressed: () {
                            _changeLanguage();
                          },
                          icon: Icon(
                            Icons.language_outlined,
                            color: Theme.of(context).colorScheme.outline,
                          )),
                    ],
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        children: [
                          if (!statusFullMode)
                            // Hero(
                            //   tag: 'locationMap',
                            //   child: Padding(
                            //     padding:
                            //         const EdgeInsets.only(top: AppPadding.p8),
                            //     child: Card(
                            //       elevation: AppSize.s4,
                            //       shape: RoundedRectangleBorder(
                            //         borderRadius: const BorderRadius.all(
                            //           Radius.circular(AppSize.s12),
                            //         ),
                            //         side: BorderSide(
                            //             color: ColorManager.primary,
                            //             width: AppSize.s1),
                            //       ),
                            //       child: Container(
                            //         height: AppSize.s200,
                            //         width: double.infinity,
                            //         decoration: BoxDecoration(
                            //           color: Theme.of(context)
                            //               .colorScheme
                            //               .secondary,
                            //           borderRadius: const BorderRadius.all(
                            //             Radius.circular(AppSize.s12),
                            //           ),
                            //         ),
                            //         child: ClipRRect(
                            //           borderRadius: const BorderRadius.all(
                            //             Radius.circular(AppSize.s12),
                            //           ),
                            //           child: isgettinglocation
                            //               ? const Center(
                            //                   child:
                            //                       CircularProgressIndicator(),
                            //                 )
                            //               : FlutterMap(
                            //                   options: MapOptions(
                            //                     center: LatLng(
                            //                         _locationData.latitude!,
                            //                         _locationData.longitude!),
                            //                     zoom: 18,
                            //                     maxZoom: 18,
                            //                     onTap: (tapPosition, point) {
                            //                       Navigator.of(context)
                            //                           .pushNamed(
                            //                               Routes.mapViewRout);
                            //                     },
                            //                   ),
                            //                   nonRotatedChildren: const [
                            //                     // RichAttributionWidget(
                            //                     //   popupInitialDisplayDuration:
                            //                     //       const Duration(seconds: 5),
                            //                     //   animationConfig:
                            //                     //       const ScaleRAWA(),
                            //                     //   attributions: [
                            //                     //     TextSourceAttribution(
                            //                     //       'OpenStreetMap contributors',
                            //                     //       onTap: () => launchUrl(
                            //                     //         Uri.parse(
                            //                     //             'https://openstreetmap.org/copyright'),
                            //                     //       ),
                            //                     //     ),
                            //                     //     const TextSourceAttribution(
                            //                     //       'This attribution is the same throughout this app, except where otherwise specified',
                            //                     //       prependCopyright: false,
                            //                     //     ),
                            //                     //   ],
                            //                     // ),
                            //                   ],
                            //                   children: [
                            //                     TileLayer(
                            //                       urlTemplate:
                            //                           'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                            //                       userAgentPackageName:
                            //                           'dev.fleaflet.flutter_map.example',
                            //                     ),
                            //                     MarkerLayer(markers: [
                            //                       Marker(
                            //                           width: 50,
                            //                           height: 50,
                            //                           point: LatLng(
                            //                               _locationData
                            //                                   .latitude!,
                            //                               _locationData
                            //                                   .longitude!),
                            //                           builder:
                            //                               (ctx) =>
                            //                                   AnimatedRotation(
                            //                                     duration:
                            //                                         const Duration(
                            //                                             milliseconds:
                            //                                                 250),
                            //                                     turns: _locationData
                            //                                             .heading! /
                            //                                         360,
                            //                                     child: Stack(
                            //                                       children: [
                            //                                         Positioned(
                            //                                           child: SizedBox
                            //                                               .expand(
                            //                                             child: Image
                            //                                                 .asset(
                            //                                               ImageAssets
                            //                                                   .beam,
                            //                                               fit: BoxFit
                            //                                                   .cover,
                            //                                             ),
                            //                                           ),
                            //                                         ),
                            //                                         Center(
                            //                                           child:
                            //                                               Padding(
                            //                                             padding:
                            //                                                 const EdgeInsets.only(top: 30),
                            //                                             child:
                            //                                                 Container(
                            //                                               height:
                            //                                                   20,
                            //                                               width:
                            //                                                   20,
                            //                                               decoration: BoxDecoration(
                            //                                                   shape: BoxShape.circle,
                            //                                                   color: Colors.blue.shade600),
                            //                                               child:
                            //                                                   Padding(
                            //                                                 padding:
                            //                                                     const EdgeInsets.all(2),
                            //                                                 child:
                            //                                                     Container(
                            //                                                   decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.white),
                            //                                                   child: Padding(
                            //                                                     padding: const EdgeInsets.all(2),
                            //                                                     child: Container(
                            //                                                       decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.blue[600]),
                            //                                                     ),
                            //                                                   ),
                            //                                                 ),
                            //                                               ),
                            //                                             ),
                            //                                           ),
                            //                                         ),
                            //                                       ],
                            //                                     ),
                            //                                   )
                            //                           //anchorPos: anchorPos,
                            //                           ),
                            //                     ]),
                            //                   ],
                            //                 ),
                            //         ),
                            //       ),
                            //     ),
                            //   ),
                            // ),
                            Card(
                                elevation: AppSize.s4,
                                shape: RoundedRectangleBorder(
                                  borderRadius: const BorderRadius.all(
                                    Radius.circular(AppSize.s12),
                                  ),
                                  side: BorderSide(
                                      color: ColorManager.primary,
                                      width: AppSize.s1_5),
                                ),
                                child: Container(
                                    //width: double.infinity,
                                    decoration: BoxDecoration(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .secondary,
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
                                                setSpeed(snapshot.data![4]
                                                    .toDouble());
                                              }
                                              return Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                    left: AppPadding.p20,
                                                    right: AppPadding.p20,
                                                    bottom: AppPadding.p20,
                                                  ),
                                                  child: _sfSpeedGaugeWidget());
                                            })))),
                          StreamBuilder<List<num>>(
                              stream: bleProvider.outputState,
                              builder: (context, snapshot) {
                                if (snapshot.data != null) {
                                  if (snapshot.data!.first != 0) {
                                    return Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        getCardTitle(
                                            AppStrings.error.tr(), context),
                                        SizedBox(
                                          height: 75,
                                          child: lottie.LottieBuilder.asset(
                                            JsonAssets.failed,
                                            frameRate: lottie.FrameRate.max,
                                            fit: BoxFit.fill,
                                          ),
                                        ),
                                        Text(
                                            '${AppStrings.error.tr()} ${snapshot.data!.first}',
                                            style: TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.bold,
                                                color: ColorManager.lightRed)),
                                        Padding(
                                          padding: const EdgeInsets.all(8.0),
                                          child: Text(
                                              errorCode[snapshot.data!.first
                                                      .toString()]!
                                                  .tr(),
                                              textAlign: TextAlign.center),
                                        ),
                                      ],
                                    );
                                  }
                                }
                                return const SizedBox();
                              }),
                          getCardTitle(AppStrings.todayStatus.tr(), context),
                          StreamBuilder<List<num>>(
                              stream: bleProvider.outputState,
                              builder: (context, snapshot) {
                                if (snapshot.data != null) {
                                  _sendDataToServer(snapshot.data);
                                  setlockState(snapshot.data![13].toInt() ?? 0);
                                  setBatt(snapshot.data![1].toDouble() ?? 0);
                                  setDist(snapshot.data![3].toDouble() / 1000 ??
                                      0.0);
                                  setSpeed(snapshot.data![4].toDouble() ?? 0.0);
                                  /*if (double.parse(currentSpeed) > maxSpeed) {
                                    maxSpeed = double.parse(currentSpeed);
                                  }*/
                                  mode = snapshot.data![50] as int;
                                  _setBreak(snapshot.data![49]);
                                } else {
                                  setSpeed(0.0);
                                }
                                return GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      statusFullMode = !statusFullMode;
                                    });
                                  },
                                  child: customCard(
                                      context,
                                      AnimatedSize(
                                        duration:
                                            const Duration(milliseconds: 750),
                                        curve: Curves.fastOutSlowIn,
                                        child: statusFullMode
                                            ? _fullStatusCardContent(
                                                context, size.height)
                                            : Padding(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: AppPadding.p20,
                                                  vertical: AppPadding.p12,
                                                ),
                                                child: IntrinsicHeight(
                                                  child: IntrinsicHeight(
                                                    child: Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .spaceAround,
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        IntrinsicWidth(
                                                          child: Column(
                                                            mainAxisAlignment:
                                                                MainAxisAlignment
                                                                    .center,
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .start,
                                                            children: [
                                                              _getStatusCardElement(
                                                                  AppStrings
                                                                      .battery
                                                                      .tr(),
                                                                  '$batteryLevel%',
                                                                  ColorManager
                                                                      .lightGreen,
                                                                  ImageAssets
                                                                      .boltWhite),
                                                              Padding(
                                                                padding: const EdgeInsets
                                                                        .symmetric(
                                                                    vertical:
                                                                        AppSize
                                                                            .s14),
                                                                child: Divider(
                                                                  color: ColorManager
                                                                      .dividerGrey,
                                                                  thickness:
                                                                      AppSize
                                                                          .s1_5,
                                                                ),
                                                              ),
                                                              _getStatusCardElement(
                                                                  AppStrings
                                                                      .distance
                                                                      .tr(),
                                                                  '${distanceLeft.toStringAsFixed(2)} ${AppStrings.km.tr()}',
                                                                  ColorManager
                                                                      .lightOrange,
                                                                  ImageAssets
                                                                      .distanceWhite),
                                                            ],
                                                          ),
                                                        ),
                                                        Stack(
                                                          alignment:
                                                              AlignmentDirectional
                                                                  .center,
                                                          children: [
                                                            VerticalDivider(
                                                              color: ColorManager
                                                                  .dividerGrey,
                                                              thickness:
                                                                  AppSize.s1_5,
                                                            ),
                                                            Center(
                                                              child: Container(
                                                                color: Theme.of(
                                                                        context)
                                                                    .colorScheme
                                                                    .secondary,
                                                                height:
                                                                    AppSize.s40,
                                                                width:
                                                                    AppSize.s4,
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                        IntrinsicWidth(
                                                          child: Column(
                                                            mainAxisAlignment:
                                                                MainAxisAlignment
                                                                    .center,
                                                            crossAxisAlignment:
                                                                CrossAxisAlignment
                                                                    .start,
                                                            children: [
                                                              _getStatusCardElement(
                                                                  AppStrings
                                                                      .maxSpeed
                                                                      .tr(),
                                                                  '${maxSpeed.toStringAsFixed(1)} ${AppStrings.kmPerHour.tr()}',
                                                                  ColorManager
                                                                      .lightRed,
                                                                  ImageAssets
                                                                      .meterWhite),
                                                              Padding(
                                                                padding: const EdgeInsets
                                                                        .symmetric(
                                                                    vertical:
                                                                        AppSize
                                                                            .s14),
                                                                child: Divider(
                                                                  color: ColorManager
                                                                      .dividerGrey,
                                                                  thickness:
                                                                      AppSize
                                                                          .s1_5,
                                                                ),
                                                              ),
                                                              _getStatusCardElement(
                                                                  AppStrings
                                                                      .rideTime
                                                                      .tr(),
                                                                  '37 ${AppStrings.minute.tr()}',
                                                                  ColorManager
                                                                      .lightBlue,
                                                                  ImageAssets
                                                                      .clockWhite),
                                                            ],
                                                          ),
                                                        )
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ),
                                      )),
                                );
                              }),
                          if (!statusFullMode)
                            getCardTitle(AppStrings.light.tr(), context),
                          if (!statusFullMode)
                            customCard(
                                context,
                                Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(
                                          left: AppPadding.p12,
                                          right: AppPadding.p12,
                                          top: AppPadding.p12),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            AppStrings.headLight.tr(),
                                            style: Theme.of(context)
                                                .textTheme
                                                .headlineMedium,
                                          ),
                                          StreamBuilder<List<num>>(
                                            stream: bleProvider.outputState,
                                            builder: (context, snapshot) {
                                              int isLightOn = 2;
                                              if (snapshot.data != null) {
                                                isLightOn =
                                                    snapshot.data![53] == 0
                                                        ? 0
                                                        : 1;
                                              }
                                              return ElevatedButton(
                                                style: ElevatedButton.styleFrom(
                                                    backgroundColor:
                                                        isLightOn == 1
                                                            ? ColorManager
                                                                .lightOrange
                                                            : ColorManager
                                                                .primary),
                                                onPressed: isLightOn == 2
                                                    ? null
                                                    : () async {
                                                        await bleProvider
                                                            .writeData([
                                                          BleProvider.writeLight
                                                        ]);
                                                      },
                                                child: Padding(
                                                  padding: const EdgeInsets
                                                          .symmetric(
                                                      vertical: AppPadding.p8),
                                                  child: isLightOn == 2
                                                      ? Center(
                                                          child: SizedBox(
                                                              width: 20,
                                                              height: 20,
                                                              child:
                                                                  CircularProgressIndicator(
                                                                color:
                                                                    ColorManager
                                                                        .white,
                                                              )),
                                                        )
                                                      : const SizedBox(
                                                          height: AppSize.s28,
                                                          child: Image(
                                                              image: AssetImage(
                                                            ImageAssets
                                                                .headlight_dark,
                                                          )),
                                                        ),
                                                ),
                                              );
                                            },
                                          ),
                                          /*    ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: ColorManager.lightOrange
                                            ),
                                            onPressed: () {
                                              ///for light
                                              */ /*  setState(() {
                                                isBreaksOn = !isBreaksOn;
                                              });*/ /*
                                            },
                                            child: const SizedBox(
                                              height: AppSize.s28,
                                              child: Image(
                                                  image: AssetImage(
                                                ImageAssets.headlight_dark,
                                              )),
                                            ),
                                          )*/
                                        ],
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: AppPadding.p12),
                                      child: Divider(
                                        thickness: AppSize.s1_5,
                                        color: ColorManager.dividerGrey,
                                      ),
                                    ),
                                    Opacity(
                                      opacity: isBreaksOn ? 1 : 0.2,
                                      child: Container(
                                          width: double.infinity,
                                          decoration: BoxDecoration(
                                            color: Colors.red,
                                            borderRadius:
                                                const BorderRadius.only(
                                                    bottomLeft:
                                                        Radius.circular(20),
                                                    bottomRight:
                                                        Radius.circular(20)),
                                            boxShadow: isBreaksOn
                                                ? [
                                                    const BoxShadow(
                                                      color: Colors.red,
                                                      //spreadRadius: AppSize.s8,
                                                      blurRadius: AppSize.s40,
                                                      offset: Offset(
                                                        0,
                                                        AppSize.s14,
                                                      ), // changes position of shadow
                                                    ),
                                                  ]
                                                : [],
                                          ),
                                          padding: const EdgeInsets.all(8),
                                          // margin: EdgeInsets.all(8),
                                          child: Center(
                                              child: Text(
                                            'Breaks light',
                                            style: Theme.of(context)
                                                .textTheme
                                                .headlineMedium,
                                          ))),
                                    ),
                                  ],
                                )),
                          if (!statusFullMode)
                            getCardTitle(
                                AppStrings.ridePrefrences.tr(), context),
                          if (!statusFullMode)
                            customCard(
                              context,
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppPadding.p20,
                                  vertical: AppPadding.p12,
                                ),
                                child: IntrinsicHeight(
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceAround,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IntrinsicWidth(
                                        child: Column(
                                          children: [
                                            _getPrefsCardElement(
                                                'Map', ImageAssets.mapPrimary,
                                                () {
                                              Navigator.of(context).pushNamed(
                                                  Routes.mapViewRout);
                                            }),
                                            Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      vertical: AppPadding.p8),
                                              child: Divider(
                                                color: ColorManager.dividerGrey,
                                                thickness: AppSize.s1_5,
                                              ),
                                            ),
                                            _getPrefsCardElement(
                                                AppStrings.settings.tr(),
                                                ImageAssets.settingsPrimary,
                                                () {
                                              Navigator.of(context).pushNamed(
                                                  Routes.settingsViewRout);
                                            }),
                                          ],
                                        ),
                                      ),
                                      Stack(
                                        alignment: AlignmentDirectional.center,
                                        children: [
                                          VerticalDivider(
                                            color: ColorManager.dividerGrey,
                                            thickness: AppSize.s1_5,
                                          ),
                                          Center(
                                            child: Container(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .secondary,
                                              height: AppSize.s40,
                                              width: AppSize.s4,
                                            ),
                                          ),
                                        ],
                                      ),
                                      IntrinsicWidth(
                                        child: Column(
                                          children: [
                                            _getPrefsCardElement(
                                                AppStrings.battery.tr(),
                                                ImageAssets.chargingPrimary,
                                                () {
                                              Navigator.of(context).pushNamed(
                                                  Routes.batteryViewRout);
                                            }),
                                            Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      vertical: AppPadding.p8),
                                              child: Divider(
                                                color: ColorManager.dividerGrey,
                                                thickness: AppSize.s1_5,
                                              ),
                                            ),
                                            _getPrefsCardElement(
                                                AppStrings.lastParked.tr(),
                                                ImageAssets.markerPrimary,
                                                () {}),
                                          ],
                                        ),
                                      ),
                                      Stack(
                                        alignment: AlignmentDirectional.center,
                                        children: [
                                          VerticalDivider(
                                            color: ColorManager.dividerGrey,
                                            thickness: AppSize.s1_5,
                                          ),
                                          Center(
                                            child: Container(
                                              color: Theme.of(context)
                                                  .colorScheme
                                                  .secondary,
                                              height: AppSize.s40,
                                              width: AppSize.s4,
                                            ),
                                          ),
                                        ],
                                      ),
                                      IntrinsicWidth(
                                        child: Column(
                                          children: [
                                            _getPrefsCardElement(
                                                AppStrings.rideStatus.tr(),
                                                ImageAssets.statusPrimary, () {
                                              Navigator.of(context).pushNamed(
                                                  Routes.statusViewRout);
                                            }),
                                            Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      vertical: AppPadding.p8),
                                              child: Divider(
                                                color: ColorManager.dividerGrey,
                                                thickness: AppSize.s1_5,
                                              ),
                                            ),
                                            _getPrefsCardElement(
                                                AppStrings.endSession.tr(),
                                                ImageAssets.logoutPrimary,
                                                isForLogout: true,
                                                () {
                                                  showWarningDialog(
                                                    context: context,
                                                    title: AppStrings.endSession.tr(),
                                                    body: AppStrings.areSureToEndThisSession.tr(),
                                                    onAccept: (){
                                                      BlocProvider.of<MainBloc>(context).add(EndUserSession());
                                                    }

                                                  );
                                                }),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          const SizedBox(
                            height: AppSize.s160,
                          ),
                        ],
                      ),
                    ),
                  )
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _fullStatusCardContent(BuildContext context, double hight) {
    return SizedBox(
      child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppPadding.p20,
            vertical: AppPadding.p12,
          ),
          child: Column(
            children: [
              _getStatusCardTile(
                  AppStrings.battery.tr(),
                  batteryLevel.toString(),
                  '%',
                  ColorManager.lightGreen,
                  ImageAssets.boltWhite),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppPadding.p40),
                child: Divider(
                  thickness: AppSize.s1_5,
                ),
              ),
              _getStatusCardTile(
                  AppStrings.distance.tr(),
                  distanceLeft.toStringAsFixed(2),
                  AppStrings.km.tr(),
                  ColorManager.lightOrange,
                  ImageAssets.distanceWhite),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppPadding.p40),
                child: Divider(
                  thickness: AppSize.s1_5,
                ),
              ),
              _getStatusCardTile(
                  AppStrings.currentSpeed.tr(),
                  currentSpeed,
                  AppStrings.kmPerHour.tr(),
                  ColorManager.lightYellow,
                  ImageAssets.meterWhite),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppPadding.p40),
                child: Divider(
                  thickness: AppSize.s1_5,
                ),
              ),
              _getStatusCardTile(
                  AppStrings.maxSpeed.tr(),
                  maxSpeed.toStringAsFixed(1),
                  AppStrings.kmPerHour.tr(),
                  ColorManager.lightRed,
                  ImageAssets.meterWhite),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppPadding.p40),
                child: Divider(
                  thickness: AppSize.s1_5,
                ),
              ),
              _getStatusCardTile(
                  AppStrings.rideTime.tr(),
                  '37',
                  AppStrings.minute.tr(),
                  ColorManager.lightBlue,
                  ImageAssets.clockWhite),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: AppPadding.p40),
                child: Divider(
                  thickness: AppSize.s1_5,
                ),
              ),
              //Expanded(child: SizedBox())
            ],
          )),
    );
  }

  Widget _getStatusCardTile(
      String title, String value, String unit, Color color, String svgIcon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppPadding.p4),
      child: Container(
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(AppSize.s14)),
        padding: const EdgeInsets.all(AppSize.s8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: AppPadding.p8),
                  child: SizedBox(
                    height: AppSize.s50,
                    width: AppSize.s50,
                    child: SvgPicture.asset(
                      svgIcon,
                      fit: BoxFit.fitHeight,
                    ),
                  ),
                ),
                const Divider(
                  thickness: AppSize.s1_5,
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(title,
                        style: Theme.of(context)
                            .textTheme
                            .headlineLarge!
                            .copyWith(color: Colors.white)),
                  ],
                ),
              ],
            ),
            RichText(
              text: TextSpan(
                  text: value,
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge!
                      .copyWith(color: Colors.white),
                  children: [
                    TextSpan(
                      text: unit,
                      style: Theme.of(context).textTheme.titleMedium!.copyWith(
                          fontSize: FontSizeManager.s24, color: Colors.white),
                    )
                  ]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _getSpeedCardTile(String title, String currentValue, String maxValue,
      Color color, String svgIcon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppPadding.p4),
      child: Container(
        //height: AppSize.s120,
        //width: AppSize.s250,
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(AppSize.s14)),
        padding: const EdgeInsets.all(AppSize.s8),
        child: Column(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: SizedBox(
                    height: AppSize.s50,
                    width: AppSize.s50,
                    child: SvgPicture.asset(
                      svgIcon,
                      fit: BoxFit.fitHeight,
                    ),
                  ),
                ),
                Text(AppStrings.speed.tr(),
                    style: Theme.of(context).textTheme.headlineLarge),
                const Divider(
                  thickness: AppSize.s1_5,
                ),
              ],
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${AppStrings.current.tr()}: ',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      currentValue,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ],
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${AppStrings.max.tr()}: ',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text(
                      maxValue,
                      style: Theme.of(context).textTheme.titleLarge!,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _getStatusCardElement(
      String title, String value, Color color, String svgIcon) {
    return SizedBox(
      //width: AppSize.s120,
      child: Row(
        children: [
          Container(
            height: AppSize.s40,
            width: AppSize.s40,
            decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(AppSize.s14)),
            padding: const EdgeInsets.all(AppSize.s8),
            child: SvgPicture.asset(
              svgIcon,
              fit: BoxFit.fitHeight,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSize.s4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.start,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: Theme.of(context).textTheme.headlineSmall),
                Text(
                  value,
                  style: Theme.of(context).textTheme.displayLarge,
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _getPrefsCardElement(String title, String svgIcon, Function onTap,
      {bool isForLogout = false}) {
    return SizedBox(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            onTap();
          },
          child: Column(
            children: [
              Container(
                height: AppSize.s40,
                width: AppSize.s40,
                padding: const EdgeInsets.all(AppSize.s8),
                decoration: BoxDecoration(
                    //color: ColorManager.white,
                    shape: BoxShape.circle,
                    border: Border.all(color:isForLogout?ColorManager.error: ColorManager.primary)),
                child: SvgPicture.asset(
                  svgIcon,
                  fit: BoxFit.fitHeight,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSize.s4),
                child: Text(title,
                    style: Theme.of(context).textTheme.headlineSmall!.copyWith(color:isForLogout?ColorManager.lightRed:null )),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _sfSpeedGaugeWidget() {
    return SizedBox(
        height: AppSize.s220,
        //width: AppSize.s200,
        child: Stack(
          children: [
            SfRadialGauge(
              // title: GaugeTitle(
              //     text: AppStrings.currentSpeed.tr(),
              //     textStyle: Theme.of(context).textTheme.headlineMedium),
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
                        color: ColorManager.lightGreen,
                        //Color(0xFFF8B195),
                        sizeUnit: GaugeSizeUnit.factor,
                        rangeOffset: 0.06,
                        startWidth: 0.05,
                        endWidth: 0.10),
                    GaugeRange(
                        startValue: 10,
                        endValue: 25,
                        rangeOffset: 0.06,
                        sizeUnit: GaugeSizeUnit.factor,
                        color: ColorManager.lightOrange,
                        //Color(0xFFC06C84),
                        startWidth: 0.10,
                        endWidth: 0.15),
                    GaugeRange(
                        startValue: 25,
                        endValue: 35,
                        rangeOffset: 0.06,
                        sizeUnit: GaugeSizeUnit.factor,
                        color: ColorManager.lightRed,
                        // Color(0xFF355C7D),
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
                  ],
                )
              ],
            ),
            Align(
              alignment: const Alignment(0, 0.9),
              child: Stack(
                children: <Widget>[
                  // Stroked text as border.
                  Text(
                    _getMode(),
                    style: TextStyle(
                      fontSize: 12,
                      foreground: Paint()
                        ..style = PaintingStyle.stroke
                        ..strokeWidth = 2
                        ..color =
                            Theme.of(context).colorScheme.secondaryContainer,
                    ),
                  ),
                  // Solid text as fill.
                  Text(
                    _getMode(),
                    style: TextStyle(
                      fontSize: 12,
                      color: Theme.of(context).colorScheme.tertiary,
                    ),
                  ),
                ],
              ),
            )
          ],
        ));
  }

  String _getMode() {
    if (mode == 0) {
      return 'Normal';
    } else if (mode == 1) {
      return 'ECO';
    } else if (mode == 2) {
      return 'Sport';
    } else {
      return '';
    }
  }

  void _setBreak(num num) {
    if (num == 0) {
      isBreaksOn = false;
    } else {
      isBreaksOn = true;
    }
  }

  void _sendDataToServer(List<num>? data) {
    BlocProvider.of<MainBloc>(context).add(PostRead(
        read: ReadModel(
      sessionId: AppSettings.sessionId,
      latitude: _locationData.latitude,
      longitude: _locationData.longitude,
      errorCode: data![0].toInt(),
      batteryPercentage: data[1].toInt(),
      currentSpeed: data[4].toDouble(),
      totalRideDistance: data[5].toInt(),
      totalRideTime: data[7].toInt(),
      scooterBodyTemp: data[8].toDouble(),
      averageSpeed: data[12].toDouble(),
      scooterLockState: data[13] == 0 ? true : false,
      limitSpeed: data[14].toDouble(),
      yaw: data[18].toDouble(),
      pitch: data[19].toDouble(),
      batteryCycle: data[25].toInt(),
      batteryTemp: data[34].toDouble(),
      workMode: data[50] == 0
          ? 2
          : data[50] == 2
              ? 0
              : 1,
      batteryDrain: data[51].toInt(),
    )));
  }
}
