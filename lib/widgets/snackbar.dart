import 'package:flutter/material.dart';

SnackBar buildAppSnackBar(
  String message, {
  IconData? icon,
  Color accentColor = const Color(0xFFFFAF28),
  Duration duration = const Duration(milliseconds: 3200),
}) {
  final Color baseColor = const Color(0xFF1B1026);
  final Color blendedAccent = Color.alphaBlend(
    accentColor.withOpacity(0.28),
    baseColor,
  );

  return SnackBar(
    behavior: SnackBarBehavior.floating,
    backgroundColor: Colors.transparent,
    elevation: 0,
    padding: EdgeInsets.zero,
    margin: const EdgeInsets.fromLTRB(18, 0, 18, 26),
    duration: duration,
    content: Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            baseColor,
            blendedAccent,
          ],
        ),
        border: Border.all(
          color: accentColor.withOpacity(0.55),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: accentColor.withOpacity(0.22),
            ),
            child: Icon(
              icon ?? Icons.local_cafe,
              size: 20,
              color: accentColor,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
