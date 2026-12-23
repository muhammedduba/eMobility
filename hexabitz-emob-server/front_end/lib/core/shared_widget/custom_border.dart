import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

enum Position {
  topLeft,
  topRight,
  topCenter,
}

enum NodePosition { non, left, top, right, bottom }

class CustomBorder extends StatelessWidget {
  final Position position;
  final Widget child;
  final String title;
  final NodePosition nodePosition;
  const CustomBorder(
      {Key? key,
      this.position = Position.topLeft,
      required this.child,
      this.title = '',
      this.nodePosition = NodePosition.non})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Container(
          width: double.infinity,
          //  height: 200,
          //margin: const EdgeInsets.fromLTRB(0, 20, 0, 0),
          //   padding: EdgeInsets.only(bottom: 10),
          decoration: BoxDecoration(
            border: Border(
              left: nodePosition == NodePosition.left
                  ? BorderSide.none
                  : BorderSide(color: AppColors.whiteRalColor, width: 1),
              top: nodePosition == NodePosition.top
                  ? BorderSide.none
                  : BorderSide(color: AppColors.whiteRalColor, width: 1),
              right: nodePosition == NodePosition.right
                  ? BorderSide.none
                  : BorderSide(color: AppColors.whiteRalColor, width: 1),
              bottom: nodePosition == NodePosition.bottom
                  ? BorderSide.none
                  : BorderSide(color: AppColors.whiteRalColor, width: 1),
            ),
            shape: BoxShape.rectangle,
          ),
        ),
        Align(
          alignment: _getAlignment(),
          child: Container(
            transform: Matrix4.translationValues(_getXTranslation(), -12, 0.0),
            padding: const EdgeInsets.only(bottom: 10, left: 10, right: 10),
            color: AppColors.backgroundColor,
            child: Text(
              title,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  backgroundColor: Colors.transparent),
            ),
          ),
        ),
        child
      ],
    );
  }

  double _getXTranslation() {
    if (position == Position.topLeft) {
      return 30.0;
    } else if (position == Position.topCenter) {
      return 0.0;
    } else {
      return -30.0;
    }
  }

  _getAlignment() {
    if (position == Position.topLeft) {
      return Alignment.topLeft;
    } else if (position == Position.topCenter) {
      return Alignment.topCenter;
    } else {
      return Alignment.topRight;
    }
  }
}
