import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import 'package:scooter_app/features/resources/color_manager.dart';

import '../animator.dart';

class LoaderWidget extends StatelessWidget {
  final Color? color;
  final bool isProgress;

  const LoaderWidget({Key? key, this.color, this.isProgress = true})
      : super(key: key);
  Widget _getAnimatedImage(String animationName) {
    return SizedBox(
        height: 100,
        width:100,
        child: Lottie.asset(animationName));
  }

  @override
  Widget build(BuildContext context) {
    if (!isProgress) {
      return Center(
        child: Container(
          constraints:
              BoxConstraints(maxHeight: MediaQuery.of(context).size.width + 56),
          child: Flex(
            direction: Axis.vertical,
            children: [
              Flexible(
                  fit: FlexFit.tight,
                  flex: 3,
                  child: _getAnimatedImage('assets/json/loading.json')),
              Flexible(
                  fit: FlexFit.tight,
                  flex: 1,
                  child: WidgetAnimator(
                      fromTop: true,
                      fromLeft: false,
                      delay: 100,
                      child: Text(
                        'Loading, Please Wait',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall!
                            .apply(color: color ?? ColorManager.primary),
                      ))),
            ],
          ),
        ),
      );
    } else {
      return Center(
          child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor:
                AlwaysStoppedAnimation<Color>(color ?? ColorManager.primary),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              'Loading, Please Wait',
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall!
                  .apply(color: color ?? ColorManager.primary),
            ),
          )
        ],
      ));
    }
  }
}
