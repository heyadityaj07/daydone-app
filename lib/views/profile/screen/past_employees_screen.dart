import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/settings/past_employees_controller.dart';
import 'package:day_done/model/past_employee_model.dart';
import 'package:day_done/views/profile/bottomsheet/employee_details_sheet.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class PastEmployeesScreen extends GetView<PastEmployeesController> {
  const PastEmployeesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    // Initialize controller if not already initialized
    if (!Get.isRegistered<PastEmployeesController>()) {
      Get.put(PastEmployeesController());
    }

    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (controller.pastEmployees.isEmpty) {
                  return Center(
                    child: Text(
                      'No past employees found',
                      style: outfitMedium(
                        fontSize: 16,
                        color: theme.MsecondaryText,
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: controller.pastEmployees.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 20),
                  itemBuilder: (context, index) {
                    final employee = controller.pastEmployees[index];
                    String removedDate = 'N/A';
                    if (employee.removedAt != null) {
                      removedDate = DateFormat(
                        'dd MMM yyyy',
                      ).format(employee.removedAt!);
                    }

                    return _buildEmployeeCard(
                      context: context,
                      name: employee.fullName,
                      email: employee.email,
                      removedDate: removedDate,
                      contact: employee.phoneNumber.isEmpty
                          ? 'N/A'
                          : employee.phoneNumber,
                      duration: employee.duration,
                      employee: employee,
                    );
                  },
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = ThemeConfig(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => Get.back(),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.MstrokeColor),
                color: theme.McardBackground,
              ),
              child: Icon(
                Icons.arrow_back,
                color: theme.MprimaryText,
                size: 20,
              ),
            ),
          ),
          Text(
            'Past Employees',
            style: outfitBold(fontSize: 20, color: theme.MprimaryText),
          ),
          const SizedBox(width: 44),
        ],
      ),
    );
  }

  Widget _buildEmployeeCard({
    required String name,
    required String email,
    required String removedDate,
    required String contact,
    required String duration,
    required BuildContext context,
    required PastEmployeeModel employee,
  }) {
    final theme = ThemeConfig(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                name,
                style: outfitBold(fontSize: 18, color: theme.MprimaryText),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: theme.isDarkMode
                      ? const Color(0xFF271616)
                      : const Color(0xFFf8eaec),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Inactive',
                  style: outfitRegular(fontSize: 12, color: errorRed),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            email,
            style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
          ),
          const SizedBox(height: 20),
          _buildInfoRow(
            Icons.calendar_today_outlined,
            'Removed',
            removedDate,
            context,
          ),
          const SizedBox(height: 12),
          _buildInfoRow(Icons.phone_outlined, 'Contact', contact, context),
          const SizedBox(height: 12),
          _buildInfoRow(
            Icons.access_time_outlined,
            'Duration',
            duration,
            context,
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () {
              Get.bottomSheet(
                EmployeeDetailsSheet(employee: employee),
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
              );
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: theme.isDarkMode ? darkSecondaryBackground : accent4,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  'View Details',
                  style: outfitMedium(fontSize: 16, color: primary),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(
    IconData icon,
    String label,
    String value,
    BuildContext context,
  ) {
    final theme = ThemeConfig(context);
    return Row(
      children: [
        Icon(icon, size: 18, color: theme.MsecondaryText),
        const SizedBox(width: 12),
        Text(
          label,
          style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
        ),
        const Spacer(),
        Text(
          value,
          style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
        ),
      ],
    );
  }
}
