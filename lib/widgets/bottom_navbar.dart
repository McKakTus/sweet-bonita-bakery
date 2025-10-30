import 'package:flutter/material.dart';

import '../helpers/image_paths.dart';

enum NavItem { home, shop, wheel, stats, settings }

class _NavItemVisual {
  const _NavItemVisual.icon(
    this.iconData,
  ) : assetPath = null;

  const _NavItemVisual.asset(
    this.assetPath,
  ) : iconData = null;

  final IconData? iconData;
  final String? assetPath;
}

const Map<NavItem, _NavItemVisual> _navItemVisuals = {
  NavItem.home: _NavItemVisual.icon(Icons.home_rounded),
  NavItem.shop: _NavItemVisual.icon(Icons.storefront_rounded),
  NavItem.wheel: _NavItemVisual.asset(Images.logoIcon),
  NavItem.stats: _NavItemVisual.icon(Icons.bar_chart_rounded),
  NavItem.settings: _NavItemVisual.icon(Icons.settings_rounded),
};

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
    return SizedBox(
      height: 112,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Image.asset(
              Images.footer,
              fit: BoxFit.fill,
              alignment: Alignment.bottomCenter,
            ),
          ),
          Positioned.fill(
            child: SafeArea(
              top: false,
              bottom: false,
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: NavItem.values.map((item) {
                      final bool selected = item == current;
                      final Color iconColor = selected
                          ? const Color(0xFFFA76AE)
                          : Colors.white.withOpacity(0.85);
                      final double paddingValue =
                          item == NavItem.wheel ? 0 : 10;

                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: () => onTap(item),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            curve: Curves.easeOut,
                            height: 68,
                            alignment: Alignment.bottomCenter,
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              curve: Curves.easeOut,
                              padding: EdgeInsets.all(paddingValue),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: selected
                                    ? Colors.white
                                    : Colors.white.withOpacity(0.12),
                              ),
                              child: _iconForItem(
                                item,
                                selected: selected,
                                color: iconColor,
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconForItem(
    NavItem item, {
    required bool selected,
    required Color color,
  }) {
    final _NavItemVisual visual = _navItemVisuals[item]!;
    final double size = item == NavItem.wheel
        ? 60
        : 24;

    if (visual.iconData != null) {
      return Icon(
        visual.iconData,
        color: color,
        size: size,
      );
    }

    final Widget image = Image.asset(
      visual.assetPath!,
      width: size,
      height: size,
      fit: BoxFit.contain,
    );

    return image;
  }
}
