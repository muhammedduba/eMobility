import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:location/location.dart';
import 'package:scooter_app/presentation/resources/assets_manager.dart';
import 'package:scooter_app/presentation/resources/color_manager.dart';
import 'package:scooter_app/presentation/resources/strings_manager.dart';
import 'package:scooter_app/presentation/resources/values_manager.dart';
import 'package:lottie/lottie.dart' as lottie;
import 'package:url_launcher/url_launcher.dart';

class MapScreenView extends StatefulWidget {
  const MapScreenView({super.key});

  @override
  State<MapScreenView> createState() => _MapScreenViewState();
}

class _MapScreenViewState extends State<MapScreenView> {
  final _mapController = MapController();
  Location location = new Location();
  late LocationData _locationData;
  bool isgettinglocation = false;
  late final Timer _LocationUpdateTimer;

  Future<void> getLocation() async {
    setState(() {
      isgettinglocation = true;
    });
    _locationData = await location.getLocation();
  }

  Future<void> updateLocation() async {
    isgettinglocation = true;
    _locationData = await location.getLocation();
  }

  @override
  void initState() {
    _LocationUpdateTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      updateLocation().then((value) {
        setState(() {
          isgettinglocation = false;
        });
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
  dispose() {
    _LocationUpdateTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          backgroundColor:
              Theme.of(context).colorScheme.background.withOpacity(0.3),
          title: Text(
            AppStrings.location.tr(),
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
        body: _getContentWidget());
  }

  Widget _getContentWidget() {
    return Hero(
      tag: 'locationMap',
      child: Padding(
        padding: const EdgeInsets.only(
            bottom: AppPadding.p8, left: AppPadding.p4, right: AppPadding.p4),
        child: Card(
          elevation: AppSize.s4,
          shape: RoundedRectangleBorder(
            borderRadius: const BorderRadius.all(
              Radius.circular(AppSize.s12),
            ),
            side: BorderSide(color: ColorManager.primary, width: AppSize.s1_5),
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
              child: isgettinglocation
                  ? const Center(
                      child: CircularProgressIndicator(),
                    )
                  : FlutterMap(
                      mapController: _mapController,
                      options: MapOptions(
                        center: LatLng(
                            _locationData.latitude!, _locationData.longitude!),
                        rotation: _locationData.heading!,
                        //LatLng(0, 0),

                        zoom: 18,
                        maxZoom: 18,
                      ),
                      nonRotatedChildren: [
                        Padding(
                          padding: const EdgeInsets.all(AppPadding.p4),
                          child: Container(
                            alignment: Alignment.bottomRight,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              //color: Colors.white,
                            ),
                            child: Row(
                              children: [
                                Card(
                                  child: IconButton(
                                    onPressed: () {
                                      _mapController.move(
                                        LatLng(_locationData.latitude!,
                                            _locationData.longitude!),
                                        18,
                                      );
                                    },
                                    icon: Icon(
                                      Icons.my_location_rounded,
                                      color: ColorManager.darkPrimary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                      children: [
                        TileLayer(
                          urlTemplate:
                              'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                          userAgentPackageName:
                              'dev.fleaflet.flutter_map.example',
                        ),
                        MarkerLayer(markers: [
                          Marker(
                              width: 40,
                              height: 40,
                              point: LatLng(_locationData.latitude!,
                                  _locationData.longitude!),
                              builder: (ctx) => lottie.LottieBuilder.asset(
                                    JsonAssets.point,
                                    frameRate: lottie.FrameRate.max,
                                    fit: BoxFit.fill,
                                    repeat: true,
                                  )
                              //anchorPos: anchorPos,
                              ),
                        ]),
                        // LocationMarkerLayer(
                        //     position: LocationMarkerPosition(
                        //         latitude: 0, longitude: 0, accuracy: 2)),
                        // CurrentLocationLayer(
                        //     style: LocationMarkerStyle(marker: Icon(Icons.abc))),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
