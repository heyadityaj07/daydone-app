import 'package:day_done/widgets/motion.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/model/employee_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/views/user-employee/bottomsheet/delete_employee_sheet.dart';
import 'package:day_done/views/user-employee/bottomsheet/edit_employee_screen.dart';
import 'package:day_done/views/user-employee/dialog/employee_details_dialog.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../configure/color.dart';
import '../../../configure/frontfamily.dart';
import '../../../controller/employees_side/employees_controller.dart';

class EmployeesView extends GetView<EmployeesController> {
  const EmployeesView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Column(
      children: revealAll([
        // ─── Search Bar ─────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: TextField(
            controller: controller.searchController,
            style: outfitTextStyle(fontSize: 14, color: theme.MprimaryText),
            decoration: InputDecoration(
              hintText: 'Search by name or email',
              hintStyle: outfitTextStyle(
                fontSize: 14,
                color: theme.MsecondaryText,
              ),
              prefixIcon: Icon(Icons.search, color: theme.MsecondaryText),
              filled: true,
              fillColor: theme.McardBackground,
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
                borderSide: const BorderSide(color: primary, width: 2),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // ─── Filter Tabs ────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Obx(
            () => Row(
              children: [
                _filterButton('All', 'All', context),
                const SizedBox(width: 8),
                _filterButton('Accepted', 'Accepted', context),
                const SizedBox(width: 8),
                _filterButton('Pending', 'Pending', context),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // ─── Employee List ──────────────────────────────────────────────
        Expanded(
          child: Obx(() {
            if (controller.isLoading.value) {
              return const Center(
                child: CircularProgressIndicator(color: primary),
              );
            }
            if (controller.filteredEmployees.isEmpty) {
              return Center(
                child: Text(
                  'No employees found',
                  style: outfitTextStyle(fontSize: 16, color: textGray),
                ),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: controller.filteredEmployees.length,
              itemBuilder: (context, index) {
                final employee = controller.filteredEmployees[index];
                return _employeeCard(context, employee);
              },
            );
          }),
        ),
      ]),
    );
  }

  // ─── Filter Button ─────────────────────────────────────────────────────────
  Widget _filterButton(String label, String filterValue, BuildContext context) {
    final theme = ThemeConfig(context);
    return Expanded(
      child: GestureDetector(
        onTap: () => controller.setFilter(filterValue),
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: controller.selectedFilter.value == filterValue
                ? primary
                : theme.McardBackground,
            border: Border.all(
              color: controller.selectedFilter.value == filterValue
                  ? primary
                  : theme.MsecondaryText,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              label,
              style: outfitMedium(
                fontSize: 13,
                color: controller.selectedFilter.value == filterValue
                    ? Colors.white
                    : theme.MsecondaryText,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─── Employee Card ─────────────────────────────────────────────────────────
  Widget _employeeCard(BuildContext context, Employee employee) {
    final theme = ThemeConfig(context);
    final upcomingHoliday = employee.isPending
        ? null
        : controller.getUpcomingHoliday(employee.id);

    debugPrint(
      "DEBUG [EmployeesView]: Rendering card for ${employee.fullName} (Current Role in AppPreferences: ${AppPreferences.getRole()})",
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Header: Avatar + Name + Status badge ──────────────────────
          Row(
            children: [
              // Avatar
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    employee.initials,
                    style: outfitBold(fontSize: 14, color: primary),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Name + email
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            employee.fullName,
                            style: outfitMedium(
                              fontSize: 15,
                              color: theme.MprimaryText,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (employee.role == 'manager') ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3E8FF), // purple-50
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Manager',
                              style: outfitMedium(
                                fontSize: 10,
                                color: const Color(0xFF7E22CE),
                              ), // purple-700
                            ),
                          ),
                        ],
                      ],
                    ),
                    Text(
                      employee.email,
                      style: outfitRegular(
                        fontSize: 12,
                        color: theme.MsecondaryText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              // Status badge
              _statusBadge(employee, context),
            ],
          ),
          const SizedBox(height: 12),

          // ── Pending invite banner ─────────────────────────────────────
          if (employee.isPending) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF3C7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.mail_outline,
                    size: 16,
                    color: Color(0xFFB45309),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Invitation sent',
                      style: outfitMedium(
                        fontSize: 12,
                        color: const Color(0xFFB45309),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => controller.resendInvite(employee),
                    child: Text(
                      'Resend',
                      style: outfitMedium(
                        fontSize: 12,
                        color: const Color(0xFFB45309),
                      ).copyWith(decoration: TextDecoration.underline),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],

          // ── Stats rows (accepted employees only) ──────────────────────
          if (!employee.isPending) ...[
            _statRow(
              theme: theme,
              icon: Icons.business_center_outlined,
              label: 'Jobs Assigned',
              value: '${employee.jobsAssigned}',
            ),
            const SizedBox(height: 6),
            _statRow(
              theme: theme,
              icon: Icons.person_outline,
              label: 'Customer Access',
              value: employee.hasCustomerAccess ? 'Yes' : 'No',
              valueColor: employee.hasCustomerAccess
                  ? const Color(0xFF16A34A)
                  : const Color(0xFFDC2626),
            ),
            const SizedBox(height: 6),
            _statRow(
              theme: theme,
              icon: Icons.assignment_ind_outlined,
              label: 'Jobs Assignable',
              value: employee.assignable ? 'Yes' : 'No',
              valueColor: employee.assignable
                  ? const Color(0xFF16A34A)
                  : const Color(0xFFDC2626),
            ),
            const SizedBox(height: 6),
            _statRow(
              theme: theme,
              icon: Icons.beach_access_outlined,
              label: 'Holiday Allowance',
              value: '${employee.holidayAllowance} days',
            ),

            // Upcoming holiday tag
            if (upcomingHoliday != null) ...[
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFBFDBFE)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_today,
                      size: 14,
                      color: Color(0xFF1D4ED8),
                    ),
                    const SizedBox(width: 8),

                    Text(
                      'Upcoming Holiday: ${_formatDate(upcomingHoliday['startDate'] as DateTime?)}',
                      style: outfitMedium(
                        fontSize: 12,
                        color: const Color(0xFF1D4ED8),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 12),
          ],

          // ── Action buttons ────────────────────────────────────────────
          if (!employee.isPending && AppPreferences.getRole() == 'owner') ...[
            GestureDetector(
              onTap: () => controller.toggleRole(employee),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: employee.role == 'manager'
                      ? (theme.isDarkMode
                            ? darkSecondaryBackground
                            : const Color(0xFFF9FAFB))
                      : const Color(0xFFF3E8FF), // Light purple
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Center(
                  child: Text(
                    employee.role == 'manager'
                        ? 'Demote to Employee'
                        : 'Promote to Manager',
                    style: outfitMedium(
                      fontSize: 13,
                      color: employee.role == 'manager'
                          ? theme.MprimaryText
                          : const Color(0xFF7E22CE), // Purple
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),

          Row(
            children: [
              // Details button (hidden for pending)
              if (!employee.isPending)
                Expanded(
                  child: GestureDetector(
                    onTap: () =>
                        Get.dialog(EmployeeDetailsDialog(employee: employee)),
                    child: Container(
                      height: 38,
                      decoration: BoxDecoration(
                        color: theme.isDarkMode
                            ? darkSecondaryBackground
                            : accent4,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Text(
                          'View Details',
                          style: outfitMedium(
                            fontSize: 13,
                            color: primaryTheme,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (!employee.isPending) const SizedBox(width: 10),
              // Edit button (hidden for pending)
              if (!employee.isPending)
                _iconButton(
                  context: context,
                  iconPath: 'assets/images/edit_profile.png',
                  iconColor: primaryTheme,
                  onTap: () => Get.bottomSheet(
                    EditEmployeeScreen(employee: employee),
                    isScrollControlled: true,
                  ),
                ),
              if (!employee.isPending) const SizedBox(width: 8),
              // Delete / cancel invite button
              Opacity(
                opacity:
                    (AppPreferences.getRole() == 'manager' &&
                        AppPreferences.getEmail() == employee.email)
                    ? 0.5
                    : 1.0,
                child: _iconButton(
                  context: context,
                  iconPath: 'assets/images/Clip_path.png',
                  iconColor: errorRed,
                  onTap:
                      (AppPreferences.getRole() == 'manager' &&
                          AppPreferences.getEmail() == employee.email)
                      ? () {}
                      : () => Get.bottomSheet(
                          DeleteEmployeeSheet(employee: employee),
                          isScrollControlled: true,
                        ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Helpers ───────────────────────────────────────────────────────────────

  Widget _statRow({
    required ThemeConfig theme,
    required IconData icon,
    required String label,
    required String value,
    Color? valueColor,
  }) {
    return Row(
      children: [
        Icon(icon, size: 15, color: primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
          ),
        ),
        Text(
          value,
          style: outfitMedium(
            fontSize: 12,
            color: valueColor ?? theme.MprimaryText,
          ),
        ),
      ],
    );
  }

  Widget _iconButton({
    required BuildContext context,
    required String iconPath,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    final theme = ThemeConfig(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: theme.isDarkMode ? darkSecondaryBackground : accent4,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Center(
          child: Image.asset(iconPath, width: 18, height: 18, color: iconColor),
        ),
      ),
    );
  }

  Widget _statusBadge(Employee employee, BuildContext context) {
    Color fg;
    Color bg;
    String label;

    if (employee.isPending) {
      fg = const Color(0xFFB45309);
      bg = const Color(0xFFFEF3C7);
      label = 'Pending';
    } else if (employee.status == 'Active') {
      fg = const Color(0xFF16A34A);
      bg = const Color(0xFFDCFCE7);
      label = 'Active';
    } else {
      fg = textGray;
      bg = bgLight;
      label = employee.status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label, style: outfitMedium(fontSize: 11, color: fg)),
    );
  }

  String _formatDate(DateTime? date) {
    if (date == null) return '—';
    return DateFormat('dd MMM yyyy').format(date);
  }
}
