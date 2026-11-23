import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../configure/color.dart';
import '../../../configure/frontfamily.dart';
import '../../../controller/employees_side/employees_controller.dart';
import '../../../model/employee_model.dart';
import '../bottomsheet/edit_employee_screen.dart';

class EmployeeDetailsScreen extends GetView<EmployeesController> {
  final Employee employee;

  const EmployeeDetailsScreen({super.key, required this.employee});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Scaffold(
      backgroundColor: theme.MprimaryBackground, // As per design
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: theme.MstrokeColor),
                      ),
                      child: Icon(
                        Icons.arrow_back,
                        color: theme.MprimaryText,
                        size: 20,
                      ),
                    ),
                  ),
                  Text(
                    'Employee Details',
                    style: outfitBold(fontSize: 22, color: theme.MprimaryText),
                  ),
                  GestureDetector(
                    onTap: () {
                      Get.bottomSheet(
                        EditEmployeeScreen(employee: employee),
                        isScrollControlled: true,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: theme.MstrokeColor),
                      ),
                      child: Image.asset(
                        "assets/images/edit_profile.png",
                        height: 20,
                        width: 20,
                        color: theme.MprimaryText,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Profile Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: theme.isDarkMode
                        ? [Color(0xFF162A4D), Color(0xFF0A111F)]
                        : [Color(0xFFECF6FF), Colors.white],

                    stops: [0.1, 1.0],
                    // colors: [white, brandsoftaccent.withOpacity(0.3)],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  // color: const Color(
                  //   0xFFF9FAFB,
                  // ), // Very light gray/blueish from design
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          employee.name,
                          style: outfitBold(
                            fontSize: 18,
                            color: theme.MprimaryText,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            employee.status,
                            style: outfitRegular(
                              fontSize: 12,
                              color: const Color(0xFF22C55E),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      Icons.email_outlined,
                      employee.email,
                      context,
                    ),
                    const SizedBox(height: 8),
                    _buildInfoRow(
                      Icons.phone_outlined,
                      employee.phoneNumber.isNotEmpty
                          ? employee.phoneNumber
                          : 'No phone number',
                      context,
                    ),
                    const SizedBox(height: 8),
                    _buildInfoRow(
                      Icons.people_outline,
                      employee.hasCustomerAccess
                          ? "Customer Access"
                          : "No Customer Access",
                      context,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Activity Stats
              Text(
                "ACTIVITY",
                style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  border: Border.all(color: theme.MstrokeColor),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Obx(() {
                  final stats =
                      controller.taskStats[employee.id] ??
                      {'total': 0, 'active': 0, 'completed': 0};
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildStatItem(
                        "Total Tasks",
                        "${stats['total'] ?? 0}",
                        context,
                      ),
                      _buildVerticalDivider(context),
                      _buildStatItem(
                        "Active",
                        "${stats['active'] ?? 0}",
                        context,
                      ),
                      _buildVerticalDivider(context),
                      _buildStatItem(
                        "Completed",
                        "${stats['completed'] ?? 0}",
                        context,
                      ),
                    ],
                  );
                }),
              ),

              const SizedBox(height: 24),

              // Holiday Balance
              Text(
                "HOLIDAY BALANCE (YEARLY)",
                style: outfitRegular(fontSize: 12, color: textGray),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                  border: Border.all(color: theme.MstrokeColor),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildStatItem(
                      "Allowance",
                      "${employee.holidayAllowance}",
                      valueColor: colorPrimary,
                      context,
                    ),
                    _buildVerticalDivider(context),
                    _buildStatItem(
                      "Used",
                      "${employee.holidayRequests}",
                      context,
                      valueColor: const Color(0xFFF59E0B),
                    ),
                    _buildVerticalDivider(context),
                    _buildStatItem(
                      "Remaining",
                      "${(employee.holidayAllowance - employee.holidayRequests).clamp(0, 999)}",
                      valueColor: const Color(0xFF22C55E),
                      context,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Holiday Requests
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "HOLIDAY REQUESTS",
                    style: outfitRegular(
                      fontSize: 12,
                      color: theme.MsecondaryText,
                    ),
                  ),
                  Text(
                    "01", // Mock count
                    style: outfitRegular(
                      fontSize: 12,
                      color: theme.MsecondaryText,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Request Card (Mock)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: theme.MsecondaryText),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildRequestInfo("Start Date", "04/02/2026", context),
                        _buildRequestInfo("End Date", "04/02/2026", context),
                        _buildRequestInfo("Duration", "1 day", context),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: _buildRequestInfo(
                            "Note",
                            "Fever",
                            isBoldValue: true,
                            context,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF3C7), // Light Orange
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            "Pending",
                            style: outfitRegular(
                              fontSize: 12,
                              color: const Color(0xFFD97706),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Action Buttons
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () async {
                              try {
                                // Find and approve the pending holiday request
                                final snap = await FirebaseFirestore.instance
                                    .collection('holidayRequests')
                                    .where('employeeId', isEqualTo: employee.id)
                                    .where('status', isEqualTo: 'pending')
                                    .limit(1)
                                    .get();
                                if (snap.docs.isNotEmpty) {
                                  await snap.docs.first.reference.update({
                                    'status': 'approved',
                                  });
                                  AppSnackbar().show(
                                    title: 'Approved',
                                    message: 'Holiday request approved.',
                                    position: SnackPosition.BOTTOM,
                                    type: SnackType.success,
                                  );
                                }
                              } catch (e) {
                                AppSnackbar().show(
                                  title: 'Error',
                                  message: 'Failed to approve: $e',
                                  position: SnackPosition.BOTTOM,
                                  type: SnackType.error,
                                );
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: successColor,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            child: Text(
                              "Approve",
                              style: outfitMedium(
                                fontSize: 16,
                                color: inverseText,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () async {
                              try {
                                final snap = await FirebaseFirestore.instance
                                    .collection('holidayRequests')
                                    .where('employeeId', isEqualTo: employee.id)
                                    .where('status', isEqualTo: 'pending')
                                    .limit(1)
                                    .get();
                                if (snap.docs.isNotEmpty) {
                                  await snap.docs.first.reference.update({
                                    'status': 'rejected',
                                  });
                                  AppSnackbar().show(
                                    title: 'Rejected',
                                    message: 'Holiday request rejected.',
                                    position: SnackPosition.BOTTOM,
                                    type: SnackType.error,
                                  );
                                }
                              } catch (e) {
                                AppSnackbar().show(
                                  title: 'Error',
                                  message: 'Failed to reject: $e',
                                  position: SnackPosition.BOTTOM,
                                  type: SnackType.error,
                                );
                              }
                            },
                            style: OutlinedButton.styleFrom(
                              backgroundColor: theme.McardBackground,
                              side: const BorderSide(color: Color(0xFFEF4444)),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            child: Text(
                              "Reject",
                              style: outfitMedium(
                                fontSize: 16,
                                color: const Color(0xFFEF4444),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text, BuildContext context) {
    final theme = ThemeConfig(context);
    return Row(
      children: [
        Icon(icon, size: 16, color: theme.MsecondaryText),
        const SizedBox(width: 8),
        Text(
          text,
          style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
        ),
      ],
    );
  }

  Widget _buildStatItem(
    String label,
    String value,
    BuildContext context, {
    Color? valueColor,
  }) {
    final theme = ThemeConfig(context);
    return Column(
      children: [
        Text(
          label,
          style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: outfitMedium(
            fontSize: 18,
            color: valueColor ?? theme.MprimaryText,
          ),
        ),
      ],
    );
  }

  Widget _buildVerticalDivider(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(height: 30, width: 1, color: theme.MstrokeColor);
  }

  Widget _buildRequestInfo(
    String label,
    String value,
    BuildContext context, {
    bool isBoldValue = false,
  }) {
    final theme = ThemeConfig(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: isBoldValue
              ? outfitMedium(fontSize: 14, color: theme.MprimaryText)
              : outfitRegular(fontSize: 14, color: theme.MprimaryText),
        ),
      ],
    );
  }
}
