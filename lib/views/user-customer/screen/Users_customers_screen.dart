import 'package:day_done/widgets/motion.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/customer/edit_customer_controller.dart';
import 'package:day_done/controller/owner/settings/timesheet_controller.dart';
import 'package:day_done/model/customer_model.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/views/user-customer/bottomsheet/add_new_customer.dart';
import 'package:day_done/views/user-customer/bottomsheet/delete_customer_details.dart';
import 'package:day_done/views/user-customer/bottomsheet/edit_customer.dart';
import 'package:day_done/views/user-customer/screen/timesheets_screen.dart';
import 'package:day_done/views/user-employee/bottomsheet/add_employee_screen.dart';
import 'package:day_done/views/user-employee/screen/employees_screen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../configure/color.dart';
import '../../../configure/frontfamily.dart';
import '../../../controller/employees_side/employees_controller.dart';
import '../../../controller/owner/customer/add_customer_controller.dart';
import '../../../controller/owner/customer/customerscontroller.dart';

class UsersCustomersScreen extends GetView<CustomersController> {
  const UsersCustomersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<CustomersController>()) {
      Get.put(CustomersController());
    }
    final theme = ThemeConfig(context);
    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      body: SafeArea(
        child: Column(
          children: revealAll([
            // Header with Dropdown
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Obx(
                    () => DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: controller.activeTab.value,
                        icon: Icon(
                          Icons.keyboard_arrow_down,
                          color: theme.MsecondaryText,
                        ),
                        items: ['Customers', 'Employees', 'Timesheets']
                            .map(
                              (String value) => DropdownMenuItem<String>(
                                value: value,
                                child: Text(
                                  value,
                                  style: outfitRegular(
                                    fontSize: 14,
                                    color: theme.MprimaryText,
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                        onChanged: (newValue) {
                          if (newValue != null) {
                            controller.activeTab.value = newValue;
                          }
                        },
                      ),
                    ),
                  ),
                  Obx(() {
                    final view = controller.activeTab.value;
                    // Hide + button for Timesheets view
                    if (view == 'Timesheets') return const SizedBox.shrink();

                    final isCustomerView = view == 'Customers';
                    return Container(
                      decoration: BoxDecoration(
                        color: theme.McardBackground,
                        shape: BoxShape.rectangle,
                        border: Border.all(color: theme.MstrokeColor),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: IconButton(
                        onPressed: () {
                          if (isCustomerView) {
                            if (!Get.isRegistered<AddCustomerController>()) {
                              Get.put(AddCustomerController());
                            }
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (BuildContext context) =>
                                  FractionallySizedBox(
                                    heightFactor: 0.8,
                                    child: const AddNewCustomerDialog(),
                                  ),
                            );
                          } else {
                            // Employee Add Logic
                            final empCtrl =
                                Get.isRegistered<EmployeesController>()
                                ? Get.find<EmployeesController>()
                                : Get.put(EmployeesController());

                            if (empCtrl.canAddMore) {
                              Get.bottomSheet(
                                AddEmployeeScreen(),
                                isScrollControlled: true,
                              );
                            } else {
                              AppSnackbar().show(
                                title: 'Limit Reached',
                                message:
                                    'Employee limit reached (${empCtrl.employeeLimit.value}). Please upgrade your plan.',
                                type: SnackType.error,
                              );
                            }
                          }
                        },
                        icon: Icon(Icons.add, color: theme.MprimaryText),
                      ),
                    );
                  }),
                ],
              ),
            ),

            // Content Body
            Expanded(
              child: Obx(() {
                final view = controller.activeTab.value;
                if (view == 'Customers') {
                  return _buildCustomersContent(context);
                } else if (view == 'Timesheets') {
                  if (!Get.isRegistered<TimesheetController>()) {
                    Get.put(TimesheetController());
                  }
                  return const TimesheetsView();
                } else {
                  // Employees
                  if (!Get.isRegistered<EmployeesController>()) {
                    Get.put(EmployeesController());
                  }
                  return EmployeesView();
                }
              }),
            ),
          ], keepTail: 1),
        ),
      ),
    );
  }

  Widget _buildCustomersContent(BuildContext context) {
    final theme = ThemeConfig(context);
    return Column(
      children: revealAll([
        // Search Bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: TextField(
            controller: controller.searchController,
            style: outfitTextStyle(fontSize: 14, color: theme.MprimaryText),
            decoration: InputDecoration(
              hintText: 'Search by name, email or phone',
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
                borderSide: const BorderSide(color: primaryTheme, width: 2),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Filter Buttons
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Row(
            children: [
              Expanded(child: _filterButton('All', context)),
              const SizedBox(width: 8),
              Expanded(child: _filterButton('Active', context)),
              const SizedBox(width: 8),
              Expanded(child: _filterButton('Archived', context)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Customer List
        Expanded(
          child: Obx(
            () => controller.isLoading.value
                ? Center(child: CircularProgressIndicator(color: primaryTheme))
                : controller.filteredCustomers.isEmpty
                ? const EmptyState(
                    icon: Icons.people_outline_rounded,
                    message: 'No customers found',
                  )
                : ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: controller.filteredCustomers.length,
                    itemBuilder: (context, index) {
                      final customer = controller.filteredCustomers[index];
                      return revealListItem(
                        index,
                        _customerCard(context, customer),
                      );
                    },
                  ),
          ),
        ),
      ], keepTail: 1),
    );
  }

  Widget _filterButton(String label, BuildContext context) {
    final theme = ThemeConfig(context);
    return Obx(
      () => GestureDetector(
        onTap: () => controller.setFilter(label),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          height: 34,

          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: controller.selectedFilter.value == label
                ? primary
                : theme.McardBackground,
            border: Border.all(
              color: controller.selectedFilter.value == label
                  ? primary
                  : theme.MsecondaryText,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(
              label,
              style: outfitMedium(
                fontSize: 14,
                color: controller.selectedFilter.value == label
                    ? white
                    : theme.MsecondaryText,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _customerCard(BuildContext context, Customer customer) {
    final theme = ThemeConfig(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
        boxShadow: [
          if (!theme.isDarkMode)
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: Column(
        spacing: 8,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Status Badge and Name Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                customer.name,
                style: outfitMedium(fontSize: 16, color: theme.MprimaryText),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              _statusBadge(customer.status),
            ],
          ),
          // Email and Phone
          if (customer.email.isNotEmpty)
            Text(
              customer.email,
              style: outfitTextStyle(fontSize: 12, color: theme.MsecondaryText),
            ),
          if (customer.phone.isNotEmpty)
            Row(
              children: [
                Image.asset('assets/images/phone.png', width: 16, height: 16),
                const SizedBox(width: 4),
                Text(
                  customer.phone,
                  style: outfitTextStyle(
                    fontSize: 12,
                    color: theme.MsecondaryText,
                  ),
                ),
              ],
            ),
          Row(
            children: [
              Image.asset('assets/images/location.png', width: 16, height: 16),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  customer.location.isNotEmpty
                      ? customer.location
                      : "No address set",
                  style: outfitTextStyle(
                    fontSize: 12,
                    color: theme.MsecondaryText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),

          // Maintenance Reminder Badge
          if (controller.hasActiveMaintenanceReminder(customer))
            _maintenanceReminderBadge(context, customer),

          Divider(
            color: theme.MstrokeColor,
            height: 1,
            thickness: 1,
          ),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                "Active Jobs",
                style: outfitTextStyle(
                  fontSize: 12,
                  color: theme.MsecondaryText,
                ),
              ),
              Text(
                '${customer.activeJobs}',
                style: outfitBold(fontSize: 16, color: theme.MprimaryText),
              ),
            ],
          ),
          // Action Row
          Row(
            spacing: 12,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Pressable(
                  onTap: () => controller.viewDetails(customer),
                  child: Container(
                    height: 40,
                    decoration: BoxDecoration(
                      color: theme.isDarkMode
                          ? darkSecondaryBackground
                          : accent4,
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
              ),
              Row(
                spacing: 12,
                children: [
                  GestureDetector(
                    onTap: () {
                      // Delete existing controller to ensure fresh state for each customer
                      if (Get.isRegistered<EditCustomerController>()) {
                        Get.delete<EditCustomerController>();
                      }
                      Get.put(EditCustomerController(customer: customer));

                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (BuildContext context) => FractionallySizedBox(
                          heightFactor: 0.8,
                          child: EditCustomerDialog(
                            customer: customer,
                            isnavigation: false,
                          ),
                        ),
                      );
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: theme.isDarkMode
                            ? darkSecondaryBackground
                            : accent4,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Image.asset(
                          "assets/images/edit_profile.png",
                          height: 24,
                          width: 24,
                        ),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      if (customer.status == 'Archived') {
                        controller.unarchiveCustomer(customer);
                      } else {
                        controller.archiveCustomer(customer);
                      }
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: theme.isDarkMode
                            ? darkSecondaryBackground
                            : accent4,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Icon(
                        customer.status == 'Archived'
                            ? Icons.unarchive_outlined
                            : Icons.archive_outlined,
                        color: colorPrimary,
                        size: 20,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: Colors.transparent,
                        builder: (BuildContext context) =>
                            DeleteCustomerDialog(customer: customer),
                      );
                    },
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: theme.isDarkMode
                            ? darkSecondaryBackground
                            : accent4,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Image.asset(
                          "assets/images/Clip_path.png",
                          height: 24,
                          width: 24,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(String status) {
    Color badgeColor;
    switch (status) {
      case 'Active':
        badgeColor = statusActive;
        break;
      case 'Archived':
        badgeColor = colorPrimary;
        break;
      default:
        badgeColor = textGray;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(status, style: outfitMedium(fontSize: 10, color: badgeColor)),
    );
  }

  Widget _maintenanceReminderBadge(BuildContext context, Customer customer) {
    final theme = ThemeConfig(context);
    final badgeBg = theme.isDarkMode
        ? const Color(0xFF1E293B)
        : const Color(0xFFEFF6FF);
    final badgeBorder = theme.isDarkMode
        ? const Color(0xFF3B82F6).withValues(alpha: 0.3)
        : const Color(0xFFDBEAFE);
    final badgeColor = theme.isDarkMode
        ? const Color(0xFF93C5FD)
        : const Color(0xFF2563EB);

    return InkWell(
      onTap: () {
        Get.toNamed(
          Routes.customerMaintenance,
          arguments: {'customer': customer},
        );
      },
      borderRadius: BorderRadius.circular(20),
      child: Container(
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
      ),
    );
  }
}
