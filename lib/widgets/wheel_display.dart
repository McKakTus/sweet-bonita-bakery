import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../helpers/image_paths.dart';

import 'wheel_painter.dart';

class WheelDisplay extends StatelessWidget {
  const WheelDisplay({
    super.key,
    required this.controller,
    required this.rotationAnimation,
    required this.currentRotation,
    required this.segmentAssets,
    this.onSpinPressed,
    this.enabled = true,
  });

  final AnimationController controller;
  final Animation<double>? rotationAnimation;
  final double currentRotation;
  final List<String> segmentAssets;
  final VoidCallback? onSpinPressed;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    if (segmentAssets.isEmpty) {
      return const SizedBox.shrink();
    }

    final double size = MediaQuery.of(context).size.width + 80;
    final segmentCount = segmentAssets.length;
    final double segmentAngle = (2 * math.pi) / segmentCount;
    final double baseStart = -math.pi / 2 - segmentAngle / 2;
    final double radius = size / 2;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Main wheel
          AnimatedBuilder(
            animation: controller,
            builder: (context, _) {
              final angle = rotationAnimation?.value ?? currentRotation;
              return Transform.rotate(
                angle: angle,
                child: SizedBox(
                  width: size,
                  height: size,
                  child: Stack(
                    children: [
                      CustomPaint(
                        painter: WheelPainter(segmentCount: segmentCount),
                        child: SizedBox(width: size, height: size),
                      ),
                      for (var i = 0; i < segmentCount; i++)
                        _WheelSegmentImage(
                          assetPath: segmentAssets[i],
                          angle: baseStart + i * segmentAngle + segmentAngle / 2,
                          radius: radius,
                          wheelRotation: angle,
                        ),
                    ],
                  ),
                ),
              );
            },
          ),

          // Outer ring
          Positioned.fill(
            child: Transform.scale(
              scale: 1.35,
              child: Image.asset(
                Images.wheelOuterRing,
                fit: BoxFit.fill,
              ),
            ),
          ),

          // Center hub
          GestureDetector(
            onTap: enabled ? onSpinPressed : null,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 150),
              opacity: enabled ? 1 : 0.55,
              child: Container(
                width: size * 0.24,
                height: size * 0.24,
                alignment: Alignment.center,
                color: Colors.transparent, 
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WheelSegmentImage extends StatelessWidget {
  const _WheelSegmentImage({
    required this.assetPath,
    required this.angle,
    required this.radius,
    required this.wheelRotation,
  });

  final String assetPath;
  final double angle;
  final double radius;
  final double wheelRotation;

  @override
  Widget build(BuildContext context) {
    final double imageSize = radius * 0.35;
    final double distance = radius * 0.62;
    final double centerX = radius + distance * math.cos(angle);
    final double centerY = radius + distance * math.sin(angle);

    return Positioned(
      left: centerX - imageSize / 2,
      top: centerY - imageSize / 2,
      child: Transform.rotate(
        angle: -wheelRotation,
        child: SizedBox(
          width: imageSize,
          height: imageSize,
          child: DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: const [
                BoxShadow(
                  color: Color(0x88E59A21),
                  blurRadius: 12,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: ClipOval(
              child: Image.asset(
                assetPath,
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
