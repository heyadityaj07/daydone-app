import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';

/// The floating bottom bar used by the owner and employee shells.
class AppNavBar extends StatelessWidget {
  const AppNavBar({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
  });

  final List<BottomNavigationBarItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return ColoredBox(
      color: theme.currentBgColor,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 10),
        // Labels stay readable without pushing each other out of the bar.
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.2,
          child: Container(
            margin: const EdgeInsets.fromLTRB(12, 6, 12, 0),
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: theme.navBgColor,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: theme.dividerColor, width: 0.8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.12),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                for (var i = 0; i < items.length; i++)
                  Expanded(child: _item(theme, i)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _item(ThemeConfig theme, int index) {
    final item = items[index];
    final selected = index == currentIndex;
    final color = selected ? Colors.white : theme.unselectedColor;
    const radius = BorderRadius.all(Radius.circular(22));

    return Semantics(
      button: true,
      selected: selected,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: selected
                ? [
                    Color.lerp(theme.activeColor, Colors.white, 0.18)!,
                    theme.activeColor,
                  ]
                : [
                    theme.activeColor.withValues(alpha: 0),
                    theme.activeColor.withValues(alpha: 0),
                  ],
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: () => onTap(index),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconTheme(
                    data: IconThemeData(color: color, size: 24),
                    child: selected ? item.activeIcon : item.icon,
                  ),
                  const SizedBox(height: 3),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      item.label ?? '',
                      maxLines: 1,
                      style: selected
                          ? outfitMedium(fontSize: 12, color: color)
                          : outfitRegular(fontSize: 12, color: color),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
