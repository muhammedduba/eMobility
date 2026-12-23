import 'package:easy_localization/easy_localization.dart';
import 'package:emob_front/core/public/strings_manager.dart';
import 'package:emob_front/core/theme/app_colors.dart';
import 'package:emob_front/features/dashboard/models/dashborad_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class MapScreenView extends StatefulWidget {
  final List<ScooterDashboard> scooters;
  const MapScreenView({super.key, required this.scooters});

  @override
  State<MapScreenView> createState() => _MapScreenViewState();
}

class _MapScreenViewState extends State<MapScreenView> {
  final _mapController = MapController();
  double centerLatitude = 36.20;
  double centerLongitude = 37.14;

  @override
  void initState() {
    _getCenter();
    super.initState();
  }

  _getCenter() {
    double sumLatitude = 0;
    double sumLongitude = 0;
    for (int i = 0; i < widget.scooters.length; i++) {
      sumLatitude += double.parse(widget.scooters[i].latitude ?? '36.20');
      sumLongitude += double.parse(widget.scooters[i].longitude ?? '37.14');
    }
    if (widget.scooters.isNotEmpty) {
      centerLatitude = sumLatitude / widget.scooters.length;
      centerLongitude = sumLongitude / widget.scooters.length;
    }
  }

  @override
  dispose() {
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
        padding: const EdgeInsets.only(bottom: 8, left: 4, right: 4),
        child: Card(
          elevation: 4,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(
              Radius.circular(12),
            ),
            side: BorderSide(color: AppColors.primaryColor, width: 1.5),
          ),
          child: Container(
            //width: double.infinity,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.secondary,
              borderRadius: const BorderRadius.all(
                Radius.circular(12),
              ),
            ),
            child: ClipRRect(
              borderRadius: const BorderRadius.all(
                Radius.circular(12),
              ),
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  center: LatLng(centerLatitude, centerLongitude),
                  rotation: 0,
                  //LatLng(0, 0),
                  zoom: 18,
                  maxZoom: 18,
                ),
                nonRotatedChildren: [
                  Padding(
                    padding: const EdgeInsets.all(4),
                    child: Container(
                      alignment: Alignment.bottomRight,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        //color: Colors.white,
                      ),
                      child: Card(
                        child: IconButton(
                          onPressed: () {
                            /* _mapController.move(
                                    LatLng(_locationData.latitude!,
                                        _locationData.longitude!),
                                    18,
                                  );*/
                          },
                          icon: Icon(
                            Icons.my_location_rounded,
                            color: AppColors.slidMenuBackgroundColor,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'dev.fleaflet.flutter_map.example',
                  ),
                  MarkerLayer(
                      markers: widget.scooters
                          .map(
                            (scooter) => Marker(
                                width: 40,
                                height: 40,
                                point: LatLng(double.parse(scooter.latitude!),
                                    double.parse(scooter.longitude!)),
                                builder: (ctx) =>
                                    const Icon(Icons.electric_scooter)
                                //anchorPos: anchorPos,
                                ),
                          )
                          .toList()),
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
