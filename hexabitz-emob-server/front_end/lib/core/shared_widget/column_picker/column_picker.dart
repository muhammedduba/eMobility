
import 'package:flutter/material.dart';

import '../../services/storage_service.dart';
import '../../theme/app_colors.dart';
import '../loading_screen.dart';
import '../search_bar.dart';



class ColumnPicker extends StatefulWidget {
  const ColumnPicker({super.key,
    required this.visibilitykey,
    required this.columns,
    required this.refresh,
    required this.closeOverlay,
  });
  final String visibilitykey;
  final List<String> columns;
  final Function refresh;
  final Function closeOverlay;
  @override
  State<ColumnPicker> createState() => _ColumnPickerState();
}

class _ColumnPickerState extends State<ColumnPicker> {
  final ScrollController _scrollController = ScrollController();
  List<bool> areEnabled = [];
  List<bool> tempVisibilty = [];
  List<String> searchResult = [];
  List<String> activeColumnList = [];
  void refresh(newActiveList) {
    setState(() {
      activeColumnList = newActiveList;
    });
  }

  void saveVisibilityList(List<bool> visibility) {
    List<String> stringVisibility =
        visibility.map((e) => e.toString()).toList();
    StorageService().writeList(widget.visibilitykey, stringVisibility);
  }

  List<Widget> columnsCheckBoxGenerator() {
    List<Widget> checkBoxes = [];
    checkBoxes = activeColumnList
        .map(
          (e) => Column(
            children: [
              ListTile(
                textColor: AppColors.whiteRalColor,
                tileColor:AppColors.blackRalColor ,
                leading: Checkbox(
                  activeColor: AppColors.accentColor,
                  value: areEnabled[widget.columns.indexOf(e)],
                  side:  BorderSide(color:AppColors.whiteRalColor),
                  onChanged: (value) {
                    setState(() {
                      areEnabled[widget.columns.indexOf(e)] = value!;
                    });
                  },
                ),
                title: Text(
                  e,
                  style:  TextStyle(
                    fontSize: 16.0,
                    color: AppColors.whiteRalColor
                  ),
                ),
              ),
               Divider(
                color: AppColors.whiteRalColor,
              )
            ],
          ),
        )
        .toList();
    return checkBoxes;
  }

  Future<void> getVisibilityData() async {
    await StorageService().read(widget.visibilitykey).then((value) {
      if (value == null) {
        tempVisibilty.clear();
        for (var i = 0; i < widget.columns.length; i++) {
          tempVisibilty.add(true);
        }
        areEnabled = tempVisibilty;
      } else {
        List<String> temp = [];
        for (var i = 0; i < value.length; i++) {
          temp.add(value[i].toString());
        }
        areEnabled = temp.map((e) {
          if (e == 'true') {
            return true;
          } else {
            return false;
          }
        }).toList();

      }
    });
  }

  @override
  void initState() {

    super.initState();
    activeColumnList = widget.columns;
    getVisibilityData();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Card(
            child: Container(
                height: 40,
                width: double.infinity,
                color: AppColors.blackRalColor,
                child: Padding(
                  padding: const EdgeInsets.all(4.0),
                  child: CustomSearchBar(
                      searchResult: searchResult,
                      searchData: widget.columns,
                      refresh: refresh,
                      fromGrid: false),
                ))),
        Card(
          color: AppColors.blackRalColor,
          child: Padding(
            padding: const EdgeInsets.all(8.0),
            child: SizedBox(
              child: DecoratedBox(
                decoration: const BoxDecoration(),
                child: Scrollbar(
                    thumbVisibility: true,
                    controller: _scrollController,
                    child: SingleChildScrollView(
                      controller: _scrollController,
                      child: areEnabled.isEmpty
                          ? FutureBuilder(
                              future: getVisibilityData(),
                              builder: (ctx, snapshot) {
                                if (snapshot.connectionState ==
                                    ConnectionState.done) {
                                  return Column(
                                    children: columnsCheckBoxGenerator(),
                                  );
                                } else {
                                  return const SizedBox(
                                    height: 280,
                                    width: 150,
                                    child: Center(
                                      child: LoadingScreen(),
                                    ),
                                  );
                                }
                              },
                            )
                          : Column(
                              children: columnsCheckBoxGenerator(),
                            ),
                    )),
              ),
            ),
          ),
        ),
        Card(
          color: AppColors.blackRalColor,
          child: Padding(
            padding: const EdgeInsets.all(4.0),
            child: SizedBox(
              height: 40,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  ElevatedButton(
                    style: ButtonStyle(backgroundColor: MaterialStateProperty.all<Color>(AppColors.accentColor)),
                    child: const Text('Restore Defaults',
                        style: TextStyle(color: Colors.white, fontSize: 16)),
                    onPressed: () {},
                  ),
                  ElevatedButton(
                    style: ButtonStyle(backgroundColor: MaterialStateProperty.all<Color>(AppColors.accentColor)),
                    child: const Text('OK',
                        style: TextStyle(color: Colors.white, fontSize: 16)),
                    onPressed: () {
                      saveVisibilityList(areEnabled);
                      widget.refresh(areEnabled);
                      widget.closeOverlay();
                    },
                  ),
                ],
              ),
            ),
          ),
        )
      ],
    );
  }
}
