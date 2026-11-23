import 'package:flutter/material.dart';

import 'color.dart';

class ThemeConfig {
  final BuildContext context;
  late final bool isDarkMode;

  ThemeConfig(this.context) {
    // The active Material theme is the single source of truth. Reading the
    // persisted preference here can race with `Get.changeThemeMode`, leaving
    // a selected Light/Dark option out of sync with the rendered screen.
    isDarkMode = Theme.of(context).brightness == Brightness.dark;
  }

  Color get MprimaryText => isDarkMode ? bgCarddarkPrimaryText : primaryText;
  Color get MsecondaryText => isDarkMode ? darkSecondaryText : secondaryText;
  Color get MdisabledText => isDarkMode ? darkDisabledText : disabledText;
  Color get MprimaryBackground =>
      isDarkMode ? darkPrimaryBackground : primaryBackground;
  Color get MsecondaryBackground =>
      isDarkMode ? darkSecondaryBackground : secondaryBackground;
  Color get MstrokeColor => isDarkMode ? darkStrokeColor : strokeColor;
  Color get McardBackground => isDarkMode ? darkCardBackground : cardBackground;

  // Common background colors
  Color get currentBgColor => isDarkMode ? black : background;
  Color get navBgColor => isDarkMode ? bgbackground : secondaryBackground;
  Color get secondaryButtonBg =>
      isDarkMode ? darkblack : const Color(0xFFF8F8F8);

  // Text colors
  Color get titleColor => isDarkMode ? white : black;
  Color get bodyColor => isDarkMode ? white.withOpacity(0.6) : textGray;
  Color get subtitleColor => isDarkMode ? white.withOpacity(0.5) : textGray;
  Color get labelColor => isDarkMode ? white : black;
  Color get hintColor => isDarkMode ? white.withOpacity(0.4) : textHint;

  // Input field colors
  Color get inputBgColor => isDarkMode ? darkblack : textFieldBackground;
  Color get inputBorderColor => isDarkMode ? darkblackcolor : textFieldBorder;
  Color get eyeIconColor => isDarkMode ? white.withOpacity(0.5) : textGray;

  // Component colors
  Color get unselectedColor =>
      isDarkMode ? white.withOpacity(0.5) : secondaryText;
  Color get indicatorInactiveColor =>
      isDarkMode ? white.withOpacity(0.2) : const Color(0xFFE5E7EB);
  Color get footerLinkColor => isDarkMode ? white.withOpacity(0.7) : textGray;
  Color get skipButtonBorderColor =>
      isDarkMode ? white.withOpacity(0.3) : white.withOpacity(0.5);
  Color get linkColor => isDarkMode ? secondryprimary : primary;
  Color get dividerColor =>
      isDarkMode ? white.withOpacity(0.1) : textFieldBorder;
  Color get badgeBg =>
      isDarkMode ? const Color(0xFF064E3B) : const Color(0xFFDCFCE7);
  Color get badgeText =>
      isDarkMode ? const Color(0xFF10B981) : const Color(0xFF22C55E);
  Color get cardBg => isDarkMode ? darkblack : white;
  Color get secondaryBg => isDarkMode ? bgbackground : bgLight;
  Color get switchActiveTrack => isDarkMode ? secondryprimary : primary;
  Color get switchInactiveTrack =>
      isDarkMode ? const Color(0xFF374151) : const Color(0xFFE2E8F0);

  // Status colors
  Color get successBg =>
      isDarkMode ? const Color(0xFF064E3B) : const Color(0xFFDCFCE7);
  Color get successText =>
      isDarkMode ? const Color(0xFF10B981) : const Color(0xFF22C55E);
  Color get errorBg =>
      isDarkMode ? const Color(0xFF451A1A) : const Color(0xFFFEE2E2);
  Color get errorText =>
      isDarkMode ? const Color(0xFFEF4444) : const Color(0xFFEF4444);
  Color get warningBg =>
      isDarkMode ? const Color(0xFF452B1A) : const Color(0xFFFEF3C7);
  Color get warningText =>
      isDarkMode ? const Color(0xFFF59E0B) : const Color(0xFFF59E0B);

  // Chip colors
  Color get chipSelectedBg => colorPrimary;
  Color get chipUnselectedBg => isDarkMode ? darkblack : white;
  Color get chipSelectedText => white;
  Color get chipUnselectedText =>
      isDarkMode ? white.withOpacity(0.5) : textGray;

  // Certificates specific
  Color get statsCardBg => isDarkMode ? const Color(0xFF1E293B) : white;
  Color get statsCardBorder =>
      isDarkMode ? white.withOpacity(0.1) : textFieldBorder;
  Color get secondaryActionBg =>
      isDarkMode ? const Color(0xFF334155) : secondarybackground;
  Color get secondaryActionText => isDarkMode ? blueaccentcolor : primary;
  Color get iconActionBg =>
      isDarkMode ? const Color(0xFF334155) : secondarybackground;

  // Branding
  Color get activeColor => colorPrimary;
}
