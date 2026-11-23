import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../configure/color.dart';
import '../../../configure/frontfamily.dart';
import '../../../controller/employees_side/employees_controller.dart';
import '../../../model/employee_model.dart';

class DeleteEmployeeSheet extends StatelessWidget {
  final Employee employee;
  DeleteEmployeeSheet({super.key, required this.employee});

  final EmployeesController controller = Get.find<EmployeesController>();

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(24),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Close Icon
            Align(
              alignment: Alignment.centerRight,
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

            // Dustbin Image
            Image.asset(
              "assets/images/dustbin.png",
              height: 120,
              width: 120,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 24),

            // Title
            Text(
              "Remove Employee",
              style: outfitBold(fontSize: 22, color: theme.MprimaryText),
            ),
            const SizedBox(height: 12),

            // Subtitle
            Text(
              "Are you sure you want to remove ${employee.fullName}? They will no longer have access.",
              textAlign: TextAlign.center,
              style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
            ),
            const SizedBox(height: 32),

            // Delete Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: () => controller.deleteEmployee(employee),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEF4444), // Red color
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  "Confirm Remove",
                  style: outfitMedium(fontSize: 16, color: white),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Cancel Button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: TextButton(
                onPressed: () => Get.back(),
                style: TextButton.styleFrom(
                  backgroundColor: theme.isDarkMode
                      ? darkSecondaryBackground
                      : accent4, // Very light grey
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  "Cancel",
                  style: outfitMedium(
                    fontSize: 16,
                    color: primary,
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
