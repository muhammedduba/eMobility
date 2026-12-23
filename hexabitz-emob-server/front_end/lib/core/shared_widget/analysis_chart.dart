// import 'dart:math';
//
// import 'package:emob_front/core/statics/statics.dart';
// import 'package:emob_front/core/ui_helpers/responsive.dart';
// import 'package:flutter/material.dart';
// import 'package:flutter_bloc/flutter_bloc.dart';
// import 'package:provider/provider.dart';
// import 'package:flutter/services.dart';
// import 'package:flutter/foundation.dart' show kIsWeb;
// import 'package:syncfusion_flutter_charts/charts.dart';
// import 'dart:ui' as ui;
//
// class AnalysisColumnSpacing extends StatefulWidget {
//   /// Creates the column chart with columns width and space change option
//   ///
//   ///
//   final List<ChartSampleData> data;
//   final List<String> columnSeriesTitle;
//   final String xAxisTitle;
//   final String title;
//   final double benchmark;
//   const AnalysisColumnSpacing(
//       {Key? key,
//       required this.data,
//       this.xAxisTitle = '',
//       this.title = '',
//       this.benchmark = 0,
//       this.columnSeriesTitle = const ['', '', '', '']})
//       : super(key: key);
//
//   @override
//   _AnalysisColumnSpacingState createState() => _AnalysisColumnSpacingState();
// }
//
// class _AnalysisColumnSpacingState extends State<AnalysisColumnSpacing> {
//   late double _columnWidth;
//   late double _columnSpacing;
//   List<ChartSampleData> chartData = [];
//   TooltipBehavior? _tooltipBehavior;
//   late ZoomPanBehavior _zoomingPanBehavior;
//   late GlobalKey<SfCartesianChartState> _cartesianChartKey;
// /*  Future<void> addToReport() async {
//     final reporting = Provider.of<Reporting>(context, listen: false);
//     final List<int> imageBytes = await _readImageData();
//     reporting.addChartToCurrentPdf(
//         MapEntry(
//           widget.title,
//           imageBytes,
//         ),
//         context);
//     if (CurrentPlatform.isMobile() || kIsWeb) {
//     } else {
//       await reporting.generateForCurrentPdf();
//     }
//   }*/
//
//   @override
//   void initState() {
//     // widget.controller!.addToReport = addToReport;
//     _cartesianChartKey = GlobalKey();
//     _zoomingPanBehavior = ZoomPanBehavior(
//         enablePanning: true,
//         enableDoubleTapZooming: true,
//         enablePinching: true,
//
//         /// To enable the selection zooming here.
//         enableSelectionZooming: true);
//     _columnWidth = 0.8;
//     _columnSpacing = 0.1;
//     _tooltipBehavior = TooltipBehavior(enable: true);
//
//     for (int i = 0; i < widget.data.first.graph!.details!.length; i++) {
//       List<double> yValues = [];
//       for (int j = 0; j < widget.data.length; j++) {
//         yValues.add(widget.data[j].graph!.details![i].value!);
//       }
//       chartData.add(ChartSampleData(
//           x: widget.data.first.graph!.details![i].date, y: yValues));
//     }
//
//     //#region test
// /*    chartData = <ChartSampleData>[
//       ChartSampleData(x: '1', y: [16, 8, 13, 15]),
//       ChartSampleData(x: '3', y: [3, 14, 6, 55]),
//       ChartSampleData(x: '4', y: [
//         _getRandomDouble(0, 50),
//         _getRandomDouble(0, 60),
//         _getRandomDouble(0, 45),
//         _getRandomDouble(0, 45)
//       ]),
//       ChartSampleData(x: '6', y: [
//         _getRandomDouble(0, 50),
//         _getRandomDouble(0, 60),
//         _getRandomDouble(0, 45),
//         _getRandomDouble(0, 45)
//       ]),
//       ChartSampleData(x: '7', y: [
//         _getRandomDouble(0, 50),
//         _getRandomDouble(0, 60),
//         _getRandomDouble(0, 45),
//         _getRandomDouble(0, 45)
//       ]),
//       ChartSampleData(x: '8', y: [
//         _getRandomDouble(0, 50),
//         _getRandomDouble(0, 60),
//         _getRandomDouble(0, 45),
//         _getRandomDouble(0, 45)
//       ]),
//       ChartSampleData(x: '10', y: [
//         _getRandomDouble(0, 50),
//         _getRandomDouble(0, 60),
//         _getRandomDouble(0, 45),
//         _getRandomDouble(0, 45)
//       ]),
//       ChartSampleData(x: '12', y: [
//         _getRandomDouble(0, 50),
//         _getRandomDouble(0, 60),
//         _getRandomDouble(0, 45),
//         _getRandomDouble(0, 45)
//       ]),
//       ChartSampleData(x: '13', y: [
//         _getRandomDouble(0, 50),
//         _getRandomDouble(0, 60),
//         _getRandomDouble(0, 45),
//         _getRandomDouble(0, 45)
//       ]),
//       ChartSampleData(x: '15', y: [
//         _getRandomDouble(0, 50),
//         _getRandomDouble(0, 60),
//         _getRandomDouble(0, 45),
//         _getRandomDouble(0, 45)
//       ]),
//       ChartSampleData(x: '17', y: [
//         _getRandomDouble(0, 50),
//         _getRandomDouble(0, 60),
//         _getRandomDouble(0, 45),
//         _getRandomDouble(0, 45)
//       ]),
//       ChartSampleData(x: '20', y: [
//         _getRandomDouble(0, 50),
//         _getRandomDouble(0, 60),
//         _getRandomDouble(0, 45),
//         _getRandomDouble(0, 45)
//       ]),
//       ChartSampleData(x: '21', y: [
//         _getRandomDouble(0, 50),
//         _getRandomDouble(0, 60),
//         _getRandomDouble(0, 45),
//         _getRandomDouble(0, 45)
//       ]),
//       ChartSampleData(x: '22', y: [
//         _getRandomDouble(0, 60),
//         _getRandomDouble(0, 60),
//         _getRandomDouble(0, 45),
//         _getRandomDouble(0, 45)
//       ]),
//       ChartSampleData(x: '23', y: [
//         _getRandomDouble(0, 50),
//         _getRandomDouble(0, 60),
//         _getRandomDouble(0, 45),
//         _getRandomDouble(0, 45)
//       ]),
//     ];*/
//     //#endregion
//     super.initState();
//   }
//
//   double _getRandomDouble(int min, int max) {
//     final Random random = Random();
//     return min + random.nextDouble() * (max - min);
//   }
//
//   Future<List<int>> _readImageData() async {
//     final ui.Image data =
//         await _cartesianChartKey.currentState!.toImage(pixelRatio: 1);
//     final ByteData? bytes =
//         await data.toByteData(format: ui.ImageByteFormat.png);
//     //_pngToJpg(bytes!.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
//     return bytes!.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
// /*    return _pngToJpg(
//         bytes!.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));*/
//   }
//
//   Widget _reportButton() {
//     return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
//       ElevatedButton(
//         onPressed: () async {
//           final reporting = Provider.of<Reporting>(context, listen: false);
//           final List<int> imageBytes = await _readImageData();
//           reporting.addChart(
//               MapEntry(
//                 widget.title,
//                 imageBytes,
//               ),
//               context);
//         },
//         child: Text(
//           StringsManager.add_to_report.tr(),
//           style: Theme.of(context).textTheme.bodyText1!.copyWith(
//               color: Colors.white,
//               // fontWeight: FontWeight.bold,
//               fontSize: 14),
//         ),
//       ),
//       const SizedBox(
//         width: 10,
//       ),
//       Consumer<Reporting>(builder: (ctx, reporting, child) {
//         return ElevatedButton(
//           style: ButtonStyle(
//               backgroundColor:
//                   MaterialStateProperty.all<Color>(Colors.blueAccent)),
//           onPressed: () async {
//             SmartDialog.showLoading(
//               animationType: SmartAnimationType.scale,
//               builder: (_) => const CustomLoading(type: 1),
//             );
//             if (CurrentPlatform.isMobile() || kIsWeb) {
//               Navigator.of(context)
//                   .pushReplacementNamed(AppRoutes.Current_Report_PAGE);
//             } else {
//               await reporting.generate();
//               SmartDialog.dismiss();
//             }
//             //PdfApi.openFile(pdfFile);
//             // reporting.documentDocument();
//             //  _renderPDF();
//           },
//           child: Text(
//             StringsManager.view_report.tr(),
//             style: Theme.of(context).textTheme.bodyText1!.copyWith(
//                 color: Colors.white,
//                 // fontWeight: FontWeight.bold,
//                 fontSize: 14),
//           ),
//         );
//       }),
//       const SizedBox(
//         width: 10,
//       ),
//       ElevatedButton(
//         style: ButtonStyle(
//             backgroundColor:
//                 MaterialStateColor.resolveWith((states) => Colors.orange)),
//         onPressed: () async {
//           /*if (isAddedToReport) {
//               } else {}*/
//           final reporting = Provider.of<Reporting>(context, listen: false);
//           ReportFileModel report = await reporting.savePDF(context);
//           BlocProvider.of<ReportBloc>(context, listen: false)
//               .add(SetReportData(reportFileModel: report));
//         },
//         child: Text(
//           StringsManager.save_report.tr(),
//           style: Theme.of(context).textTheme.bodyText1!.copyWith(
//               color: Colors.white,
//               // fontWeight: FontWeight.bold,
//               fontSize: 14),
//         ),
//       ),
//     ]);
//   }
//
//   Widget _zoomButton() {
//     return Container(
//       constraints: const BoxConstraints(maxWidth: 7 * 50),
//       padding: EdgeInsets.zero,
//       decoration: const BoxDecoration(
//         border: Border(
//           /*   left: BorderSide(color: Colors.red, width: 3),
//                 right: BorderSide(color: Colors.red, width: 3),
//                 top: BorderSide(color: Colors.red, width: 3),*/
//           bottom: BorderSide(color: AppColors.primaryColor, width: 3),
//         ),
//       ),
//       height: 30,
//       width: 7 * 50,
//       child: InkWell(
//           child: Row(mainAxisAlignment: MainAxisAlignment.center, children: <
//               Widget>[
//         SizedBox(
//           width: 50,
//           //  padding: const EdgeInsets.fromLTRB(0, 0, 0, 15),
//           child: Tooltip(
//             message: StringsManager.zoom_in.tr(),
//             child: IconButton(
//               padding: EdgeInsets.zero,
//               icon: const Icon(Icons.add, color: Colors.black),
//               onPressed: () {
//                 _zoomingPanBehavior.zoomIn();
//               },
//             ),
//           ),
//         ),
//         SizedBox(
//           width: 50,
//           //padding: const EdgeInsets.fromLTRB(0, 0, 0, 15),
//           child: Tooltip(
//             message: StringsManager.zoom_out.tr(),
//             child: IconButton(
//               padding: EdgeInsets.zero,
//               icon: const Icon(
//                 Icons.remove,
//                 color: Colors.black,
//               ),
//               onPressed: () async {
//                 _zoomingPanBehavior.zoomOut();
//               },
//             ),
//           ),
//         ),
//         SizedBox(
//           width: 50,
//           //padding: const EdgeInsets.fromLTRB(0, 0, 0, 15),
//           child: Tooltip(
//             message: StringsManager.pan_up.tr(),
//             child: IconButton(
//               padding: EdgeInsets.zero,
//               icon: const Icon(Icons.keyboard_arrow_up, color: Colors.black),
//               onPressed: () {
//                 _zoomingPanBehavior.panToDirection('top');
//               },
//             ),
//           ),
//         ),
//         SizedBox(
//           width: 50,
//           // padding: const EdgeInsets.fromLTRB(0, 0, 0, 15),
//           child: Tooltip(
//             message: StringsManager.pan_down.tr(),
//             child: IconButton(
//               padding: EdgeInsets.zero,
//               icon: const Icon(Icons.keyboard_arrow_down, color: Colors.black),
//               onPressed: () {
//                 _zoomingPanBehavior.panToDirection('bottom');
//               },
//             ),
//           ),
//         ),
//         SizedBox(
//           width: 50,
//           //  padding: const EdgeInsets.fromLTRB(0, 0, 0, 15),
//           child: Tooltip(
//             message: StringsManager.pan_left.tr(),
//             child: IconButton(
//               padding: EdgeInsets.zero,
//               icon: const Icon(Icons.keyboard_arrow_left, color: Colors.black),
//               onPressed: () {
//                 _zoomingPanBehavior.panToDirection('left');
//               },
//             ),
//           ),
//         ),
//         SizedBox(
//           width: 50,
//           // padding: const EdgeInsets.fromLTRB(0, 0, 0, 15),
//           child: Tooltip(
//             message: StringsManager.pan_right.tr(),
//             child: IconButton(
//               padding: EdgeInsets.zero,
//               icon: const Icon(Icons.keyboard_arrow_right, color: Colors.black),
//               onPressed: () {
//                 _zoomingPanBehavior.panToDirection('right');
//               },
//             ),
//           ),
//         ),
//         SizedBox(
//           width: 50,
//           // padding: const EdgeInsets.fromLTRB(0, 0, 0, 15),
//           child: Tooltip(
//             message: StringsManager.reset.tr(),
//             child: IconButton(
//               padding: EdgeInsets.zero,
//               icon: const Icon(Icons.refresh, color: Colors.black),
//               onPressed: () {
//                 _zoomingPanBehavior.reset();
//               },
//             ),
//           ),
//         ),
//       ])),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Column(mainAxisAlignment: MainAxisAlignment.start, children: [
//       _buildSpacingColumnChart(),
//       Responsive.isMobile(context)
//           ? Column(
//               children: [
//                 _zoomButton(),
//                 const SizedBox(
//                   height: 10,
//                 ),
//                 //  if (!kIsWeb)
//                 _reportButton(),
//               ],
//             )
//           : Row(
//               mainAxisAlignment: MainAxisAlignment.start,
//               children: [
//                 const SizedBox(
//                   width: 15,
//                 ),
//                 //if (!kIsWeb)
//                 _reportButton(),
//                 const Expanded(
//                   flex: 2,
//                   child: SizedBox(
//                     width: 10,
//                   ),
//                 ),
//                 _zoomButton(),
//                 const Expanded(
//                   flex: 4,
//                   child: SizedBox(
//                     width: 10,
//                   ),
//                 ),
//               ],
//             ),
//     ]);
//   }
//
//   ///Get the cartesian chart widget
//   SfCartesianChart _buildSpacingColumnChart() {
//     return SfCartesianChart(
//       key: _cartesianChartKey,
//       title: ChartTitle(
//           text: widget.title,
//           textStyle: TextStyle(
//               color: AppColors.appBarColor,
//               fontSize: Responsive.isMobile(context)
//                   ? 12
//                   : Responsive.isTablet(context)
//                       ? 14
//                       : 18,
//               fontStyle: FontStyle.normal,
//               fontWeight: FontWeight.bold)),
//       zoomPanBehavior: _zoomingPanBehavior,
//       plotAreaBorderWidth: 0,
//       // title: ChartTitle(text: 'Meters Consumption in the last 24 hours'),
//       primaryXAxis: CategoryAxis(
//         majorGridLines: const MajorGridLines(width: 0),
//       ),
//       primaryYAxis: NumericAxis(
//           plotBands: <PlotBand>[
//             PlotBand(
//                 verticalTextPadding: '1%',
//                 horizontalTextPadding: '1%',
//                 shouldRenderAboveSeries: true,
//                 text: StringsManager.benchmark.tr(),
//                 horizontalTextAlignment: TextAnchor.start,
//                 textAngle: 0,
//                 // verticalTextAlignment: TextAnchor.start,
//                 start: widget.benchmark,
//                 end: widget.benchmark,
//                 textStyle: const TextStyle(
//                     color: Colors.red,
//                     fontSize: 16,
//                     fontWeight: FontWeight.bold),
//                 borderColor: Colors.red,
//                 borderWidth: 2)
//           ],
//           minimum: 0,
//           //interval: 4,
//           axisLine: const AxisLine(width: 0),
//           majorTickLines: const MajorTickLines(size: 0)),
//       series: _getDefaultColumn(),
//
//       legend: const Legend(isVisible: true),
//       tooltipBehavior: _tooltipBehavior,
//     );
//   }
//
//   ///Get the column series
//   List<ColumnSeries<ChartSampleData, String>> _getDefaultColumn() {
//     return <ColumnSeries<ChartSampleData, String>>[
//       for (int i = 0; i < widget.data.length; i++)
//         ColumnSeries<ChartSampleData, String>(
//
//             /// To apply the column width here.
//             width: _columnWidth,
//
//             /// To apply the spacing betweeen to two columns here.
//             spacing: _columnSpacing,
//             dataSource: chartData,
//             color: Statics.materialColors[i % Statics.materialColors.length],
//             xValueMapper: (ChartSampleData sales, _) => sales.x as String,
//             yValueMapper: (ChartSampleData sales, _) => sales.y?[i] ?? 0,
//             name: widget.columnSeriesTitle[i]),
//     ];
//   }
//
//   @override
//   void dispose() {
//     SmartDialog.dismiss();
//     chartData.clear();
//     super.dispose();
//   }
// }
//
// ///Chart sample data
// class ChartSampleData {
//   /// Holds the datapoint values like x, y, etc.,
//   ChartSampleData(
//       {this.x,
//       this.y,
//       this.xValue,
//       this.yValue,
//       this.secondSeriesYValue,
//       this.thirdSeriesYValue,
//       this.pointColor,
//       this.size,
//       this.text,
//       this.open,
//       this.close,
//       this.low,
//       this.high,
//       this.volume});
//
//   /// Holds x value of the datapoint
//   final dynamic x;
//
//   /// Holds y value of the datapoint
//   final List<num>? y;
//
//   /// Holds x value of the datapoint
//   final dynamic xValue;
//
//   /// Holds y value of the datapoint
//   final num? yValue;
//
//   /// Holds y value of the datapoint(for 2nd series)
//   final num? secondSeriesYValue;
//
//   /// Holds y value of the datapoint(for 3nd series)
//   final num? thirdSeriesYValue;
//
//   /// Holds point color of the datapoint
//   final Color? pointColor;
//
//   /// Holds size of the datapoint
//   final num? size;
//
//   /// Holds datalabel/text value mapper of the datapoint
//   final String? text;
//
//   /// Holds open value of the datapoint
//   final num? open;
//
//   /// Holds close value of the datapoint
//   final num? close;
//
//   /// Holds low value of the datapoint
//   final num? low;
//
//   /// Holds high value of the datapoint
//   final num? high;
//
//   /// Holds open value of the datapoint
//   final num? volume;
// }
