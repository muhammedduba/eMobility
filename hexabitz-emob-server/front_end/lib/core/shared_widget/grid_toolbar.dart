
import 'package:emob_front/core/shared_widget/save_exel_file/save_file.dart';
import 'package:emob_front/core/shared_widget/search_bar.dart';
import 'package:emob_front/core/shared_widget/table_button.dart';
import 'package:emob_front/core/theme/app_colors.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

import '../ui_helpers/responsive.dart';
import 'column_picker/column_picker_overlay.dart';

class GridToolbar extends StatefulWidget {
  const GridToolbar({super.key,
    required this.searchData,
    required this.searchResult,
    required this.columnPickerColumns,
    required this.newRowFunction,
    // required this.newRowColumns,
    // required this.isLabeled,
    // required this.addToDatabase,
    // this.labels = const [],
    required this.pageName,
    required this.getEXL,
    required this.refreshGrid,
    required this.refreshGridColumns,
    required this.refreshPageFunction,
    required this.fromGrid,
  });
  final List<dynamic> searchData;
  final List<dynamic> searchResult;
  final List<String> columnPickerColumns;
  //final List<RowEntry> newRowColumns;
  //final List<String> labels;
  final String pageName;
  final Function getEXL;
  final Function refreshGrid;
  final Function refreshGridColumns;
  final Function newRowFunction;
  final Function refreshPageFunction;
  final bool fromGrid;
  //final bool isLabeled;
  @override
  State<GridToolbar> createState() => _GridToolbarState();
}

class _GridToolbarState extends State<GridToolbar> {
  bool isLoading = false;
  final save = Save();

  @override
  void initState() {

    super.initState();
  }

  Future<String?> getPath() async {
    String? selectedDirectory = await FilePicker.platform.saveFile(
        fileName: 'new file',
        allowedExtensions: ['.xlsx'],
        type: FileType.custom);

    if (selectedDirectory == null) {
      // User canceled the picker
    }
    return selectedDirectory;
  }

  // downloadFile(String url) {
  //   dhtml.AnchorElement anchorElement = dhtml.AnchorElement(href: url);
  //   anchorElement.download =
  //       widget.pageName + 'exel' + DateTime.now().toString();
  //   anchorElement.click();
  // }


  Widget _getControlButton() {
    return Row(
      children: [
          Padding(
            padding: const EdgeInsets.only(right: 7),
            child: TableButton(
              label:
                  Responsive.isMobile(context) ? "" : 'New ${widget.pageName}',
              onPressedFunction: () {
                widget.newRowFunction();
              },
              child: const Icon(Icons.add_outlined, color: Colors.green),
            ),
          ),
        Padding(
          padding: const EdgeInsets.only(right: 7),
          child: TableButton(
            onPressedFunction: widget.refreshPageFunction,
            child: const Icon(
              Icons.refresh_rounded,
              color: Colors.blue,
            ),
          ),
        ),
        TableButton(
          onPressedFunction: () {
            showColumnPickerOverlay(
                context,
                widget.columnPickerColumns,
                widget.refreshGridColumns,
                '${widget.pageName}_visibility_List');
          },
          child:  Icon(
            FontAwesomeIcons.list,
            color: AppColors.black,
          ),
        ),
        const SizedBox(
          height: 30,
          child: VerticalDivider(
            color: Colors.black26,
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(right: 7),
          child: TableButton(
            onPressedFunction: () async {
              late List<int> xlsxBytes;
              setState(() {
                isLoading = true;
              });
              await widget.getEXL().then((List<int> value) {
                setState(() {
                  isLoading = false;
                });
                xlsxBytes = value;
              });
              save.save(xlsxBytes);
              // if (kIsWeb) {
              //   //running on the web!
              //   print('on web');
              //   //path = await _localPath;
              //   //await File(path + '.xlsx').writeAsBytes(xlsxBytes);
              //   final content = base64Encode(xlsxBytes);
              //   final anchor = dhtml.AnchorElement(
              //       href:
              //           "data:application/octet-stream;charset=utf-16le;base64,$content")
              //     ..setAttribute("download", "file.xlsx")
              //     ..click();
              //   //downloadFile(path);
              // } else if (Platform.isIOS || Platform.isAndroid) {
              //   Directory tempDir = await getTemporaryDirectory();
              //   String tempPath = tempDir.path;
              //   path = '$tempPath/file.xlsx';
              //   final file = await File(path).create();
              //   await file.writeAsBytes(xlsxBytes);
              //   await Share.shareFiles(
              //     [path],
              //     //  mimeTypes: ["image/png"],
              //   );
              // } else {
              //   //NOT running on the web! You can check for additional platforms here.
              //   print('not web');
              //   path = await getPath();
              //   await File(path! + '.xlsx').writeAsBytes(xlsxBytes);
              // }
            },
            child: const Icon(
              FontAwesomeIcons.solidFileExcel,
              color: Colors.green,
              size: 25,
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5.0, vertical: 5.0),
      child: Responsive.isMobile(context)
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: CustomSearchBar(
                    searchData: widget.searchData,
                    searchResult: widget.searchResult,
                    refresh: widget.refreshGrid,
                    fromGrid: widget.fromGrid,
                  ),
                ),
                _getControlButton()
              ],
            )
          : Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 7),
                  child: CustomSearchBar(
                    searchData: widget.searchData,
                    searchResult: widget.searchResult,
                    refresh: widget.refreshGrid,
                    fromGrid: widget.fromGrid,
                  ),
                ),
                _getControlButton()
              ],
            ),
    );
  }
}
