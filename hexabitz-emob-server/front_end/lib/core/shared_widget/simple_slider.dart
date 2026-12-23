// /*
// import 'package:emob_front/core/theme/app_colors.dart';
// import 'package:flutter/material.dart';
// import 'package:ixora_garphs_hexabitz_mk/core/theme/app_colors.dart';
// import 'package:syncfusion_flutter_core/theme.dart';
// import 'package:syncfusion_flutter_sliders/sliders.dart';
// import 'package:intl/intl.dart' show NumberFormat;
//
// import 'slider_utils.dart';
//
// class SimpleSlider extends StatefulWidget {
//   final String title;
//   final int intiValue;
//   final bool enable;
//   final Function(double)? onChange;
//   final Function(double)? onChangeEnd;
//   const SimpleSlider(
//       {Key? key, this.title = '', this.onChange, this.onChangeEnd,  this.intiValue=0,  this.enable=true})
//       : super(key: key);
//
//   @override
//   State<SimpleSlider> createState() => _SimpleSliderState();
// }
//
// class _SimpleSliderState extends State<SimpleSlider> {
//   double _labelSliderValue = 0.0;
//
//
//   @override
//   void initState() {
//     super.initState();
//     _labelSliderValue=widget.intiValue.toDouble();
//   }
//
//   Widget _buildWebLayout() {
//     return Container(
//       alignment: Alignment.center,
//       child: Container(
//         alignment: Alignment.center,
//         width: MediaQuery.of(context).size.width >= 1000 ? 550 : 440,
//         child: _buildMobileLayout(),
//       ),
//     );
//   }
//
//   /// Renders a text widget with left alignment and padding
//   Widget title(String text) {
//     return Align(
//       alignment: AlignmentDirectional.centerStart,
//       child: Padding(
//           padding: const EdgeInsetsDirectional.only(start: 25),
//           child: Text(
//             text,
//             style: Theme.of(context)
//                 .textTheme
//                 .headline4!
//                 .copyWith(color: AppColors.accentColor),
//           )),
//     );
//   }
//
//   Widget _buildMobileLayout() {
//     // final double padding = MediaQuery.of(context).size.width / 10.0;
//     return Container(
//         padding: const EdgeInsets.fromLTRB(10, 0, 10, 0),
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: <Widget>[
//             title(widget.title),
//             SizedBox(height: 30, child: _sliderWithLabelCustomization()),
//             columnSpacing30,
//           ],
//         ));
//   }
//
//   SfSliderTheme _sliderWithLabelCustomization() {
//
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       if(!widget.enable){
//         setState(() {
//           _labelSliderValue = 0.0;
//         });
//       }
//     });
//     return SfSliderTheme(
//         data: SfSliderThemeData(
//           tooltipBackgroundColor: AppColors.accentColor,
//           disabledActiveTrackColor: AppColors.darkGrey,
//           disabledInactiveTrackColor:AppColors.darkGrey ,
//           disabledThumbColor: AppColors.darkGrey,
//         ),
//         child: SfSlider(
//           showLabels: true,
//           interval: 20,
//           min: 0,
//           max: 100,
//           stepSize: 1.0,
//           edgeLabelPlacement: EdgeLabelPlacement.inside,
//           value: _labelSliderValue,
//           onChangeEnd:widget.enable? (dynamic values) {
//             // print("onChangeEnd:$values");
//             if (widget.onChangeEnd != null) {
//               widget.onChangeEnd!(values);
//             }
//             setState(() {
//               _labelSliderValue = values as double;
//             });
//           }:null,
//           onChanged:widget.enable? (dynamic values) {
//             // print("onChanged:${values.round()}");
//             if (widget.onChange != null) {
//               widget.onChange!(values);
//             }
//             setState(() {
//               _labelSliderValue = values as double;
//             });
//           }:null,
//           enableTooltip: true,
//           numberFormat: NumberFormat('#'),
//         ));
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return LayoutBuilder(
//         builder: (BuildContext context, BoxConstraints constraints) {
//       final Widget slider = _buildWebLayout();
//       return constraints.maxHeight > 325
//           ? slider
//           : SingleChildScrollView(child: SizedBox(height: 325, child: slider));
//     });
//   }
// }
// */
