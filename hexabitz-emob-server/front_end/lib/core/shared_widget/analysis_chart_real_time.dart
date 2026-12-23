/*
//import 'dart:async';
//import 'dart:math';

import 'package:flutter/material.dart';

import 'package:syncfusion_flutter_charts/charts.dart';

import '../di/di.dart';
import '../public/interface.dart';
import '../statics/statics.dart';
import '../theme/app_colors.dart';

class AnalysisChart extends StatefulWidget {
  /// Creates the column chart with columns width and space change option
  ///
  ///
  final List<String> columnSeriesTitle;
  final String xAxisTitle;
  final String title;
  final double benchmark;
  final List<GraphDataType> graphDataType;
  final List<int> seriesColors;
  final bool isForLemna;

  const AnalysisChart(
      {Key? key,
      this.xAxisTitle = 'ABC',
      this.title = '',
      this.benchmark = 0,
      this.graphDataType = const [GraphDataType.lemnaPressure],
      this.columnSeriesTitle = const ['A', 'B', 'C', 'D'],
      this.seriesColors = const [0, 1, 2, 3, 4],
      this.isForLemna = false})
      : super(key: key);

  @override
  State<AnalysisChart> createState() => _AnalysisChartState();
}

class _AnalysisChartState extends State<AnalysisChart> {
  //List<_ChartSampleData> chartData = [];
  TooltipBehavior? _tooltipBehavior;
  late ZoomPanBehavior _zoomingPanBehavior;
  late GlobalKey<SfCartesianChartState> _cartesianChartKey;
  List<List<dynamic>> chartData = [];
  late int count;
  ChartSeriesController? _chartSeriesController1;
  ChartSeriesController? _chartSeriesController2;
  ChartSeriesController? _chartSeriesController3;
  ChartSeriesController? _chartSeriesController4;
  List<dynamic>? chartSeriesController = [];

  late final ViewModel _viewModelTem;
  int lemanId = -1;

  //late Timer _timer;

  @override
  void initState() {
    // widget.controller!.addToReport = addToReport;
    count = 1;
    chartSeriesController = <dynamic>[
      _chartSeriesController1,
      _chartSeriesController2,
      _chartSeriesController3,
      _chartSeriesController4
    ];
    for (int i = 0; i < 4; ++i) {
      List<_ChartSampleData> chartDataTem = [
        _ChartSampleData(x: '0', y: 0),
      ];
      chartData.add(chartDataTem);
    }

    // _timer = Timer.periodic(Duration(milliseconds: 1000), _updateDataSource);
*/
/*    _timer = Timer.periodic(const Duration(milliseconds: 1000), (timer) {
      for (int i = 0; i < widget.columnSeriesTitle.length; i++) {
        _updateDataSource(timer, chartData[i] as List<_ChartSampleData>,
            chartSeriesController![i]);
      }
    });*//*


    if (widget.isForLemna) {
      _viewModelTem = instance<LemnaViewModelTem>();
      (_viewModelTem as LemnaViewModelTem)
          .outAreAllInputsValid
          .listen((lemnaID) {
        lemanId = lemnaID;
        for (int i = 0; i < widget.columnSeriesTitle.length; i++) {
          int length = chartData[i].length;
          chartData[i].clear();
          chartData[i].add(_ChartSampleData(x: '0', y: 0));
          (chartSeriesController![i] as ChartSeriesController).updateDataSource(
              removedDataIndexes: List.generate((length), (index) => index),
              addedDataIndex: 0);

          // chartData.clear();
          */
/*  for (int j = 0; j < 4; ++j) {
            chartData[j].add( _ChartSampleData(x: '0', y: 0));
          }*//*

          //  ( chartSeriesController![i] as ChartSeriesController).animate();
        }
        count = 1;
      });
    } else {
      _viewModelTem = instance<DashBoardViewModelTem>();
    }

    _cartesianChartKey = GlobalKey();
    _zoomingPanBehavior = ZoomPanBehavior(
        enablePanning: true,
        enableDoubleTapZooming: true,
        enablePinching: true,

        /// To enable the selection zooming here.
        enableSelectionZooming: true);
    _tooltipBehavior = TooltipBehavior(
        enable: true,
        // Formatting the tooltip text
        format: 'point.y');

    if (!widget.isForLemna) {
      (_viewModelTem as DashBoardViewModelTem).outAreGraphsData.listen((data) {
        for (int i = 0; i < widget.columnSeriesTitle.length; i++) {
          chartData[i].add(_getChartSampleData(widget.graphDataType[i], data));
          _updateDataSource(chartData[i] as List<_ChartSampleData>,
              chartSeriesController![i]);
        }
      });
    } else {
      (_viewModelTem as LemnaViewModelTem).outData.listen((data) {
        for (int i = 0; i < widget.columnSeriesTitle.length; i++) {
          if (data.lemnas != null && (data.lemnas?.length ?? 0) > 0) {
            chartData[i].add(_getChartSampleDataForLemna(
                widget.graphDataType[i],
                data,
                lemanId == -1 ? (data.lemnas![0].lemnaId!) : lemanId));
            _updateDataSource(chartData[i] as List<_ChartSampleData>,
                chartSeriesController![i]);
          }
        }
      });
    }

    //#endregion
    super.initState();
  }

*/
/*  double _getRandomDouble(int min, int max) {
    final Random random = Random();
    return min + random.nextDouble() * (max - min);
  }*//*


  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: _buildSpacingColumnChart(),
    ) */
/*Column(
        mainAxisAlignment: MainAxisAlignment.start,
        children: [_buildSpacingColumnChart() *//*
 */
/*, _zoomButton()*//*
 */
/*])*//*
;
  }

  ///Get the cartesian chart widget
  SfCartesianChart _buildSpacingColumnChart() {
    return SfCartesianChart(
      key: _cartesianChartKey,
      title: ChartTitle(
          text: widget.title,
          textStyle: TextStyle(
              color: AppColors.appBarColor,
              fontSize: 18,
              fontStyle: FontStyle.normal,
              fontWeight: FontWeight.bold)),
      zoomPanBehavior: _zoomingPanBehavior,
      plotAreaBorderWidth: 0,
      // title: ChartTitle(text: 'Meters Consumption in the last 24 hours'),
      primaryXAxis: NumericAxis(
          majorGridLines: const MajorGridLines(width: 0), isVisible: false),
      primaryYAxis: NumericAxis(
*/
/*          plotBands: <PlotBand>[
            PlotBand(
                verticalTextPadding: '1%',
                horizontalTextPadding: '1%',
                shouldRenderAboveSeries: true,
                text: 'Benchmark',
                horizontalTextAlignment: TextAnchor.start,
                textAngle: 0,
                // verticalTextAlignment: TextAnchor.start,
                start: widget.benchmark,
                end: widget.benchmark,
                textStyle: const TextStyle(
                    color: Colors.red,
                    fontSize: 16,
                    fontWeight: FontWeight.bold),
                borderColor: Colors.red,
                borderWidth: 2)
          ],*//*

          //minimum: 0,
          //interval: 4,
          axisLine: const AxisLine(width: 0),
          majorTickLines: const MajorTickLines(size: 0)),
      series: _getDefaultColumn(),

      legend: Legend(
          isVisible: widget.columnSeriesTitle.length == 1 ? false : true,
          position: LegendPosition.auto,
          textStyle: TextStyle(
              color: AppColors.accentColor, fontWeight: FontWeight.bold)),
      tooltipBehavior: _tooltipBehavior,
    );
  }

  ///Get the column series
  List<LineSeries<_ChartSampleData, int>> _getDefaultColumn() {
    List<LineSeries<_ChartSampleData, int>> lineSeries = [];
    for (int i = 0; i < widget.columnSeriesTitle.length; i++) {
      lineSeries.add(LineSeries<_ChartSampleData, int>(

          /// To apply the column width here.
          // width: _columnWidth,
          onRendererCreated: (ChartSeriesController controller) {
            // Assigning the controller to the _chartSeriesController.
            chartSeriesController![i] = controller;
          },

          /// To apply the spacing betweeen to two columns here.
          // spacing: _columnSpacing,
          markerSettings: const MarkerSettings(isVisible: true),
          dataSource: chartData[i] as List<_ChartSampleData>,
          color: Statics.materialColors[widget.seriesColors[i]],
          xValueMapper: (_ChartSampleData sales, _) => int.parse(sales.x),
          yValueMapper: (_ChartSampleData sales, _) => sales.y,
          name: widget.columnSeriesTitle[i]));
    }
    return lineSeries;
  }

  @override
  void dispose() {
    //chartData.clear();
    //_timer.cancel();

    chartData[0].clear();
    chartData[1].clear();
    chartData[2].clear();
    chartData[3].clear();
    //_viewModelTem.dispose();
    super.dispose();
  }

*/
/*  void _updateDataSource(Timer timer, List<_ChartSampleData> chartData,
      ChartSeriesController chartSeriesController) {
    chartData.add(
        _ChartSampleData(x: count.toString(), y: _getRandomDouble(0, 100)));
    if (chartData.length == 20) {
      chartData.removeAt(0);
      chartSeriesController.updateDataSource(
        addedDataIndexes: <int>[chartData.length - 1],
        removedDataIndexes: <int>[0],
      );
    } else {
      chartSeriesController.updateDataSource(
        addedDataIndexes: <int>[chartData.length - 1],
      );
    }
    count = count + 1;
  }*//*

  void _updateDataSource(List<_ChartSampleData> chartData,
      ChartSeriesController chartSeriesController) {
    if (chartData.length == 20) {
      chartData.removeAt(0);
      chartSeriesController.updateDataSource(
        addedDataIndexes: <int>[chartData.length - 1],
        removedDataIndexes: <int>[0],
      );
    } else {
      chartSeriesController.updateDataSource(
        addedDataIndexes: <int>[chartData.length - 1],
      );
    }
    count = count + 1;
  }

  _ChartSampleData _getChartSampleData(
      GraphDataType graphDataType, DashboardModel data) {
    switch (graphDataType) {
      case GraphDataType.lemnaTemperature:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                .lemnaData
                ?.firstWhere(
                    (caseData) => caseData.sensorName == 'LemnaTemp')
                .value ??
                0.0);
      case GraphDataType.lemnaHumidity:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                .lemnaData
                ?.firstWhere(
                    (caseData) => caseData.sensorName == 'LemnaHumdity')
                .value ??
                0.0);
      case GraphDataType.lemnaPressure:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                .lemnaData
                ?.firstWhere(
                    (caseData) => caseData.sensorName == 'Pressure')
                .value ??
                0.0);
      case GraphDataType.jungfrauHumidity:
        return _ChartSampleData(x: count.toString(), y: data.oBHumidity);
      case GraphDataType.jungfrauTemperature:
        return _ChartSampleData(x: count.toString(), y: data.oBTemp);
      case GraphDataType.ntc1:
        return _ChartSampleData(x: count.toString(), y: data.ntc1);
      case GraphDataType.ntc2:
        return _ChartSampleData(x: count.toString(), y: data.ntc2);
      case GraphDataType.ntc3:
        return _ChartSampleData(x: count.toString(), y: data.ntc3);
      case GraphDataType.ntc4:
        return _ChartSampleData(x: count.toString(), y: data.ntc4);
      case GraphDataType.accelerometerX:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                .lemnaData
                ?.firstWhere((caseData) => caseData.sensorName == 'Accx')
                .value ??
                0.0);
      case GraphDataType.accelerometerY:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                .lemnaData
                ?.firstWhere((caseData) => caseData.sensorName == 'Accy')
                .value ??
                0.0);
      case GraphDataType.accelerometerZ:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                .lemnaData
                ?.firstWhere((caseData) => caseData.sensorName == 'Accz')
                .value ??
                0.0);
      case GraphDataType.gyrometerX:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                .lemnaData
                ?.firstWhere((caseData) => caseData.sensorName == 'Gryx')
                .value ??
                0.0);
      case GraphDataType.gyrometerY:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                .lemnaData
                ?.firstWhere((caseData) => caseData.sensorName == 'Gryy')
                .value ??
                0.0);

      case GraphDataType.gyrometerZ:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                .lemnaData
                ?.firstWhere((caseData) => caseData.sensorName == 'Gryz')
                .value ??
                0.0);
      case GraphDataType.pitch:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                .lemnaData
                ?.firstWhere((caseData) => caseData.sensorName == 'pitch')
                .value ??
                0.0);
      case GraphDataType.yaw:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                .lemnaData
                ?.firstWhere((caseData) => caseData.sensorName == 'Yaw')
                .value ??
                0.0);
      case GraphDataType.roll:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                .lemnaData
                ?.firstWhere((caseData) => caseData.sensorName == 'Roll')
                .value ??
                0.0);

      case GraphDataType.lightSensorRed:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                .lemnaData
                ?.firstWhere(
                    (caseData) => caseData.sensorName == 'LightRed')
                .value ??
                0.0);
      case GraphDataType.lightSensorBlue:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                .lemnaData
                ?.firstWhere(
                    (caseData) => caseData.sensorName == 'LightBlue')
                .value ??
                0.0);

      case GraphDataType.lightSensorGreen:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                .lemnaData
                ?.firstWhere(
                    (caseData) => caseData.sensorName == 'LightGreen')
                .value ??
                0.0);
      default:
        return _ChartSampleData(x: count.toString(), y: data.ntc1);
    }
  }

  _ChartSampleData _getChartSampleDataForLemna(
      GraphDataType graphDataType, LemnasModel data, int lemanId) {
    switch (graphDataType) {
      case GraphDataType.lemnaTemperature:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                    ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                    .lemnaData
                    ?.firstWhere(
                        (caseData) => caseData.sensorName == 'LemnaTemp')
                    .value ??
                0.0);
      case GraphDataType.lemnaHumidity:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                    ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                    .lemnaData
                    ?.firstWhere(
                        (caseData) => caseData.sensorName == 'LemnaHumdity')
                    .value ??
                0.0);
      case GraphDataType.lemnaPressure:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                    ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                    .lemnaData
                    ?.firstWhere(
                        (caseData) => caseData.sensorName == 'Pressure')
                    .value ??
                0.0);
      case GraphDataType.jungfrauHumidity:
        return _ChartSampleData(x: count.toString(), y: data.oBHumidity);
      case GraphDataType.jungfrauTemperature:
        return _ChartSampleData(x: count.toString(), y: data.oBTemp);
      case GraphDataType.ntc1:
        return _ChartSampleData(x: count.toString(), y: data.ntc1);
      case GraphDataType.ntc2:
        return _ChartSampleData(x: count.toString(), y: data.ntc2);
      case GraphDataType.ntc3:
        return _ChartSampleData(x: count.toString(), y: data.ntc3);
      case GraphDataType.ntc4:
        return _ChartSampleData(x: count.toString(), y: data.ntc4);
      case GraphDataType.accelerometerX:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                    ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                    .lemnaData
                    ?.firstWhere((caseData) => caseData.sensorName == 'Accx')
                    .value ??
                0.0);
      case GraphDataType.accelerometerY:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                    ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                    .lemnaData
                    ?.firstWhere((caseData) => caseData.sensorName == 'Accy')
                    .value ??
                0.0);
      case GraphDataType.accelerometerZ:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                    ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                    .lemnaData
                    ?.firstWhere((caseData) => caseData.sensorName == 'Accz')
                    .value ??
                0.0);
      case GraphDataType.gyrometerX:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                    ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                    .lemnaData
                    ?.firstWhere((caseData) => caseData.sensorName == 'Gryx')
                    .value ??
                0.0);
      case GraphDataType.gyrometerY:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                    ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                    .lemnaData
                    ?.firstWhere((caseData) => caseData.sensorName == 'Gryy')
                    .value ??
                0.0);

      case GraphDataType.gyrometerZ:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                    ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                    .lemnaData
                    ?.firstWhere((caseData) => caseData.sensorName == 'Gryz')
                    .value ??
                0.0);
      case GraphDataType.pitch:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                    ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                    .lemnaData
                    ?.firstWhere((caseData) => caseData.sensorName == 'pitch')
                    .value ??
                0.0);
      case GraphDataType.yaw:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                    ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                    .lemnaData
                    ?.firstWhere((caseData) => caseData.sensorName == 'Yaw')
                    .value ??
                0.0);
      case GraphDataType.roll:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                    ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                    .lemnaData
                    ?.firstWhere((caseData) => caseData.sensorName == 'Roll')
                    .value ??
                0.0);

      case GraphDataType.lightSensorRed:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                    ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                    .lemnaData
                    ?.firstWhere(
                        (caseData) => caseData.sensorName == 'LightRed')
                    .value ??
                0.0);
      case GraphDataType.lightSensorBlue:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                    ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                    .lemnaData
                    ?.firstWhere(
                        (caseData) => caseData.sensorName == 'LightBlue')
                    .value ??
                0.0);

      case GraphDataType.lightSensorGreen:
        return _ChartSampleData(
            x: count.toString(),
            y: data.lemnas
                    ?.firstWhere((lemna) => lemna.lemnaId == lemanId)
                    .lemnaData
                    ?.firstWhere(
                        (caseData) => caseData.sensorName == 'LightGreen')
                    .value ??
                0.0);
      default:
        return _ChartSampleData(x: count.toString(), y: data.ntc1);
    }
  }
}

///Chart sample data
class _ChartSampleData {
  /// Holds the datapoint values like x, y, etc.,
  _ChartSampleData({this.x, this.y});

  /// Holds x value of the datapoint
  final dynamic x;

  /// Holds y value of the datapoint
  final num? y;

*/
/*  /// Holds x value of the datapoint
  final dynamic xValue;

  /// Holds y value of the datapoint
  final num? yValue;

  /// Holds y value of the datapoint(for 2nd series)
  final num? secondSeriesYValue;

  /// Holds y value of the datapoint(for 3nd series)
  final num? thirdSeriesYValue;

  /// Holds point color of the datapoint
  final Color? pointColor;

  /// Holds size of the datapoint
  final num? size;

  /// Holds datalabel/text value mapper of the datapoint
  final String? text;

  /// Holds open value of the datapoint
  final num? open;

  /// Holds close value of the datapoint
  final num? close;

  /// Holds low value of the datapoint
  final num? low;

  /// Holds high value of the datapoint
  final num? high;

  /// Holds open value of the datapoint
  final num? volume;*//*

}

enum GraphDataType {
  lemnaTemperature,
  lemnaHumidity,
  lemnaPressure,
  jungfrauHumidity,
  jungfrauTemperature,
  ntc1,
  ntc2,
  ntc3,
  ntc4,
  accelerometerX,
  accelerometerY,
  accelerometerZ,
  gyrometerX,
  gyrometerY,
  gyrometerZ,
  pitch,
  yaw,
  roll,
  lightSensorRed,
  lightSensorBlue,
  lightSensorGreen
}
*/
