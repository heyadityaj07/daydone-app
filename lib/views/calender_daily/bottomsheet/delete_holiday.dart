import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../configure/color.dart';
import '../../../configure/frontfamily.dart';

class DeleteHoliday extends StatelessWidget {
  final VoidCallback onConfirm;

  const DeleteHoliday({super.key, required this.onConfirm});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Close Button
            Align(
              alignment: Alignment.topRight,
              child: GestureDetector(
                onTap: () => Get.back(),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: theme.MprimaryText,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.close,
                    size: 16,
                    color: theme.McardBackground,
                  ),
                ),
              ),
            ),

            // Image
            const SizedBox(height: 8),
            Image.asset(
              'assets/images/dustbin.png',
              height: 100, // Approximate height from screenshot
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                return Icon(Icons.delete_outline, size: 80, color: errorRed);
              },
            ),
            const SizedBox(height: 24),

            // Title
            Text(
              "Delete holiday?",
              style: outfitBold(
                fontSize: 20,
                color: theme.MprimaryText,
              ), // Bold title
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),

            // Subtitle
            Text(
              "This holiday will be permanently removed from your calendar.\nYou won't be able to undo this action.",
              style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),

            // Delete Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () {
                  onConfirm();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: errorRed, // Red color
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  "Delete holiday",
                  style: outfitMedium(fontSize: 16, color: white),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Cancel Button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: TextButton(
                onPressed: () => Get.back(),
                style: TextButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  "Cancel",
                  style: outfitMedium(
                    fontSize: 16,
                    color: primaryTheme,
                  ), // Blue text
                ),
              ),
            ),
            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }
}
