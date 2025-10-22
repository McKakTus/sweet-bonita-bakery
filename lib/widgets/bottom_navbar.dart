import 'package:flutter/material.dart';

enum NavItem { home, shop, stats, settings }

class BottomNavbar extends StatelessWidget {
  const BottomNavbar({
    super.key,
    required this.current,
    required this.onTap,
  });

  final NavItem current;
  final ValueChanged<NavItem> onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      height: 88,
      decoration: const BoxDecoration(color: Colors.transparent),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x33000000),
                    blurRadius: 18,
                    offset: Offset(0, -6),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: NavItem.values.map((item) {
                  final bool selected = item == current;
                  final Color iconColor =
                      selected ? Colors.white : const Color(0xFFBDC4D9);

                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(item),
                      child: SizedBox(
                        height: 88,
                        child: Stack(
                          alignment: Alignment.center,
                          clipBehavior: Clip.none,
                          children: [
                            if (selected)
                              Positioned(
                                bottom: -6,
                                child: _ActiveNavIndicator(
                                  color: colorScheme.primary,
                                ),
                              ),
                            Icon(
                              _iconForItem(item),
                              color: iconColor,
                              size: 28,
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  IconData _iconForItem(NavItem item) {
    switch (item) {
      case NavItem.home:
        return Icons.home_rounded;
      case NavItem.shop:
        return Icons.shopping_cart_rounded;
      case NavItem.stats:
        return Icons.favorite_rounded;
      case NavItem.settings:
        return Icons.settings_rounded;
    }
  }
}

class _ActiveNavIndicator extends StatelessWidget {
  const _ActiveNavIndicator({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 54,
      height: 82,
      child: CustomPaint(painter: _PinPainter(color)),
    );
  }
}

class _PinPainter extends CustomPainter {
  _PinPainter(this.color);

  final Color color;

  static const double _baseWidth = 54;
  static const double _baseHeight = 82;

  @override
  void paint(Canvas canvas, Size size) {
    final double scaleX = size.width / _baseWidth;
    final double scaleY = size.height / _baseHeight;

    final path = Path()
      ..moveTo(11.5326 * scaleX, 58.4356 * scaleY)
      ..cubicTo(
        14.7221 * scaleX,
        63.3169 * scaleY,
        18.3104 * scaleX,
        74.848 * scaleY,
        7.14793 * scaleX,
        81.9224 * scaleY,
      )
      ..lineTo(46.7986 * scaleX, 80.9524 * scaleY)
      ..cubicTo(
        41.5601 * scaleX,
        79.1913 * scaleY,
        34.0841 * scaleX,
        70.9199 * scaleY,
        46.0884 * scaleX,
        51.9226 * scaleY,
      )
      ..cubicTo(
        48.6153 * scaleX,
        49.0269 * scaleY,
        53.572 * scaleX,
        39.2705 * scaleY,
        53.184 * scaleX,
        23.4103 * scaleY,
      )
      ..cubicTo(
        52.5156 * scaleX,
        15.3973 * scaleY,
        45.9394 * scaleX,
        -0.500606 * scaleY,
        24.9813 * scaleX,
        0.0121279 * scaleY,
      )
      ..cubicTo(
        19.6456 * scaleX,
        0.142655 * scaleY,
        5.18838 * scaleX,
        1.82536 * scaleY,
        0.667265 * scaleX,
        19.7356 * scaleY,
      )
      ..cubicTo(
        -0.592433 * scaleX,
        24.7259 * scaleY,
        -1.44172 * scaleX,
        37.7824 * scaleY,
        11.5326 * scaleX,
        58.4356 * scaleY,
      )
      ..close();

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _PinPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
