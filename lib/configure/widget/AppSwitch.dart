import 'package:flutter/material.dart';
import '../theme_helper.dart';
import '../color.dart';

class AppSwitch extends StatelessWidget {
  final bool value;
  final Function(bool) onChanged;

  final Color? activeColor;
  final Color? inactiveThumbColor;
  final Color? activeTrackColor;
  final Color? inactiveTrackColor;

  const AppSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    this.activeColor,
    this.inactiveThumbColor,
    this.activeTrackColor,
    this.inactiveTrackColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final isDark = theme.isDarkMode;

    final Color resolvedActiveTrack = activeTrackColor ?? primary;
    final Color resolvedInactiveTrack = inactiveTrackColor ??
        (isDark ? const Color(0xFF374151) : const Color(0xFFE2E8F0));

    final Color resolvedActiveThumb = activeColor ?? Colors.white;
    final Color resolvedInactiveThumb = inactiveThumbColor ?? Colors.white;

    return GestureDetector(
      onTap: () => onChanged(!value),
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        width: 48,
        height: 26,
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(13),
          color: value ? resolvedActiveTrack : resolvedInactiveTrack,
          border: Border.all(
            color: value
                ? Colors.transparent
                : (isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1)),
            width: 1,
          ),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 21,
            height: 21,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: value ? resolvedActiveThumb : resolvedInactiveThumb,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
