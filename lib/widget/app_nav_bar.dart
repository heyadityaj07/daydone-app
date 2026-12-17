import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';

/// The floating bottom bar used by the owner and employee shells.
class AppNavBar extends StatefulWidget {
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
  State<AppNavBar> createState() => _AppNavBarState();
}

class _AppNavBarState extends State<AppNavBar>
    with SingleTickerProviderStateMixin {
  /// Where the pill is, in tabs: 1.5 is halfway between the second and third.
  late final AnimationController _position = AnimationController.unbounded(
    vsync: this,
    value: widget.currentIndex.toDouble(),
  );

  @override
  void didUpdateWidget(AppNavBar old) {
    super.didUpdateWidget(old);
    if (old.currentIndex == widget.currentIndex) return;
    // The new page is built in this frame. Starting after it keeps a slow
    // build from eating the first part of the slide.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _position.animateTo(
        widget.currentIndex.toDouble(),
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final count = widget.items.length;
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
            // Only this layer repaints while the pill moves.
            child: RepaintBoundary(
              child: Stack(
                children: [
                  Positioned.fill(child: _pill(theme, count)),
                  Row(
                    children: [
                      for (var i = 0; i < count; i++)
                        Expanded(child: _item(theme, i)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _pill(ThemeConfig theme, int count) => AnimatedBuilder(
    animation: _position,
    child: FractionallySizedBox(
      widthFactor: 1 / count,
      heightFactor: 1,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(theme.activeColor, Colors.white, 0.18)!,
              theme.activeColor,
            ],
          ),
        ),
      ),
    ),
    builder: (context, pill) => Align(
      alignment: Alignment(
        count < 2 ? 0 : _position.value / (count - 1) * 2 - 1,
        0,
      ),
      child: pill,
    ),
  );

  Widget _item(ThemeConfig theme, int index) {
    final item = widget.items[index];
    return Semantics(
      button: true,
      selected: index == widget.currentIndex,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => widget.onTap(index),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: AnimatedBuilder(
            animation: _position,
            builder: (context, _) {
              // Colour follows how much of the pill is behind this tab.
              final covered = (1 - (_position.value - index).abs()).clamp(
                0.0,
                1.0,
              );
              final color = Color.lerp(
                theme.unselectedColor,
                Colors.white,
                covered,
              )!;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconTheme(
                    data: IconThemeData(color: color, size: 24),
                    child: covered > 0.5 ? item.activeIcon : item.icon,
                  ),
                  const SizedBox(height: 3),
                  // One weight throughout, so the label never changes width.
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      item.label ?? '',
                      maxLines: 1,
                      style: outfitMedium(fontSize: 12, color: color),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
