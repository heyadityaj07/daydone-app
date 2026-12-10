import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Why connecting Xero or QuickBooks failed. Stays until the user has read it.
class ConnectionErrorDialog extends StatelessWidget {
  final String message;

  const ConnectionErrorDialog({super.key, required this.message});

  static bool _isOpen = false;

  /// The same return link can arrive twice, so only one is shown at a time.
  static Future<void> show(String message) async {
    if (_isOpen) return;
    _isOpen = true;
    try {
      await Get.dialog(
        ConnectionErrorDialog(message: message),
        barrierDismissible: false,
      );
    } finally {
      _isOpen = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return AlertDialog(
      backgroundColor: theme.McardBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      icon: const Icon(Icons.error_outline, color: Colors.red, size: 40),
      title: Text(
        'Connection Error',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: theme.MprimaryText,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      content: SingleChildScrollView(
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: TextStyle(color: theme.MsecondaryText, fontSize: 14),
        ),
      ),
      actions: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('I Understand'),
          ),
        ),
      ],
    );
  }
}
