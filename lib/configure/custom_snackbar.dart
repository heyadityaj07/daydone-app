import 'package:day_done/configure/color.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

enum SnackType { success, error, info, warning }

class AppSnackbar {
  void show({
    required String title,
    required String message,
    SnackType type = SnackType.info,
    SnackPosition position = SnackPosition.TOP,
  }) {
    Color backgroundColor;
    IconData icon;

    switch (type) {
      case SnackType.success:
        backgroundColor = successColor;
        icon = Icons.check_circle;
        break;
      case SnackType.error:
        backgroundColor = errorColor;
        icon = Icons.error;
        break;
      case SnackType.warning:
        backgroundColor = warningColor;
        icon = Icons.warning;
        break;
      default:
        backgroundColor = primary;
        icon = Icons.info;
    }

    Get.snackbar(
      title,
      message,
      snackPosition: position,
      backgroundColor: backgroundColor.withOpacity(0.95),
      colorText: Colors.white,
      margin: const EdgeInsets.all(16),
      borderRadius: 12,
      duration: const Duration(seconds: 3),
      animationDuration: const Duration(milliseconds: 300),
      icon: Icon(icon, color: Colors.white),
      shouldIconPulse: false,
      isDismissible: false, // Set to false to prevent GetX assertion crash on swipe to dismiss
      forwardAnimationCurve: Curves.easeOut,
    );
  }
}
