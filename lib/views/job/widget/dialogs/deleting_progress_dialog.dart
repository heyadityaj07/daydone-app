import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class DeletingProgressDialog extends StatelessWidget {
  final String title;
  final String message;
  final IconData icon;
  final Color? iconColor;
  final Color? progressColor;
  final Color? circleBackgroundColor;
  final Color? progressTrackColor;

  const DeletingProgressDialog({
    super.key,
    this.title = 'Deleting Recurring Series',
    this.message =
        'Please wait, deleting all jobs in this recurring series. This may take a few moments...',
    this.icon = Icons.delete_sweep_rounded,
    this.iconColor,
    this.progressColor,
    this.circleBackgroundColor,
    this.progressTrackColor,
  });

  static BuildContext? _dialogContext;
  static bool _isOpen = false;
  static bool get isOpen => _isOpen;

  static void show({
    String title = 'Deleting Recurring Series',
    String message =
        'Please wait, deleting all jobs in this recurring series. This may take a few moments...',
    IconData icon = Icons.delete_sweep_rounded,
    Color? iconColor,
    Color? progressColor,
    Color? circleBackgroundColor,
    Color? progressTrackColor,
  }) {
    if (_isOpen) return;
    _isOpen = true;
    Get.dialog(
      DeletingProgressDialog(
        title: title,
        message: message,
        icon: icon,
        iconColor: iconColor,
        progressColor: progressColor,
        circleBackgroundColor: circleBackgroundColor,
        progressTrackColor: progressTrackColor,
      ),
      barrierDismissible: false,
    ).then((_) {
      _isOpen = false;
      _dialogContext = null;
    });
  }

  static void hide() {
    _isOpen = false;

    // 1. Pop directly via the dialog's own BuildContext if mounted
    if (_dialogContext != null && _dialogContext!.mounted) {
      try {
        Navigator.of(_dialogContext!, rootNavigator: true).pop();
      } catch (e) {
        debugPrint(
          "[DeletingProgressDialog] error popping via dialogContext: $e",
        );
      }
      _dialogContext = null;
    }

    // 2. Fallback via root navigator or GetX
    try {
      if (Get.isDialogOpen == true) {
        final navState =
            Get.key.currentState ??
            (Get.context != null
                ? Navigator.of(Get.context!, rootNavigator: true)
                : null);
        if (navState != null && navState.canPop()) {
          navState.pop();
        }
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    _dialogContext = context;
    final theme = ThemeConfig(context);
    final isDark = theme.isDarkMode;

    const primaryRed = Color(0xFFDC2626);
    final effectiveIconColor = iconColor ?? primaryRed;
    final effectiveProgressColor = progressColor ?? primaryRed;
    final effectiveCircleBg = circleBackgroundColor ??
        (isDark ? const Color(0xFF451A1A) : const Color(0xFFFEE2E2));
    final effectiveTrackColor = progressTrackColor ??
        (isDark ? const Color(0xFF7F1D1D) : const Color(0xFFFECACA));

    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: theme.cardBg,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: isDark
              ? BorderSide(color: theme.MstrokeColor, width: 1)
              : BorderSide.none,
        ),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Animated spinning progress indicator with icon
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: effectiveCircleBg,
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(
                      width: 52,
                      height: 52,
                      child: CircularProgressIndicator(
                        strokeWidth: 3.5,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          effectiveProgressColor,
                        ),
                        backgroundColor: effectiveTrackColor,
                      ),
                    ),
                    Icon(
                      icon,
                      color: effectiveIconColor,
                      size: 24,
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Title
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: outfitBold(
                    fontSize: 18,
                    color: theme.MprimaryText,
                  ),
                ),
                const SizedBox(height: 10),

                // Message
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: outfitRegular(
                    fontSize: 13,
                    color: isDark
                        ? theme.MsecondaryText
                        : const Color(0xFF4B5563),
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),

                // Safety notice pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF1E293B)
                        : const Color(0xFFF3F4F6),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_clock_outlined,
                        size: 14,
                        color: theme.MsecondaryText,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Please do not close the app',
                        style: outfitMedium(
                          fontSize: 12,
                          color: theme.MsecondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
