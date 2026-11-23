import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/AddJobController.dart';
import 'package:day_done/extenstion/size_box.dart';

class AddJobReportTab extends GetView<AddJobController> {
  const AddJobReportTab({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Obx(() {
      final isWide = MediaQuery.of(context).size.width > 600;
      final beforeEmpty = controller.beforePhotos.isEmpty;
      final afterEmpty = controller.afterPhotos.isEmpty;

      return SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Banner Card (Green) ───────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.isDarkMode
                    ? const Color(0xFF1E3A24)
                    : const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: theme.isDarkMode
                      ? const Color(0xFF2E7D32).withOpacity(0.5)
                      : const Color(0xFFC8E6C9),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Report",
                    style: AppStyle.tx14W4001111.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: theme.isDarkMode
                          ? const Color(0xFF81C784)
                          : const Color(0xFF2E7D32),
                    ),
                  ),
                  6.height,
                  Text(
                    "Generate a job report using the before and after photos captured for this job.",
                    style: AppStyle.tx14W4001111.copyWith(
                      fontSize: 13,
                      color: theme.isDarkMode
                          ? const Color(0xFFA5D6A7)
                          : const Color(0xFF4CAF50),
                    ),
                  ),
                ],
              ),
            ),
            20.height,

            // ── Report Readiness Card ───────────────────────────────
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: theme.McardBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.MstrokeColor),
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Report Readiness",
                    style: AppStyle.tx14W4001111.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: theme.MprimaryText,
                    ),
                  ),
                  16.height,
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final beforeCard = Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: beforeEmpty
                              ? (theme.isDarkMode
                                  ? const Color(0xFF3E2723)
                                  : const Color(0xFFFFF8E1))
                              : (theme.isDarkMode
                                  ? const Color(0xFF1E3A24)
                                  : const Color(0xFFE8F5E9)),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: beforeEmpty
                                ? (theme.isDarkMode
                                    ? Colors.orange.shade800
                                    : Colors.orange.shade300)
                                : (theme.isDarkMode
                                    ? Colors.green.shade800
                                    : Colors.green.shade300),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              beforeEmpty
                                  ? Icons.warning_amber_rounded
                                  : Icons.check_circle_outline_rounded,
                              color: beforeEmpty
                                  ? Colors.orange.shade700
                                  : Colors.green.shade700,
                              size: 24,
                            ),
                            12.width,
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    beforeEmpty
                                        ? "No Before Photos Found"
                                        : "Before Photos Available",
                                    style: AppStyle.tx14W4001111.copyWith(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                  4.height,
                                  Text(
                                    "${controller.beforePhotos.length} ${controller.beforePhotos.length == 1 ? 'photo' : 'photos'}",
                                    style: AppStyle.tx14W4001111.copyWith(
                                      color: theme.MsecondaryText,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );

                      final afterCard = Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: afterEmpty
                              ? (theme.isDarkMode
                                  ? const Color(0xFF3E2723)
                                  : const Color(0xFFFFF8E1))
                              : (theme.isDarkMode
                                  ? const Color(0xFF1E3A24)
                                  : const Color(0xFFE8F5E9)),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: afterEmpty
                                ? (theme.isDarkMode
                                    ? Colors.orange.shade800
                                    : Colors.orange.shade300)
                                : (theme.isDarkMode
                                    ? Colors.green.shade800
                                    : Colors.green.shade300),
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              afterEmpty
                                  ? Icons.warning_amber_rounded
                                  : Icons.check_circle_outline_rounded,
                              color: afterEmpty
                                  ? Colors.orange.shade700
                                  : Colors.green.shade700,
                              size: 24,
                            ),
                            12.width,
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    afterEmpty
                                        ? "No After Photos Found"
                                        : "After Photos Available",
                                    style: AppStyle.tx14W4001111.copyWith(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                  4.height,
                                  Text(
                                    "${controller.afterPhotos.length} ${controller.afterPhotos.length == 1 ? 'photo' : 'photos'}",
                                    style: AppStyle.tx14W4001111.copyWith(
                                      color: theme.MsecondaryText,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );

                      if (isWide) {
                        return Row(
                          children: [
                            Expanded(child: beforeCard),
                            16.width,
                            Expanded(child: afterCard),
                          ],
                        );
                      } else {
                        return Column(
                          children: [
                            beforeCard,
                            12.height,
                            afterCard,
                          ],
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
            20.height,

            // ── Generate Report Button Card ─────────────────────────
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: theme.McardBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.MstrokeColor),
              ),
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Get.snackbar(
                      "Save Job",
                      "Please save the job before generating a report.",
                      backgroundColor: Colors.amber.shade800,
                      colorText: Colors.white,
                      snackPosition: SnackPosition.BOTTOM,
                    );
                  },
                  icon: const Icon(
                    Icons.assignment_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                  label: const Text(
                    "Generate Report",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF00A651),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 14,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }
}
