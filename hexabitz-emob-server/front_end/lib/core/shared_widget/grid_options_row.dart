import 'package:flutter/material.dart';


class GridOptionsRow extends StatefulWidget {
  GridOptionsRow(
      {super.key, required this.pageName,
      required this.rowIndex,
      required this.deleteRow,
      required this.editRow,
      required this.resetRow,});
  String pageName;
  int rowIndex;
  Function editRow;
  Function resetRow;
  Function deleteRow;
  @override
  State<GridOptionsRow> createState() => _GridOptionsRowState();
}

class _GridOptionsRowState extends State<GridOptionsRow> {
  final GlobalKey<TooltipState> editTooltipKey =  GlobalKey<TooltipState>();
  final GlobalKey<TooltipState> deleteTooltipKey =
       GlobalKey<TooltipState>();
  final GlobalKey<TooltipState> resetTooltipKey =  GlobalKey<TooltipState>();
  @override
  Widget build(BuildContext context) {
    return SizedBox(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Tooltip(
            key: editTooltipKey,
            message: 'Edit ${widget.pageName}',
            triggerMode: TooltipTriggerMode.manual,
            child: IconButton(
                color: Colors.green.shade600,
                visualDensity: VisualDensity.compact,
                onPressed:  () {
                        widget.editRow(widget.rowIndex);
                      },
                icon:const Icon(
                  Icons.edit,
                )),
          ),

          Tooltip(
            key: resetTooltipKey,
            message: 'Delete ${widget.pageName}',
            triggerMode: TooltipTriggerMode.manual,
            child: IconButton(
                visualDensity: VisualDensity.compact,
                onPressed:  () {
                        widget.deleteRow(widget.rowIndex);
                      }
           ,
                color: Colors.red.shade600,
                icon:const Icon(
                  Icons.delete_forever,
                )),
          ),
        ],
      ),
    );
  }
}
