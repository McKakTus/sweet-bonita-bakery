import 'package:flutter/material.dart';

class OutlinedText extends StatelessWidget {
  const OutlinedText({
    super.key,
    required this.text,
    this.fontSize = 16,
    this.strokeColor = const Color(0xFFFFFFFF),
    this.fillColor = const Color(0xFF00B8D3),
    this.strokeWidth = 2,
    this.fontFamily = 'LilitaOne',
    this.height,
    this.textAlign,
    this.overflow,
  });

  final String text;
  final double fontSize;
  final Color strokeColor;
  final Color fillColor;
  final double strokeWidth;
  final String fontFamily;
  final double? height;
  final TextAlign? textAlign;
  final TextOverflow? overflow;

  TextStyle _baseStyle() {
    return TextStyle(
      inherit: false,
      fontSize: fontSize,
      fontFamily: fontFamily,
      height: height,
      decoration: TextDecoration.none,
    );
  }

  @override
  Widget build(BuildContext context) {
    final base = _baseStyle();
    return Stack(
      children: [
        Text(
          text,
          overflow: overflow,
          textAlign: textAlign,
          style: base.copyWith(
            foreground: Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = strokeWidth
              ..strokeJoin = StrokeJoin.round
              ..color = strokeColor,
          ),
        ),
        Text(
          text,
          overflow: overflow,
          textAlign: textAlign,
          style: base.copyWith(color: fillColor),
        ),
      ],
    );
  }
}
