import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:scooter_app/app/shared_widget/simple_slider.dart';
import 'package:scooter_app/app/shared_widgets.dart';
import 'package:scooter_app/presentation/resources/assets_manager.dart';
import 'package:scooter_app/presentation/resources/color_manager.dart';
import 'package:scooter_app/presentation/resources/strings_manager.dart';
import 'package:scooter_app/presentation/resources/values_manager.dart';
import 'package:scooter_app/presentation/settings/settings_viewmodel.dart';

import 'widgets/mode_item.dart';

class SettingsScreenView extends StatefulWidget {
  const SettingsScreenView({super.key});

  @override
  State<SettingsScreenView> createState() => _SettingsScreenViewState();
}

class _SettingsScreenViewState extends State<SettingsScreenView> {
  final TextEditingController speedLimitController = TextEditingController();


  int speedLimit = 0;
  bool isInit = false;

  final GlobalKey<FormState> _formField = GlobalKey<FormState>();

  final SettingsViewModel _viewModel = SettingsViewModel();

  @override
  void initState() {
    _viewModel.start(context);
    super.initState();
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
        body: _getContentWidget(size));
  }

  Widget _getContentWidget(Size size) {
    return StreamBuilder<List<num>>(
        stream: _viewModel.outData,
        builder: (context, snapshot) {
          if (snapshot.data != null) {
            speedLimitController.text = snapshot.data![0].toString();
            speedLimit= snapshot.data![0] as int ;
            return Padding(
              padding: const EdgeInsets.only(
                  left: AppPadding.p4, right: AppPadding.p4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Center(
                    child: Container(
                      height: AppSize.s80,
                      width: AppSize.s80,
                      padding: const EdgeInsets.all(AppSize.s8),
                      decoration: BoxDecoration(
                          color: ColorManager.lightGreen,
                          shape: BoxShape.circle,
                          border: Border.all(color: ColorManager.primary)),
                      child: SvgPicture.asset(
                        ImageAssets.settingsPrimary,
                        fit: BoxFit.fitHeight,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSize.s4),
                  Text(
                    AppStrings.settings.tr(),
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
                      child: Form(
                        key: _formField,
                        child: Container(
                          //width: double.infinity,
                          width: size.width * 0.95,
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
                                padding:
                                    const EdgeInsets.only(top: AppPadding.p12),
                                child: Column(
                                  children: [
                                 /*   parameterTile(
                                        AppStrings.speedLimit.tr(), size),*/
                                    getCardTitle("Mode & Speed",context),
                                    StreamBuilder<int>(
                                      stream: _viewModel.outMode,
                                      builder: (context, snapshot) {
                                        if(snapshot.data!=null) {

                                          //print(snapshot.data!);
                                          return Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceEvenly,
                                          children: [
                                            ModeItem(
                                              onTap: (){
                                                _viewModel.setMode(0);
                                              },
                                              isChosen: snapshot.data! == 0
                                                  ? true
                                                  : false,
                                            ),
                                            ModeItem(
                                              onTap: (){
                                                _viewModel.setMode(1);
                                              },
                                              isChosen: snapshot.data! == 1
                                                  ? true
                                                  : false,
                                              icon: Icons.eco,
                                              title: 'Eco',
                                            ),
                                            ModeItem(
                                              onTap: (){
                                                _viewModel.setMode(2);
                                              },
                                              isChosen: snapshot.data! == 2
                                                  ? true
                                                  : false,
                                              icon: Icons.directions_run,
                                              title: 'Sport',
                                            ),
                                          ],
                                        );
                                        }
                                        return const SizedBox();
                                      }
                                    ),
                                    const SizedBox(height: 10,),
                                    StreamBuilder<bool>(
                                        stream: _viewModel.outLimitSpeedShouldWork,
                                        builder: (context, snapshot) {
                                          print(">>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>>$speedLimit");
                                          bool enable=(snapshot.data??false);
                                          return SimpleSlider(
                                              enable: enable,
                                              title: 'Speed Limit',
                                              intiValue:speedLimit ,
                                              onChange: (value) {
                                                _viewModel.setLimitSpeed(value);
                                                speedLimit = value;
                                              });
                                        }
                                    ),
                                    const Spacer(),
                                    StreamBuilder<bool>(
                                        stream: _viewModel.outAreAllInputsValid,
                                        builder: (context, snapshot) {
                                          bool enable = false;
                                          if (snapshot.data != null) {
                                            enable = snapshot.data!;
                                          }
                                          return ElevatedButton(
                                            style:  ButtonStyle(
                                              padding: MaterialStateProperty.all<EdgeInsetsGeometry>(
                                                const EdgeInsets.symmetric(horizontal: 50,vertical: 10)
                                              ),
                                              shape:MaterialStateProperty.all<RoundedRectangleBorder>(
                                                  RoundedRectangleBorder(
                                                      borderRadius: BorderRadius.circular(10.0),
                                                  )
                                              ),
                                            ),
                                            onPressed: enable
                                                ? () async {
                                                    if (_formField.currentState!
                                                        .validate()) {
                                                      _viewModel.save();
                                                    }
                                                  }
                                                : null,
                                            child: Text(AppStrings.save.tr(),style: Theme.of(context).textTheme.headlineLarge,),
                                          );
                                        }),
                                    const Spacer(),
                                  ],
                                ),
                              )),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }
          return Center(
            child: Container(
              padding: const EdgeInsets.all(4),
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                color: ColorManager.primary,
              ),
            ),
          );
        });
  }

  Widget parameterTile(title, Size size) {
    return Column(
      children: [
        ListTile(
            title: Text(
              title,
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            trailing: SizedBox(
              width: size.width * 0.4,
              height: 50,
              child: Center(
                  child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2.0),
                child: TextFormField(
                    controller: speedLimitController,
                    maxLength: 2,
                    buildCounter: null,
                    keyboardType: TextInputType.number,
                    inputFormatters: <TextInputFormatter>[
                      FilteringTextInputFormatter.digitsOnly
                    ],
                    decoration: InputDecoration(
                      enabledBorder: OutlineInputBorder(
                          borderSide: BorderSide(color: ColorManager.primary)),
                      focusedBorder: OutlineInputBorder(
                          borderSide:
                              BorderSide(color: ColorManager.boldPrimary)),
                      disabledBorder: UnderlineInputBorder(
                          borderSide:
                              BorderSide(color: ColorManager.darkPrimary)),
                      hintText: title,
                      contentPadding: const EdgeInsets.all(10),
                      counterText: "",
                      //filled: true,
                      fillColor: const Color.fromARGB(255, 255, 255, 255),
                    ),
                    validator: (value) {
                      if ((value ?? '').isEmpty) {
                        return AppStrings.thisFieldCannotBeEmpty.tr();
                      }
                      if (int.parse(value ?? ' 0') > 22 ||
                          int.parse(value ?? ' 0') < 5) {
                        return AppStrings.speedLimitMustBeBetween.tr();
                      }
                      return null;
                    }),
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
