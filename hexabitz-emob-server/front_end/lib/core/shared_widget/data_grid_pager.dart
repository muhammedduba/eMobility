
import 'package:emob_front/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_core/theme.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';

import 'grid_data_source.dart';

class DataGridPager extends StatefulWidget {
  const DataGridPager(
      this.dataSource, this.dataCount, this.getPageIndex, this.getPageCount, {super.key});
  final GridDataSource dataSource;
  final int dataCount;
  final Function getPageIndex;
  final Function getPageCount;
  @override
  State<DataGridPager> createState() => _DataGridPagerState();
}

class _DataGridPagerState extends State<DataGridPager> {
  final int _rowsPerPage = 10;
  @override
  void initState() {
    // TODO: implement initState
    super.initState();
    widget.dataSource.updateDataGridSource();
  }

  @override
  Widget build(BuildContext context) {
    return SfDataPagerTheme(
      data: SfDataPagerThemeData(
          //itemBorderWidth: 0.5,
          itemColor:AppColors.black,
          backgroundColor: AppColors.white,
          disabledItemColor:AppColors.black ,
          itemBorderColor: AppColors.black,
          itemTextStyle:TextStyle(color:AppColors.black,fontSize: 14,fontWeight: FontWeight.bold),
          itemBorderRadius: BorderRadius.circular(5),
          selectedItemColor: Colors.blue.shade400),
      child: SfDataPager(
        key: widget.key,
       // itemWidth: Responsive.isMobile(context) ? 40.0 : 50.0,
        firstPageItemVisible: true,
        lastPageItemVisible: true,
        visibleItemsCount: 5,
        initialPageIndex: 0,
        //availableRowsPerPage: const [10, 20, 60, 100, 200],
       // navigationItemWidth: 75,
        delegate: widget.dataSource,
        //itemPadding: const EdgeInsets.all(8.0),
/*        onRowsPerPageChanged: (int? rowsPerPage) {
          widget.getPageCount(rowsPerPage);
          setState(() {
            _rowsPerPage = rowsPerPage!;
            widget.dataSource.updateDataGridSource();
          });
        },*/
        onPageNavigationEnd: (int pageIndex) {
          widget.getPageIndex(pageIndex);
        },
        pageCount: ((widget.dataCount / _rowsPerPage).ceil()).toDouble(),
      ),
    );
  }
}
