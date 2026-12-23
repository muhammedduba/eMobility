import 'package:emob_front/core/theme/app_colors.dart';
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import 'jumping_dots.dart';

class LoadingScreen extends StatelessWidget {
  final bool withText;
  final double dotsWidth;
  final double dotsHeigh;
  final double fontSize;
  final String text;

  const LoadingScreen(
      {Key? key,
      this.withText = true,
      this.dotsWidth = 100,
      this.dotsHeigh = 50,
         this.text='loading',  this.fontSize=25})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(child: _getLoadingWidget()),
    );
  }

  Widget _getAnimatedImage(String animationName) {
    return SizedBox(
        height: 100, width: 100, child: Lottie.asset(animationName));
  }

  _getLoadingWidget() {
    if (withText) {
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
/*          RotationTransition(
            turns: Tween(begin: 0.0, end: 1.0).animate(_controller),
            child: const Image(
              image: AssetImage('assets/images/loading.png'),
            ),
          ),*/
          _getAnimatedImage('assets/json/loading.json'),
          const SizedBox(
            height: 20,
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                text,
                style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w600,
                    color: AppColors.whiteRalColor),
              ),
              JumpingDots(
                radius: 5,
                color: AppColors.whiteRalColor,
              ),
            ],
          )
        ],
      );
    } else {
      return SizedBox(
          height: dotsHeigh,
          width: dotsWidth,
          child: Lottie.asset('assets/json/dots_loading.json'));
    }
  }
}
