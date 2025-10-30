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

    Offset polarPoint(double angle, double radiusScale) {
      final double r = radius * radiusScale;
      return Offset(
        center.dx + r * math.cos(angle),
        center.dy + r * math.sin(angle),
      );
    }

    const double dividerOuterWidth = 9;
    const double dividerInnerWidth = 2;
    const double innerRadiusFactor = 0.25;

    final Rect segmentRect = Rect.fromCircle(center: center, radius: radius);
    final dividerPaint = Paint()
      ..style = PaintingStyle.fill
      ..color = const Color(0xFFE59A21);

    for (var i = 0; i < segmentCount; i++) {
      final startAngle = baseStart + i * segmentAngle;

      final segmentPaint = Paint()
        ..style = PaintingStyle.fill
        ..color = const Color(0xFFF7F840);

      // Draw the segment
      canvas.drawArc(segmentRect, startAngle, segmentAngle, true, segmentPaint);

      // Draw beveled divider
      final double dividerAngle = startAngle;
      final double outerHalfAngle =
          (dividerOuterWidth / radius) / 2.2; // adjust spread near edge
      final double innerHalfAngle = (dividerInnerWidth / (radius * innerRadiusFactor)) / 2.4;

      final Offset innerStart =
          polarPoint(dividerAngle - innerHalfAngle, innerRadiusFactor);
      final Offset innerEnd =
          polarPoint(dividerAngle + innerHalfAngle, innerRadiusFactor);
      final Offset outerEnd = polarPoint(dividerAngle + outerHalfAngle, 1.0);
      final Offset outerStart = polarPoint(dividerAngle - outerHalfAngle, 1.0);

      final Path dividerPath = Path()
        ..moveTo(
          innerStart.dx,
          innerStart.dy,
        )
        ..lineTo(innerEnd.dx, innerEnd.dy)
        ..lineTo(outerEnd.dx, outerEnd.dy)
        ..lineTo(outerStart.dx, outerStart.dy)
        ..close();

      canvas.drawPath(dividerPath, dividerPaint);
    }
  }

  @override
  bool shouldRepaint(covariant WheelPainter oldDelegate) {
    return oldDelegate.segmentCount != segmentCount;
  }
}
