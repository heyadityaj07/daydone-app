import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/settings/DebtController.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ExportBottomSheet extends GetView<DebtController> {
  const ExportBottomSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              children: [
                const SizedBox(height: 50, width: double.infinity),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      "Export Debt Report",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: theme.MprimaryText,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  top: 0,
                  child: GestureDetector(
                    onTap: () => Get.back(),
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: const BoxDecoration(
                        color: Colors.black,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.close,
                        size: 14,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              "Download a copy of your outstanding payments report.",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: theme.MsecondaryText,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 24),

            /// Format Options
            Obx(
              () => _exportOption(
                context: context,
                title: "Export as Excel (.xlsx)",
                subtitle: "Best for editing, calculations, and accounting use.",
                selected: controller.exportType.value == ExportType.excel,
                onTap: () => controller.selectExportType(ExportType.excel),
              ),
            ),
            const SizedBox(height: 12),
            Obx(
              () => _exportOption(
                context: context,
                title: "Export as PDF",
                subtitle: "Best for sharing, printing, or client reference.",
                selected: controller.exportType.value == ExportType.pdf,
                onTap: () => controller.selectExportType(ExportType.pdf),
              ),
            ),

            const SizedBox(height: 24),

            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                "Include:",
                style: TextStyle(
                  color: theme.MsecondaryText,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 4),

            /// Checkboxes
            Obx(
              () => _buildCheckbox(
                theme,
                "All customers",
                controller.includeAllCustomers.value,
                controller.toggleAllCustomers,
              ),
            ),
            Obx(
              () => _buildCheckbox(
                theme,
                "Overdue only",
                controller.includeOverdueOnly.value,
                controller.toggleOverdueOnly,
              ),
            ),

            const SizedBox(height: 24),

            /// Export button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: controller.exportReport,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2E6FE4),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: const Text(
                  "Export",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            /// Cancel button
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: () => Get.back(),
                style: TextButton.styleFrom(
                  backgroundColor: const Color(0xFFF7F9FC),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  "Cancel",
                  style: TextStyle(
                    color: Color(0xFF2E6FE4),
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckbox(
    ThemeConfig theme,
    String label,
    bool value,
    Function(bool?) onChanged,
  ) {
    return InkWell(
      onTap: () => onChanged(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Container(
              height: 20,
              width: 20,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: value ? const Color(0xFF2E6FE4) : theme.MstrokeColor,
                  width: 1.5,
                ),
                color: value ? const Color(0xFF2E6FE4) : Colors.transparent,
              ),
              child: value
                  ? const Icon(Icons.check, size: 14, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 12),
            Text(
              label,
              style: TextStyle(color: theme.MsecondaryText, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _exportOption({
    required BuildContext context,
    required String title,
    required String subtitle,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final theme = ThemeConfig(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border: Border.all(
            color: selected ? const Color(0xFF2E6FE4) : theme.MstrokeColor,
          ),
          borderRadius: BorderRadius.circular(12),
          color: selected
              ? const Color(0xFF2E6FE4).withOpacity(0.04)
              : Colors.transparent,
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: theme.MprimaryText,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(fontSize: 12, color: theme.MsecondaryText),
                  ),
                ],
              ),
            ),
            Icon(
              selected ? Icons.check_circle : Icons.radio_button_unchecked,
              color: selected ? const Color(0xFF2E6FE4) : theme.MsecondaryText,
            ),
          ],
        ),
      ),
    );
  }
}
