import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:provider/provider.dart';
import 'package:scooter_app/core/data/provider/ble_provider.dart';
import 'package:scooter_app/features/resources/assets_manager.dart';
import 'package:scooter_app/features/resources/color_manager.dart';
import 'package:scooter_app/features/resources/strings_manager.dart';
import 'package:scooter_app/features/resources/values_manager.dart';

class BatteryScreenView extends StatefulWidget {
  const BatteryScreenView({super.key});

  @override
  State<BatteryScreenView> createState() => _BatteryScreenViewState();
}

class _BatteryScreenViewState extends State<BatteryScreenView> {
  String batteryLevel = '0';
  String remainingCapacity = '0';
  String batteryHealth = '0';
  String voltage = '0';
  String current = '0';
  String wattage = '0';
  String batteryTemperatures = '0 , 0';
  String designCapacity = '0';
  String numberOfCharges = '0';
  String numberOfFullCharges = '0';
  String cell1 = '0';
  String cell2 = '0';
  String cell3 = '0';
  String cell4 = '0';
  String cell5 = '0';
  String cell6 = '0';
  String cell7 = '0';
  String cell8 = '0';
  String cell9 = '0';
  String cell10 = '0';
  String batteryCalculatedDrainCapacity = '0';

  void setParams(List<num> params) {
    batteryLevel = params[31].toInt().toStringAsFixed(2);
    remainingCapacity = params[30].toDouble().toStringAsFixed(2);
    batteryHealth = params[38].toDouble().toStringAsFixed(2);
    voltage = params[33].toDouble().toStringAsFixed(2);
    current = params[32].toDouble().toStringAsFixed(2);
    wattage =
        (params[32].toDouble() * params[33].toDouble()).toStringAsFixed(2);
    batteryTemperatures =
        '${params[34].toDouble().toStringAsFixed(2)} , ${params[35].toDouble().toStringAsFixed(2)}';
    designCapacity = params[23].toDouble().toStringAsFixed(2);
    numberOfCharges = params[26].toDouble().toStringAsFixed(2);
    numberOfFullCharges = params[25].toDouble().toStringAsFixed(2);
    cell1 = params[39].toDouble().toStringAsFixed(2);
    cell2 = params[40].toDouble().toStringAsFixed(2);
    cell3 = params[41].toDouble().toStringAsFixed(2);
    cell4 = params[42].toDouble().toStringAsFixed(2);
    cell5 = params[43].toDouble().toStringAsFixed(2);
    cell6 = params[44].toDouble().toStringAsFixed(2);
    cell7 = params[45].toDouble().toStringAsFixed(2);
    cell8 = params[46].toDouble().toStringAsFixed(2);
    cell9 = params[47].toDouble().toStringAsFixed(2);
    cell10 = params[48].toDouble().toStringAsFixed(2);
    batteryCalculatedDrainCapacity = params[51].toDouble().toStringAsFixed(2);
  }

  @override
  Widget build(BuildContext context) {
    final bleProvider = Provider.of<BleProvider>(context);
    final size = MediaQuery.of(context).size;
    return Scaffold(
        appBar: AppBar(
          backgroundColor:
              Theme.of(context).colorScheme.background.withOpacity(0.3),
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
      padding: const EdgeInsets.only(left: AppPadding.p4, right: AppPadding.p4),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            child: Container(
              height: AppSize.s80,
              width: AppSize.s80,
              padding: const EdgeInsets.all(AppSize.s8),
              decoration: BoxDecoration(
                  color: ColorManager.lightGreen,
                  shape: BoxShape.circle,
                  border: Border.all(color: ColorManager.primary)),
              child: SvgPicture.asset(
                ImageAssets.boltWhite,
                fit: BoxFit.fitHeight,
              ),
            ),
          ),
          const SizedBox(height: AppSize.s4),
          Text(
            'Battery Info',
            style: Theme.of(context).textTheme.headlineLarge,
          ),
          const SizedBox(height: AppSize.s12),
          Expanded(
            child: Card(
              elevation: AppSize.s4,
              shape: RoundedRectangleBorder(
                borderRadius: const BorderRadius.all(
                  Radius.circular(AppSize.s12),
                ),
                side: BorderSide(
                    color: ColorManager.primary, width: AppSize.s1_5),
              ),
              child: StreamBuilder<List<num>>(
                stream: bleProvider.outputState,
                builder: (context, snapshot) {
                  if (snapshot.data != null) {
                    setParams(snapshot.data!);
                  }
                  return Container(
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
                          child: ListView(
                            shrinkWrap: true,
                            children: [
                              parameterTile('Battery level:', '$batteryLevel%'),
                              parameterTile('Remaining capacity (mAh):',
                                  remainingCapacity),
                              parameterTile(
                                  'Battery health:', '$batteryHealth%'),
                              parameterTile('Voltage (V):', voltage),
                              parameterTile('Current (A):', current),
                              parameterTile('Wattage (W):', wattage),
                              parameterTile('Battery temperatures (\u2103):',
                                  batteryTemperatures),
                              parameterTile(
                                  'Design capacity (mAh):', designCapacity),
                              parameterTile(
                                  'Number of charges:', numberOfCharges),
                              parameterTile('Number of full charges:',
                                  numberOfFullCharges),
                              parameterTile('Cell 1 (V):', cell1),
                              parameterTile('Cell 2 (V):', cell2),
                              parameterTile('Cell 3 (V):', cell3),
                              parameterTile('Cell 4 (V):', cell4),
                              parameterTile('Cell 5 (V):', cell5),
                              parameterTile('Cell 6 (V):', cell6),
                              parameterTile('Cell 7 (V):', cell7),
                              parameterTile('Cell 8 (V):', cell8),
                              parameterTile('Cell 9 (V):', cell9),
                              parameterTile('Cell 10 (V):', cell10),
                              parameterTile('battery Calculated Drain Capacity (mA) :', batteryCalculatedDrainCapacity)
                            ],
                          ),
                        )),
                  );
                },
              ),
            ),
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
              child: Center(
                  child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2.0),
                child: Text(value),
              )),
            )),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppPadding.p20),
          child:
              Divider(thickness: AppSize.s1_5, color: ColorManager.dividerGrey),
        ),
      ],
    );
  }
}
