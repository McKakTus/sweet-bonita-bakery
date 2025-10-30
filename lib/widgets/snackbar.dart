import 'package:flutter/material.dart';
import 'package:sweetbonitabakery/widgets/outlined_text.dart';

import '../helpers/image_paths.dart';

SnackBar buildAppSnackBar(
  String message, {
  IconData? icon,
  Color accentColor = const Color(0xFFFF8EBB),
  Duration duration = const Duration(milliseconds: 3200),
}) {
  final bool isError = accentColor.computeLuminance() < 0.35;
  final String badgeAsset = isError ? Images.btnActionPink : Images.btnAction;

  return SnackBar(
    behavior: SnackBarBehavior.floating,
    backgroundColor: Colors.transparent,
    elevation: 0,
    padding: EdgeInsets.zero,
    margin: const EdgeInsets.fromLTRB(20, 0, 20, 28),
    duration: duration,
    content: Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: accentColor.withValues(alpha: 0.35), width: 1.4),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage(badgeAsset),
                fit: BoxFit.fill,
              ),
            ),
            child: Center(
              child: Icon(
                icon ?? Icons.local_cafe,
                size: 24,
                color: Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: OutlinedText(
              text: message,
              fillColor: isError ? const Color(0xFFFF699E) : const Color(0xFF00B8D3),
            ),
          ),
        ],
      ),
    ),
  );
}
