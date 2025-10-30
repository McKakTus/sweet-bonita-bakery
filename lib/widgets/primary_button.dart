import 'package:flutter/material.dart';

import '../helpers/image_paths.dart';

class PrimaryButton extends StatelessWidget {
  const PrimaryButton({
    super.key,
    this.label,
    this.child,
    this.onPressed,
    this.busy = false,
    this.enabled = true,
    this.padding = const EdgeInsets.symmetric(vertical: 22),
    this.textStyle,
    this.fontSize,
    this.strokeColor = const Color(0xFF04909E),
    this.borderRadius = 34,
    this.uppercase = true,
    this.boxFit,
    this.backgroundAsset = Images.button,
  }) : assert(
          label != null || child != null,
          'Either label or child must be provided.',
        );

  final Object? label;
  final Widget? child;
  final VoidCallback? onPressed;
  final bool busy;
  final bool enabled;
  final EdgeInsets padding;
  final TextStyle? textStyle;
  final Color strokeColor;
  final double? fontSize;
  final double borderRadius;
  final bool uppercase;
  final BoxFit? boxFit;
  final String backgroundAsset;

  @override
  Widget build(BuildContext context) {
    final bool canTap = enabled && !busy && onPressed != null;
    final String? displayLabel = label is String
        ? (uppercase ? (label as String).toUpperCase() : label as String)
        : null;
    final Widget? effectiveChild = child ??
        (label is Widget ? label as Widget : null);

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: canTap ? 1 : 0.6,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: canTap ? onPressed : null,
            customBorder: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(borderRadius),
            ),
            child: Ink(
              width: double.infinity,
              padding: padding,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(borderRadius),
                image: DecorationImage(
                  image: AssetImage(backgroundAsset),
                  fit: boxFit ?? BoxFit.fill,
                ),
              ),
              child: Center(
                child: busy
                    ? const SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Color(0xFF46557B)),
                        ),
                      )
                    : effectiveChild ??
                        Transform.translate(
                          offset: const Offset(0, -2),
                          child: effectiveChild ?? 
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Text(
                                displayLabel ?? '',
                                textAlign: TextAlign.center,
                                style: textStyle ?? TextStyle(
                                  fontSize: fontSize ?? 28,
                                  foreground: Paint()
                                    ..style = PaintingStyle.stroke
                                    ..strokeWidth = 3
                                    ..color = strokeColor,
                                ),
                              ),
                              Text(
                                displayLabel ?? '',
                                textAlign: TextAlign.center,
                                style: textStyle ??
                                    TextStyle(
                                      color: Colors.white,
                                      fontSize: fontSize ?? 28,
                                    ),
                              ),
                            ],
                          ),
                        ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
