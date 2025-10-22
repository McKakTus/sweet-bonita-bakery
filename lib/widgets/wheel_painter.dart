import 'dart:math' as math;
import 'package:flutter/material.dart';

class WheelPainter extends CustomPainter {
  WheelPainter({required this.segmentCount});

  final int segmentCount;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    final segmentAngle = (2 * math.pi) / segmentCount;
    final baseStart = -math.pi / 2 - segmentAngle / 2;

    // Draw segments
    const purpleSectionGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color(0xFF7c158c),
        Color(0xFFa52ebd),
        Color(0xFF9337b6),
      ],
      stops: [0.0, 0.5, 1.0],
    );

    const orangeSectionGradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color(0xFFe74d04),
        Color(0xFFf99c04),
        Color(0xFFf67a01),
      ],
      stops: [0.0, 0.5, 1.0],
    );

    for (var i = 0; i < segmentCount; i++) {
      final startAngle = baseStart + i * segmentAngle;
      
      // Alternate gradients for segments
      final gradient = (i % 2 == 0) ? purpleSectionGradient : orangeSectionGradient;

      final segmentRect = Rect.fromCircle(center: center, radius: radius);
      final gradientPaint = Paint()
        ..style = PaintingStyle.fill
        ..shader = gradient.createShader(segmentRect);

      // Draw the segment
      canvas.drawArc(segmentRect, startAngle, segmentAngle, true, gradientPaint);

      // Draw thick black dividers
      final borderPaint = Paint()
        ..style = PaintingStyle.stroke
        ..color = Color(0xFF9ab1da)
        ..strokeWidth = 14.0;
      
      canvas.drawArc(segmentRect, startAngle, segmentAngle, true, borderPaint);

    }

    // Draw outer black border
    final outerBorderPaint = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.black
      ..strokeWidth = 8.0;
    
    canvas.drawCircle(center, radius - 4, outerBorderPaint);
  }

  @override
  bool shouldRepaint(covariant WheelPainter oldDelegate) {
    return oldDelegate.segmentCount != segmentCount;
  }
}
