
import 'package:emob_front/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

import '../ui_helpers/responsive.dart';

class CustomSearchBar extends StatefulWidget {
  const CustomSearchBar({super.key,
    required this.searchData,
    required this.searchResult,
    required this.refresh,
    required this.fromGrid,
  });
  final List<dynamic> searchData;
  final List<dynamic> searchResult;
  final Function refresh;
  final bool fromGrid;

  @override
  State<CustomSearchBar> createState() => _CustomSearchBarState();
}

class _CustomSearchBarState extends State<CustomSearchBar> {
  TextEditingController _searchController = TextEditingController();
  String _searchText = "";
  void gridSearch() {
    widget.searchResult.clear();
    for (var i = 0; i < widget.searchData.length; i++) {
      if (widget.searchData[i].checkObjectMatch(_searchText)) {
        widget.searchResult.add(widget.searchData[i]);
      }
    }
    widget.refresh(widget.searchResult);
  }

  void normalSearch() {
    widget.searchResult.clear();
    for (var i = 0; i < widget.searchData.length; i++) {
      if (widget.searchData[i].toString().toLowerCase().contains(_searchText.toLowerCase())) {
        widget.searchResult.add(widget.searchData[i]);
      }
    }
    widget.refresh(widget.searchResult);
  }

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _searchController.addListener(() {
      setState(() {
        _searchText = _searchController.text;
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 40,
      width: Responsive.isMobile(context) ? 192 : 200,
      child: TextField(
        style:  TextStyle(height: 1.7,color: AppColors.whiteRalColor),
        textAlignVertical: TextAlignVertical.center,
        maxLines: 1,
        controller: _searchController,
        onSubmitted: (string){
          if (widget.fromGrid) {
            gridSearch();
          } else {
            normalSearch();
          }
        },
        decoration: InputDecoration(
          contentPadding: const EdgeInsets.fromLTRB(5.0, 1.0, 5.0, 1.0),
          isDense: true,
          labelText: "Search",
          labelStyle:TextStyle(color:  AppColors.whiteRalColor),
          hintText: "Search",
          hintStyle: TextStyle(color: AppColors.accentColor),
          prefixIcon: IconButton(
            icon:  Icon(Icons.search,color: AppColors.whiteRalColor,),
            onPressed: () {
              if (widget.fromGrid) {
                gridSearch();
              } else {
                normalSearch();
              }
            },
          ),

          suffixIcon: _searchText.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    setState(() {
                      _searchController.clear();
                      widget.refresh(widget.searchData.reversed.toList());
                    });
                  },
                )
              : null,

          enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: AppColors.whiteRalColor)),
          border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(
              Radius.circular(5.0),
            ),
          ),
        ),
      ),
    );
  }
}
