import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/employees_side/employee_profile_controller.dart';
import 'package:day_done/controller/owner/customer/customerscontroller.dart';
import 'package:day_done/model/customer_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../configure/color.dart';

class CustomersScreen extends GetView<CustomersController> {
  const CustomersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<CustomersController>()) {
      Get.put(CustomersController());
    }
    // Inject EmployeeProfileController if not present
    if (!Get.isRegistered<EmployeeProfileController>()) {
      Get.put(EmployeeProfileController());
    }

    final profileController = Get.find<EmployeeProfileController>();
    final theme = ThemeConfig(context);

    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      body: SafeArea(
        child: Obx(() {
          // Check for permission
          if (!profileController.customerAccess.value) {
            return _buildAccessDenied(theme);
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              _buildHeader(context, theme),

              // Search Bar
              _buildSearchBar(theme),

              const SizedBox(height: 8),

              // List
              Expanded(
                child: Obx(() {
                  if (controller.isLoading.value) {
                    return const Center(
                      child: CircularProgressIndicator(color: primaryTheme),
                    );
                  }

                  final customers = controller.filteredCustomers;
                  if (customers.isEmpty) {
                    return _buildEmptyState(theme);
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                    itemCount: customers.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 12),
                    itemBuilder: (context, index) {
                      return _buildCustomerCard(customers[index], theme);
                    },
                  );
                }),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildAccessDenied(ThemeConfig theme) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.shield_outlined,
              size: 80,
              color: Colors.red.withValues(alpha: 0.4),
            ),
            const SizedBox(height: 24),
            Text(
              "Access Denied",
              style: outfitBold(fontSize: 24, color: theme.MprimaryText),
            ),
            const SizedBox(height: 12),
            Text(
              "You do not have permission to view customer data.",
              style: outfitRegular(fontSize: 15, color: theme.MsecondaryText),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(ThemeConfig theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.person_search_outlined,
            size: 64,
            color: theme.MsecondaryText.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            "No Customers Found",
            style: outfitMedium(fontSize: 18, color: theme.MsecondaryText),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ThemeConfig theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Customers',
            style: outfitBold(fontSize: 32, color: theme.MprimaryText),
          ),
          const SizedBox(height: 4),
          Text(
            'Look out the customer data.',
            style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(ThemeConfig theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        controller: controller.searchController,
        style: outfitTextStyle(fontSize: 14, color: theme.MprimaryText),
        decoration: InputDecoration(
          hintText: 'search by name or email...',
          hintStyle: outfitTextStyle(fontSize: 14, color: theme.MsecondaryText),
          prefixIcon: Icon(Icons.search, color: theme.MsecondaryText, size: 22),
          filled: true,
          fillColor: theme.McardBackground,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide(color: theme.MstrokeColor),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide(color: theme.MstrokeColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: const BorderSide(color: primaryTheme, width: 2),
          ),
        ),
      ),
    );
  }

  Widget _buildCustomerCard(Customer customer, ThemeConfig theme) {
    String initials = customer.name.isNotEmpty
        ? customer.name
              .trim()
              .split(' ')
              .where((w) => w.isNotEmpty)
              .map((e) => e[0])
              .take(2)
              .join()
              .toUpperCase()
        : '??';

    return Container(
      decoration: BoxDecoration(
        color: theme.McardBackground,
        border: Border.all(color: theme.MstrokeColor),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: primaryTheme.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    initials,
                    style: outfitBold(fontSize: 18, color: primaryTheme),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        customer.name,
                        style: outfitBold(
                          fontSize: 16,
                          color: theme.MprimaryText,
                        ),
                      ),
                      if (customer.email.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(
                              Icons.mail_outline,
                              size: 14,
                              color: theme.MsecondaryText,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                customer.email,
                                style: outfitRegular(
                                  fontSize: 13,
                                  color: theme.MsecondaryText,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (controller.hasActiveMaintenanceReminder(customer))
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: _maintenanceReminderBadge(customer, theme),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                _statItem('Total Jobs', customer.totalJobs.toString(), theme),
                const SizedBox(width: 8),
                _statItem(
                  'Completed',
                  customer.completedJobs.toString(),
                  theme,
                  color: Colors.green,
                ),
                const SizedBox(width: 8),
                _statItem(
                  'Upcoming',
                  customer.upcomingJobs.toString(),
                  theme,
                  color: Colors.blue,
                ),
              ],
            ),
            const SizedBox(height: 14),
            InkWell(
              onTap: () => controller.viewDetails(customer),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 40,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: theme.isDarkMode ? darkSecondaryBackground : accent4,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Center(
                  child: Text(
                    'View Details',
                    style: outfitMedium(fontSize: 15, color: primary),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Widget _buildJobHistoryItem(JobHistoryItem job, ThemeConfig theme) {
  //   return Padding(
  //     padding: const EdgeInsets.only(bottom: 20),
  //     child: Column(
  //       crossAxisAlignment: CrossAxisAlignment.start,
  //       children: [
  //         Row(
  //           mainAxisAlignment: MainAxisAlignment.spaceBetween,
  //           crossAxisAlignment: CrossAxisAlignment.start,
  //           children: [
  //             Expanded(
  //               child: Column(
  //                 crossAxisAlignment: CrossAxisAlignment.start,
  //                 children: [
  //                   Text(
  //                     job.title,
  //                     style: outfitBold(
  //                       fontSize: 15,
  //                       color: theme.MprimaryText,
  //                     ),
  //                   ),
  //                 ],
  //               ),
  //             ),
  //             Container(
  //               padding: const EdgeInsets.symmetric(
  //                 horizontal: 10,
  //                 vertical: 4,
  //               ),
  //               decoration: BoxDecoration(
  //                 color: _getStatusColor(job.status).withOpacity(0.1),
  //                 borderRadius: BorderRadius.circular(20),
  //               ),
  //               child: Text(
  //                 job.status.capitalizeFirst ?? job.status,
  //                 style: outfitMedium(
  //                   fontSize: 12,
  //                   color: _getStatusColor(job.status),
  //                 ),
  //               ),
  //             ),
  //           ],
  //         ),
  //       ],
  //     ),
  //   );
  // }

  // Color _getStatusColor(String status) {
  //   switch (status.toLowerCase()) {
  //     case 'completed':
  //       return Colors.green;
  //     case 'scheduled':
  //     case 'upcoming':
  //       return Colors.blue;
  //     case 'waiting':
  //       return Colors.orange;
  //     case 'cancelled':
  //       return Colors.red;
  //     default:
  //       return Colors.grey;
  //   }
  // }

  Widget _statItem(
    String label,
    String value,
    ThemeConfig theme, {
    Color? color,
  }) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: outfitBold(fontSize: 20, color: color ?? theme.MprimaryText),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: outfitRegular(fontSize: 11, color: theme.MsecondaryText),
          ),
        ],
      ),
    );
  }

  Widget _maintenanceReminderBadge(Customer customer, ThemeConfig theme) {
    final badgeBg = theme.isDarkMode
        ? const Color(0xFF1E293B)
        : const Color(0xFFEFF6FF);
    final badgeBorder = theme.isDarkMode
        ? const Color(0xFF3B82F6).withValues(alpha: 0.3)
        : const Color(0xFFDBEAFE);
    final badgeColor = theme.isDarkMode
        ? const Color(0xFF93C5FD)
        : const Color(0xFF2563EB);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: badgeBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: badgeBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.notifications_active_outlined,
            size: 14,
            color: badgeColor,
          ),
          const SizedBox(width: 6),
          Text(
            'Maintenance Reminders Active',
            style: outfitMedium(
              fontSize: 12,
              color: badgeColor,
            ),
          ),
        ],
      ),
    );
  }
}
