import 'package:material_ui/material_ui.dart';

import 'springs.dart';

/// Shows [text]; every digit that changes rolls like an odometer wheel.
class RollingText extends StatelessWidget {
  const RollingText(this.text, {super.key, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final chars = text.characters.toList();
    return Row(
      mainAxisSize: MainAxisSize.min,
      textDirection: TextDirection.ltr,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < chars.length; i++)
          _isDigit(chars[i])
              ? _Digit(
                  key: ValueKey('d${chars.length - i}'),
                  digit: int.parse(chars[i]),
                  style: style)
              : Text(chars[i], style: style),
      ],
    );
  }

  static bool _isDigit(String c) => c.codeUnitAt(0) >= 48 && c.codeUnitAt(0) <= 57;
}

class _Digit extends StatelessWidget {
  const _Digit({super.key, required this.digit, required this.style});
  final int digit;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final tp = TextPainter(
        text: TextSpan(text: '0', style: style), textDirection: TextDirection.ltr)
      ..layout();
    final h = tp.height;
    final w = tp.width;
    return SpringValue(
      value: digit.toDouble(),
      spring: EmoSprings.gentle,
      builder: (context, v, _) {
        return SizedBox(
          width: w,
          height: h,
          child: ClipRect(
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (var n = -1; n <= 10; n++)
                  if ((n - v).abs() < 1.2)
                    Positioned(
                      left: 0,
                      right: 0,
                      top: (n - v) * h,
                      child: Opacity(
                        opacity: (1 - (n - v).abs()).clamp(0, 1),
                        child: Text('${(n % 10 + 10) % 10}',
                            style: style, textAlign: TextAlign.center),
                      ),
                    ),
              ],
            ),
          ),
        );
      },
    );
  }
}
