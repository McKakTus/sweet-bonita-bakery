import 'package:flutter/material.dart';

class StrokeText extends StatelessWidget {
  const StrokeText({
    super.key,
    required this.text,
    this.fontSize = 32,
    this.strokeColor = const Color(0xFFFF699E),
    this.fillColor = Colors.white,
    this.strokeWidth = 4,
    this.shadowColor = const Color(0xFFFF699E),
    this.shadowOffset = const Offset(0, 4),
    this.textAlign,
    this.overflow,
    this.height,
    this.maxLines,
  });

  final String text;
  final double fontSize;
  final Color strokeColor;
  final Color fillColor;
  final double strokeWidth;
  final Color shadowColor;
  final Offset shadowOffset;
  final TextAlign? textAlign;
  final TextOverflow? overflow;
  final double? height;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final TextStyle baseStyle = TextStyle(
      inherit: false,
      fontSize: fontSize,
      fontFamily: 'LilitaOne',
      height: height,
      decoration: TextDecoration.none,
    );

    return Stack(
      children: [
        Text(
          text,
          overflow: overflow,
          textAlign: textAlign,
          maxLines: maxLines,
          style: baseStyle.copyWith(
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
          maxLines: maxLines,
          style: baseStyle.copyWith(
            color: fillColor,
            shadows: [
              Shadow(
                color: shadowColor,
                offset: shadowOffset,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
