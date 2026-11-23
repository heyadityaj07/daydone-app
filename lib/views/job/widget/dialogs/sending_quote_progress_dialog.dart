import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SendingQuoteProgressDialog extends StatelessWidget {
  final String title;
  final String message;

  const SendingQuoteProgressDialog({
    super.key,
    this.title = 'Sending Quote',
    this.message =
        'Please wait, sending quotation to customer. This may take a few moments...',
  });

  static BuildContext? _dialogContext;
  static bool _isOpen = false;
  static bool get isOpen => _isOpen;

  static void show({
    String title = 'Sending Quote',
    String message =
        'Please wait, sending quotation to customer. This may take a few moments...',
  }) {
    if (_isOpen) return;
    _isOpen = true;
    Get.dialog(
      SendingQuoteProgressDialog(title: title, message: message),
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
          "[SendingQuoteProgressDialog] error popping via dialogContext: $e",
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
                // Animated spinning progress indicator with send icon
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF1E3A8A).withValues(alpha: 0.3)
                            : const Color(0xFFDBEAFE),
                        shape: BoxShape.circle,
                      ),
                    ),
                    SizedBox(
                      width: 52,
                      height: 52,
                      child: CircularProgressIndicator(
                        strokeWidth: 3.5,
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF2563EB),
                        ),
                        backgroundColor: isDark
                            ? const Color(0xFF1E3A8A)
                            : const Color(0xFFBFDBFE),
                      ),
                    ),
                    const Icon(
                      Icons.send_rounded,
                      color: Color(0xFF2563EB),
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
