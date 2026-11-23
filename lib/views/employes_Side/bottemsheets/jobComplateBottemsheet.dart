// -------------------- Completion Confirmation Bottom Sheet --------------------
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CompletionConfirmationBottomSheet extends StatelessWidget {
  const CompletionConfirmationBottomSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      color: theme.McardBackground,
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 24),

          // Question
          Text(
            'Mark job as completed?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: theme.MprimaryText,
            ),
          ),
          const SizedBox(height: 12),

          // Description
          Text(
            'Make sure all tasks are finished before confirming.\nOnce marked as completed, this job cannot be edited.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: theme.MsecondaryText,
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 32),

          // Yes button
          SizedBox(
            width: double.infinity,
            child: GestureDetector(
              onTap: () {
                Get.back();
                AppSnackbar().show(
                  title: 'Success',
                  message: 'Job marked as completed',
                  position: SnackPosition.BOTTOM,
                  type: SnackType.success,
                );
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF58ACFE), Color(0xFF1E5DE7)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(
                  child: Text(
                    "Yes, mark as completed",
                    style: TextStyle(
                      color: inverseText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Cancel button
          SizedBox(
            width: double.infinity,
            child: Container(
              height: 48,
              decoration: BoxDecoration(
                color: theme.isDarkMode ? darkSecondaryBackground : accent4,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextButton(
                onPressed: () => Get.back(),
                style: TextButton.styleFrom(
                  foregroundColor: primary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Cancel'),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
