import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../configure/color.dart';
import '../../../configure/frontfamily.dart';
import '../../../controller/owner/settings/my_holidays_controller.dart';

class AddHolidayScreen extends GetView<MyHolidaysController> {
  const AddHolidayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    // // Clear form when opening
    // controller.clearForm();

    return Container(
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
                  "Add Holiday",
                  style: outfitMedium(fontSize: 20, color: theme.MprimaryText),
                ),
                GestureDetector(
                  onTap: () => Get.back(),
                  child: Container(
                    height: 20,
                    width: 20,
                    decoration: BoxDecoration(
                      color: theme.MprimaryText,
                      borderRadius: BorderRadius.circular(5),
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

            // Start Date
            Text(
              "Start date",
              style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => controller.selectDate(context, true),
              child: AbsorbPointer(
                child: TextField(
                  controller: controller.startDateController,
                  decoration: InputDecoration(
                    hintText: "DD/MM/YYYY",
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: primary, width: 1.5),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: primary, width: 1.5),
                    ),
                    suffixIcon: Icon(
                      Icons.calendar_today_outlined,
                      size: 18,
                      color: theme.MsecondaryText,
                    ),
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
                  ),
                  style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // End Date
            Text(
              "End date",
              style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => controller.selectDate(context, false),
              child: AbsorbPointer(
                child: TextField(
                  controller: controller.endDateController,
                  decoration: InputDecoration(
                    hintText: "DD/MM/YYYY",
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: primary, width: 1.5),
                    ),
                    focusedErrorBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: primary, width: 1.5),
                    ),
                    suffixIcon: Icon(
                      Icons.calendar_today_outlined,
                      size: 18,
                      color: theme.MsecondaryText,
                    ),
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
                  ),
                  style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Duration
            Obx(
              () => controller.duration.value.isNotEmpty
                  ? Column(
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            vertical: 14,
                            horizontal: 16,
                          ),
                          decoration: BoxDecoration(
                            color: theme.isDarkMode
                                ? Colors.transparent
                                : Color(0xFfECF6FF),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: theme.MstrokeColor),
                          ),
                          child: Center(
                            child: Text(
                              "Duration: ${controller.duration.value}",
                              style: outfitMedium(fontSize: 14, color: primary),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),

            // Reason
            Text(
              "Reason",
              style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: controller.reasonController,
              maxLines: 4,
              decoration: InputDecoration(
                hintText: "Enter reason (e.g. Fever)",
                hintStyle: outfitRegular(
                  fontSize: 14,
                  color: theme.MsecondaryText,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: primary, width: 1.5),
                ),
                errorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.MstrokeColor),
                ),
                focusedErrorBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: primary, width: 1.5),
                ),
                contentPadding: const EdgeInsets.all(16),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.MstrokeColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: theme.MstrokeColor),
                ),
              ),
              style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
            ),

            const SizedBox(height: 16),
            Obx(() {
              if (controller.checkingConflicts.value) {
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.isDarkMode
                        ? darkSecondaryBackground
                        : const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        "Checking conflicts...",
                        style: outfitRegular(
                          fontSize: 14,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ],
                  ),
                );
              } else if (controller.conflictMessage.value.isNotEmpty) {
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: const BoxDecoration(
                    color: Color(0xFFFEF2F2),
                    border: Border(
                      left: BorderSide(color: Color(0xFFEF4444), width: 4),
                    ),
                    borderRadius: BorderRadius.only(
                      topRight: Radius.circular(8),
                      bottomRight: Radius.circular(8),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Color(0xFFDC2626),
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Conflict Detected",
                              style: outfitBold(
                                fontSize: 14,
                                color: const Color(0xFF7F1D1D),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              controller.conflictMessage.value,
                              style: outfitRegular(
                                fontSize: 12,
                                color: const Color(0xFFB91C1C),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }
              return const SizedBox.shrink();
            }),
            const SizedBox(height: 24),

            // Buttons
            Obx(
              () => Container(
                width: double.infinity,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [gradientStart, primary],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ElevatedButton(
                  onPressed:
                      (controller.isLoading.value ||
                          controller.checkingConflicts.value ||
                          controller.conflictMessage.value.isNotEmpty)
                      ? null
                      : () => controller.addHolidayRequest(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: controller.isLoading.value
                      ? const CircularProgressIndicator(color: white)
                      : Text(
                          "Add Holiday",
                          style: outfitMedium(fontSize: 16, color: white),
                        ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                onPressed: () => Get.back(),
                style: OutlinedButton.styleFrom(
                  backgroundColor: theme.isDarkMode
                      ? darkSecondaryBackground
                      : accent4,
                  side: const BorderSide(color: Colors.transparent),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  "Cancel",
                  style: outfitMedium(fontSize: 16, color: primary),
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
