import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:location/location.dart';
import 'package:scooter_app/presentation/resources/assets_manager.dart';
import 'package:scooter_app/presentation/resources/color_manager.dart';
import 'package:scooter_app/presentation/resources/values_manager.dart';
import 'package:lottie/lottie.dart' as lottie;
import 'package:url_launcher/url_launcher.dart';

class MapScreenAlternateView extends StatefulWidget {
  const MapScreenAlternateView({super.key});

  @override
  State<MapScreenAlternateView> createState() => _MapScreenAlternateViewState();
}

class _MapScreenAlternateViewState extends State<MapScreenAlternateView> {
  final _mapController = MapController();
  Location location = new Location();
  late LocationData _locationData;
  bool isgettinglocation = false;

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
    getLocation().then((_) {
      setState(() {
        isgettinglocation = false;
      });
    });
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: AppBar(
          backgroundColor:
              Theme.of(context).colorScheme.background.withOpacity(0.3),
          title: Text(
            'Location',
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
                    : Text('Damn nigga')),
          ),
        ),
      ),
    );
  }
}
