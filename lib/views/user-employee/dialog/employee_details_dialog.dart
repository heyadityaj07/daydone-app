import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../configure/color.dart';
import '../../../configure/frontfamily.dart';
import '../../../controller/employees_side/employees_controller.dart';
import '../../../model/employee_model.dart';
import '../bottomsheet/delete_employee_sheet.dart';
import '../bottomsheet/edit_employee_screen.dart';

class EmployeeDetailsDialog extends StatelessWidget {
  final Employee employee;
  final EmployeesController controller = Get.find<EmployeesController>();

  EmployeeDetailsDialog({super.key, required this.employee});

  Employee get currentEmployee => controller.employees.firstWhere(
    (e) => e.id == employee.id,
    orElse: () => employee,
  );

  int _calculateUsedHolidays(Employee emp) {
    int used = 0;
    final int currentYear = DateTime.now().year;

    final employeeHolidays = controller.approvedHolidays.where(
      (h) => h['employeeId'] == emp.id,
    );

    for (var h in employeeHolidays) {
      final startDate = h['startDate'] as DateTime?;
      if (startDate != null && startDate.year == currentYear) {
        if (h['totalDays'] != null) {
          used += (h['totalDays'] as num).toInt();
        } else {
          final endDate = h['endDate'] as DateTime?;
          if (endDate != null) {
            final diff = endDate.difference(startDate).inDays;
            used += (diff + 1).abs();
          } else {
            used += 1;
          }
        }
      }
    }
    return used;
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Obx(() {
      final emp = currentEmployee;
      final int allowance = emp.holidayAllowance;
      final int usedHolidays = _calculateUsedHolidays(emp);
      final int remainingHolidays = allowance - usedHolidays;

      return Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          width: double.infinity,
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85,
            maxWidth: 600,
          ),
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ─── Header ──────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Employee Details',
                      style: outfitMedium(
                        fontSize: 20,
                        color: theme.MprimaryText,
                      ),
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
              ),
              Divider(color: theme.MstrokeColor, height: 1),

              // ─── Scrollable Content ──────────────────────────────
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Info
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              emp.fullName,
                              style: outfitBold(
                                fontSize: 22,
                                color: theme.MprimaryText,
                              ),
                            ),
                          ),
                          if (emp.role == 'manager') ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF3E8FF),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                'Manager',
                                style: outfitMedium(
                                  fontSize: 11,
                                  color: const Color(0xFF7E22CE),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      _buildInfoRow(Icons.mail_outline, emp.email, theme),
                      const SizedBox(height: 6),
                      _buildInfoRow(
                        Icons.phone_outlined,
                        emp.phoneNumber.isNotEmpty
                            ? emp.phoneNumber
                            : 'No phone number',
                        theme,
                      ),
                      const SizedBox(height: 24),

                      // Holiday Balance
                      Text(
                        'Holiday Balance (Yearly)',
                        style: outfitMedium(
                          fontSize: 14,
                          color: theme.MsecondaryText,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          _buildHolidayCard(
                            'Allowance',
                            allowance.toString(),
                            const Color(0xFFEFF6FF), // Blue
                            const Color(0xFF2563EB),
                            const Color(0xFFBFDBFE),
                            const Color(0xFF1E3A8A),
                            theme,
                          ),
                          const SizedBox(width: 8),
                          _buildHolidayCard(
                            'Used',
                            usedHolidays.toString(),
                            const Color(0xFFFFFBEB), // Amber
                            const Color(0xFFD97706),
                            const Color(0xFFFDE68A),
                            const Color(0xFF78350F),
                            theme,
                          ),
                          const SizedBox(width: 8),
                          _buildHolidayCard(
                            'Remaining',
                            remainingHolidays.toString(),
                            const Color(0xFFF0FDF4), // Green
                            const Color(0xFF16A34A),
                            const Color(0xFFBBF7D0),
                            const Color(0xFF14532D),
                            theme,
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Task Stats
                      Obx(() {
                        final stats =
                            controller.taskStats[employee.id] ??
                            {'total': 0, 'active': 0, 'completed': 0};
                        final int total = stats['total'] ?? 0;
                        final int active = stats['active'] ?? 0;
                        final int completed = stats['completed'] ?? 0;

                        return GridView.count(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisCount: 2,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 2.2,
                          children: [
                            _buildStatBox(
                              Icons.business_center_outlined,
                              'Total Tasks',
                              total.toString(),
                              theme.MsecondaryText,
                              theme.MprimaryText,
                              theme,
                            ),
                            _buildStatBox(
                              Icons.trending_up,
                              'Active',
                              active.toString(),
                              const Color(0xFF9333EA), // Purple
                              const Color(0xFF581C87),
                              theme,
                            ),
                            _buildStatBox(
                              Icons.check_circle_outline,
                              'Done',
                              completed.toString(),
                              const Color(0xFF16A34A), // Green
                              const Color(0xFF14532D),
                              theme,
                            ),
                            _buildStatBox(
                              Icons.person_outline,
                              'App Access',
                              emp.hasCustomerAccess ? 'Yes' : 'No',
                              const Color(0xFF2563EB), // Blue
                              const Color(0xFF1E3A8A),
                              theme,
                            ),
                            _buildStatBox(
                              Icons.business_center,
                              'Job Assignable',
                              emp.assignable ? 'Yes' : 'No',
                              const Color(0xFF9333EA), // Purple
                              const Color(0xFF581C87),
                              theme,
                            ),
                          ],
                        );
                      }),
                      const SizedBox(height: 20),

                      // Holiday Requests (Pending)
                      StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance
                            .collection('holidayRequests')
                            .where('employeeId', isEqualTo: employee.id)
                            .where('status', isEqualTo: 'pending')
                            .snapshots(),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData ||
                              snapshot.data!.docs.isEmpty) {
                            return const SizedBox.shrink(); // Hide if no pending requests
                          }

                          final requests = snapshot.data!.docs;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    "PENDING HOLIDAY REQUESTS",
                                    style: outfitBold(
                                      fontSize: 12,
                                      color: theme.MsecondaryText,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: theme.isDarkMode
                                          ? bgLight.withOpacity(0.1)
                                          : const Color(0xFFFEE2E2),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      "${requests.length}",
                                      style: outfitBold(
                                        fontSize: 12,
                                        color: const Color(0xFFDC2626),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ...requests.map((doc) {
                                final data = doc.data() as Map<String, dynamic>;
                                final start = data['startDate'] as Timestamp?;
                                final end = data['endDate'] as Timestamp?;
                                final startStr = start != null
                                    ? _formatDate(start.toDate())
                                    : 'Unknown';
                                final endStr = end != null
                                    ? _formatDate(end.toDate())
                                    : 'Unknown';
                                final note =
                                    data['note'] ?? 'No reason provided';

                                int duration = 0;
                                if (data['totalDays'] != null) {
                                  duration = (data['totalDays'] as num).toInt();
                                } else if (start != null && end != null) {
                                  duration =
                                      end
                                          .toDate()
                                          .difference(start.toDate())
                                          .inDays
                                          .abs() +
                                      1;
                                }

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 12),
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: theme.isDarkMode
                                        ? theme.MprimaryBackground
                                        : const Color(
                                            0xFFFEF3C7,
                                          ).withOpacity(0.3),
                                    border: Border.all(
                                      color: const Color(0xFFFDE68A),
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.spaceBetween,
                                        children: [
                                          _buildRequestInfo(
                                            "Start",
                                            startStr,
                                            theme,
                                          ),
                                          _buildRequestInfo(
                                            "End",
                                            endStr,
                                            theme,
                                          ),
                                          _buildRequestInfo(
                                            "Duration",
                                            "$duration day${duration > 1 ? 's' : ''}",
                                            theme,
                                            isBold: true,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        "Note: $note",
                                        style: outfitRegular(
                                          fontSize: 13,
                                          color: theme.MsecondaryText,
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: ElevatedButton(
                                              onPressed: () =>
                                                  _updateHolidayStatus(
                                                    doc.reference,
                                                    'approved',
                                                  ),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: const Color(
                                                  0xFF16A34A,
                                                ),
                                                elevation: 0,
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: 10,
                                                    ),
                                              ),
                                              child: Text(
                                                "Approve",
                                                style: outfitMedium(
                                                  fontSize: 14,
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: OutlinedButton(
                                              onPressed: () =>
                                                  _updateHolidayStatus(
                                                    doc.reference,
                                                    'rejected',
                                                  ),
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor: const Color(
                                                  0xFFDC2626,
                                                ),
                                                side: const BorderSide(
                                                  color: Color(0xFFDC2626),
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                ),
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: 10,
                                                    ),
                                              ),
                                              child: Text(
                                                "Reject",
                                                style: outfitMedium(
                                                  fontSize: 14,
                                                  color: const Color(
                                                    0xFFEF4444,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),

              // ─── Actions Grid ──────────────────────────────────────────
              Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Get.back(); // close dialog before opening bottom sheet
                          Get.bottomSheet(
                            EditEmployeeScreen(employee: employee),
                            isScrollControlled: true,
                          );
                        },
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: Text(
                          'Edit Employee',
                          style: outfitMedium(
                            fontSize: 14,
                            color: theme.MprimaryText,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: theme.MprimaryText,
                          side: BorderSide(color: theme.MstrokeColor),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          Get.back(); // close dialog before opening bottom sheet
                          Get.bottomSheet(
                            DeleteEmployeeSheet(employee: employee),
                            isScrollControlled: true,
                          );
                        },
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: Text(
                          'Remove Employee',
                          style: outfitMedium(
                            fontSize: 14,
                            color: const Color(0xFFEF4444),
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFEF4444),
                          side: BorderSide(color: theme.MstrokeColor),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    });
  }

  // ─── Private Helpers ────────────────────────────────────────────────────────

  String _formatDate(DateTime d) {
    return "${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}";
  }

  Future<void> _updateHolidayStatus(
    DocumentReference docRef,
    String status,
  ) async {
    try {
      if (status == 'approved') {
        // Fetch the holiday request data
        final holidayDoc = await docRef.get();
        final holidayData = holidayDoc.data() as Map<String, dynamic>?;
        if (holidayData == null) return;

        final int requestedDays =
            (holidayData['totalDays'] as num?)?.toInt() ?? 0;
        final String empId = holidayData['employeeId'] ?? '';

        // Calculate remaining allowance
        final emp = controller.employees.firstWhereOrNull((e) => e.id == empId);
        if (emp != null) {
          final int allowance = emp.holidayAllowance;
          final int used = _calculateUsedHolidays(emp);
          final int remaining = allowance - used;

          if (requestedDays > remaining) {
            AppSnackbar().show(
              title: 'Limit Exceeded',
              message:
                  'This request ($requestedDays days) exceeds the remaining allowance ($remaining days).',
              type: SnackType.error,
            );
            return;
          }
        }
      }

      await docRef.update({'status': status});
      AppSnackbar().show(
        title: status == 'approved' ? 'Approved' : 'Rejected',
        message: 'Holiday request has been $status.',
        type: status == 'approved' ? SnackType.success : SnackType.warning,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to update request: $e',
        type: SnackType.error,
      );
    }
  }

  Widget _buildRequestInfo(
    String label,
    String value,
    ThemeConfig theme, {
    bool isBold = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: outfitRegular(fontSize: 11, color: theme.MsecondaryText),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: isBold
              ? outfitBold(fontSize: 13, color: theme.MprimaryText)
              : outfitMedium(fontSize: 13, color: theme.MprimaryText),
        ),
      ],
    );
  }

  Widget _buildInfoRow(IconData icon, String text, ThemeConfig theme) {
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

  Widget _buildHolidayCard(
    String title,
    String value,
    Color bgLight,
    Color titleColor,
    Color borderColor,
    Color valueColor,
    ThemeConfig theme,
  ) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.isDarkMode ? bgLight.withOpacity(0.1) : bgLight,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: theme.isDarkMode ? bgLight.withOpacity(0.2) : borderColor,
          ),
        ),
        child: Column(
          children: [
            Text(
              title.toUpperCase(),
              style: outfitBold(
                fontSize: 10,
                color: theme.isDarkMode ? white : titleColor,
              ).copyWith(letterSpacing: 0.5),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              style: outfitBold(
                fontSize: 24,
                color: theme.isDarkMode ? white : valueColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatBox(
    IconData icon,
    String title,
    String value,
    Color iconColor,
    Color valueColor,
    ThemeConfig theme,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: theme.isDarkMode
            ? theme.MprimaryBackground
            : const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: theme.isDarkMode ? theme.MsecondaryText : iconColor,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  title,
                  style: outfitRegular(
                    fontSize: 11,
                    color: theme.MsecondaryText,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: outfitBold(
              fontSize: 18,
              color: theme.isDarkMode ? theme.MprimaryText : valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
