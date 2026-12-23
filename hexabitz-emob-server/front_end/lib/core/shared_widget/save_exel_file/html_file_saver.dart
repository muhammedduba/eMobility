import 'dart:convert';
import 'dart:html';

import 'adstract_save.dart';


class SaveImpl extends BaseSave {
  @override
  void save(content) {
    AnchorElement(
        href: "data:application/octet-stream;charset=utf-16le;base64,${base64Encode(content)}")
      ..setAttribute("download", "file.xlsx")
      ..click();
  }
}
