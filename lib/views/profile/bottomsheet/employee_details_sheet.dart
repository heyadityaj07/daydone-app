import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:day_done/model/past_employee_model.dart';
import 'package:intl/intl.dart';

class EmployeeDetailsSheet extends StatelessWidget {
  final PastEmployeeModel employee;
  const EmployeeDetailsSheet({super.key, required this.employee});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(32),
          topRight: Radius.circular(32),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          // Handle/Indicator
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: theme.MsecondaryText,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Employee Details',
                  style: outfitMedium(fontSize: 18, color: theme.MprimaryText),
                ),
                GestureDetector(
                  onTap: () => Get.back(),
                  child: Container(
                    height: 20,
                    width: 20,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: theme.isDarkMode ? Colors.white : Colors.black,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Icon(
                      Icons.close,
                      color: theme.isDarkMode ? Colors.black : Colors.white,
                      size: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildProfileCard(context),
                  const SizedBox(height: 24),
                  _buildSectionTitle('EMPLOYMENT DETAILS', context),
                  const SizedBox(height: 12),
                  _buildEmploymentDetails(context),
                  const SizedBox(height: 24),
                  _buildSectionTitle('WORK STATISTICS', context),
                  const SizedBox(height: 12),
                  _buildWorkStatistics(context),
                  const SizedBox(height: 32),
                  _buildCloseButton(context),
                  SizedBox(height: MediaQuery.of(context).padding.bottom + 50),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileCard(BuildContext context) {
    final theme = ThemeConfig(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: theme.isDarkMode
              ? [const Color(0xFF162A4D), const Color(0xFF0A111F)]
              : [const Color(0xFFECF6FF), Colors.white],
          stops: const [0.1, 1.0],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            employee.fullName,
            style: outfitBold(fontSize: 18, color: theme.MprimaryText),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(Icons.mail_outline, size: 18, color: theme.MsecondaryText),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  employee.email.isEmpty ? 'N/A' : employee.email,
                  style: outfitRegular(
                    fontSize: 14,
                    color: theme.MsecondaryText,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: theme.isDarkMode
                      ? const Color(0xFF271616)
                      : const Color(0xFFf8eaec),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'Inactive',
                  style: outfitRegular(fontSize: 12, color: errorRed),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.phone_outlined, size: 18, color: textGray),
              const SizedBox(width: 12),
              Text(
                employee.phoneNumber.isEmpty ? 'N/A' : employee.phoneNumber,
                style: outfitRegular(fontSize: 14, color: textGray),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title, BuildContext context) {
    final theme = ThemeConfig(context);
    return Text(
      title,
      style: outfitMedium(
        fontSize: 12,
        color: theme.MsecondaryText,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildEmploymentDetails(BuildContext context) {
    final theme = ThemeConfig(context);
    String joinedDate = 'N/A';
    if (employee.joinedAt != null) {
      joinedDate = DateFormat('dd MMM yyyy').format(employee.joinedAt!);
    }

    String removedDate = 'N/A';
    if (employee.removedAt != null) {
      removedDate = DateFormat('dd MMM yyyy').format(employee.removedAt!);
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        children: [
          _buildInfoRow('Role:', employee.role.capitalizeFirst ?? 'Employee', context),
          const SizedBox(height: 12),
          _buildInfoRow('Joined:', joinedDate, context),
          const SizedBox(height: 12),
          _buildInfoRow('Removed:', removedDate, context),
          const SizedBox(height: 12),
          _buildInfoRow('Duration:', employee.duration, context),
          const SizedBox(height: 12),
          _buildInfoRow(
            'Removed By:',
            employee.removedByName.isEmpty ? 'N/A' : employee.removedByName,
            context,
          ),
        ],
      ),
    );
  }

  Widget _buildWorkStatistics(BuildContext context) {
    final theme = ThemeConfig(context);
    final bool hasCustomerAccess =
        employee.metadata?['originalData']?['customerAccess'] ?? false;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        children: [
          _buildInfoRow('Jobs Assigned:', '${employee.jobsAssigned}', context),
          const SizedBox(height: 12),
          _buildInfoRow(
            'Customer Access:',
            hasCustomerAccess ? 'Yes' : 'No',
            context,
          ),
          const SizedBox(height: 12),
          _buildInfoRow(
            'Holiday Allowance:',
            '${employee.holidayAllowance}',
            context,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, BuildContext context) {
    final theme = ThemeConfig(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
        ),
        Text(
          value,
          style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
        ),
      ],
    );
  }

  Widget _buildCloseButton(BuildContext context) {
    final theme = ThemeConfig(context);
    return GestureDetector(
      onTap: () => Get.back(),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: theme.isDarkMode ? darkSecondaryBackground : accent4,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          child: Text(
            'Close',
            style: outfitMedium(fontSize: 16, color: primary),
          ),
        ),
      ),
    );
  }
}
