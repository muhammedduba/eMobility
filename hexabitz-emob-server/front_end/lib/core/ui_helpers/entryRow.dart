import 'package:flutter/cupertino.dart';

class RowEntry {
  RowEntry(
      {required this.columnName,
      required this.isDropdown,
      this.label = '',
      this.isDate = false,
      this.pred,
      this.test});
  final String columnName;
  final bool isDropdown;
  final bool isDate;
  final pred;
  String label;
  TextEditingController? test;
}
