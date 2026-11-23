import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/profile/editprofilecontroller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../configure/color.dart';
import '../../../configure/frontfamily.dart';

class QuoteValidityPeriodSheet extends GetView<EditProfileController> {
  const QuoteValidityPeriodSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Quote Validity Period",
                  style: outfitBold(fontSize: 18, color: theme.MprimaryText),
                ),
                GestureDetector(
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
              ],
            ),
            const SizedBox(height: 24),

            // Input Field
            RichText(
              text: TextSpan(
                text: "Default Quote Validity (Days)",
                style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
                children: [
                  TextSpan(
                    text: " *",
                    style: outfitMedium(fontSize: 14, color: errorRed),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: controller.quoteValidityController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.MstrokeColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.MstrokeColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: colorPrimary),
                ),
              ),
              style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
            ),
            const SizedBox(height: 8),
            Text(
              "Enter a value between 1 and 365 days. Common values: 7, 14, 30, 60, 90 days",
              style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
            ),
            const SizedBox(height: 16),

            // Preview Box
            ValueListenableBuilder<TextEditingValue>(
              valueListenable: controller.quoteValidityController,
              builder: (context, value, child) {
                String preview = controller.calculatePreviewDate(value.text);
                if (preview.isEmpty) return const SizedBox.shrink();
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.isDarkMode
                        ? colorPrimary.withValues(alpha: 0.15)
                        : const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.isDarkMode
                          ? colorPrimary.withValues(alpha: 0.3)
                          : const Color(0xFFBFDBFE),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Preview:",
                        style: outfitMedium(
                          fontSize: 12,
                          color: theme.isDarkMode
                              ? const Color(0xFF60A5FA)
                              : colorPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "If you send a quote today, it will be valid until $preview",
                        style: outfitRegular(
                          fontSize: 13,
                          color: theme.isDarkMode
                              ? const Color(0xFF93C5FD)
                              : colorPrimary,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 24),

            // Save Changes Button
            Obx(
              () => GestureDetector(
                onTap: controller.isLoading.value
                    ? null
                    : () => controller.updateQuoteValidity(),
                child: Container(
                  width: double.infinity,
                  height: 48,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [gradientStart, gradientEnd],
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: controller.isLoading.value
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          "Save Changes",
                          style: outfitMedium(fontSize: 16, color: white),
                        ),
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
                  backgroundColor: theme.isDarkMode
                      ? darkSecondaryBackground
                      : accent4, // Light Grey
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  "Cancel",
                  style: outfitMedium(fontSize: 16, color: colorPrimary),
                ),
              ),
            ),
            SizedBox(height: MediaQuery.of(context).padding.bottom + 50),
          ],
        ),
      ),
    );
  }
}
