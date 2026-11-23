import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/phone_formatter.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/customer/customerscontroller.dart';
import 'package:day_done/controller/owner/job/add_site_visit_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

void showAddSiteVisitBottomSheet(BuildContext context) {
  final theme = ThemeConfig(context);
  final controller = Get.isRegistered<AddSiteVisitController>()
      ? Get.find<AddSiteVisitController>()
      : Get.put(AddSiteVisitController());
  controller.reset();
  final customersCtrl = Get.isRegistered<CustomersController>()
      ? Get.find<CustomersController>()
      : Get.put(CustomersController());
  controller.isOpenSlot.value = false;

  Get.bottomSheet(
    Container(
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: theme.MstrokeColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Icon(
                  Icons.circle_sharp,
                  color: Color(0xFF8200DB),
                  size: 24,
                ),
                const SizedBox(width: 10),
                Text(
                  'Add Site Visit',
                  style: outfitBold(fontSize: 20, color: theme.MprimaryText),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Get.back(),
                  icon: Icon(
                    Icons.close,
                    color: theme.MsecondaryText,
                    size: 20,
                  ),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 10),

            // Customer Selection
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Customer *',
                  style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
                ),
                const SizedBox(height: 8),
                Obx(
                  () => DropdownButtonFormField<String>(
                    initialValue:
                        controller.customerId.value.isEmpty &&
                            controller.showNewCustomerFields.value
                        ? 'new'
                        : (controller.customerId.value.isEmpty
                              ? null
                              : controller.customerId.value),
                    style: outfitRegular(
                      fontSize: 14,
                      color: theme.MprimaryText,
                    ),
                    dropdownColor: theme.McardBackground,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.person_outline, size: 20),
                      filled: true,
                      fillColor: theme.MsecondaryBackground,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide(color: theme.MstrokeColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide(color: theme.MstrokeColor),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                    ),
                    hint: const Text('Select a customer'),
                    items: [
                      ...customersCtrl.customers.map(
                        (c) =>
                            DropdownMenuItem(value: c.id, child: Text(c.name)),
                      ),
                      const DropdownMenuItem(
                        value: 'new',
                        child: Text(
                          '+ Add New Customer',
                          style: TextStyle(
                            color: Color(0xFF8200DB),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (val) => controller.onCustomerSelected(val),
                  ),
                ),
                const SizedBox(height: 16),

                // New Customer Fields (Animated)
                Obx(
                  () => controller.showNewCustomerFields.value
                      ? Column(
                          children: [
                            _buildSheetField(
                              'Customer Name *',
                              controller.nameController,
                              theme,
                            ),
                            const SizedBox(height: 10),
                            _buildSheetField(
                              'Email',
                              controller.emailController,
                              theme,
                              keyboardType: TextInputType.emailAddress,
                            ),
                            const SizedBox(height: 10),
                            _buildSheetField(
                              'Phone',
                              controller.phoneController,
                              theme,
                              keyboardType: TextInputType.phone,
                              inputFormatters: [UKPhoneFormatter()],
                            ),
                            const SizedBox(height: 10),
                            _buildSheetField(
                              'Address *',
                              controller.addressController,
                              theme,
                            ),
                            const SizedBox(height: 16),
                          ],
                        )
                      : (controller.customerId.value.isNotEmpty
                            ? Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                margin: const EdgeInsets.only(bottom: 16),
                                decoration: BoxDecoration(
                                  color: const Color(
                                    0xFF8200DB,
                                  ).withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(
                                      0xFF8200DB,
                                    ).withValues(alpha: 0.1),
                                  ),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      controller.nameController.text,
                                      style: outfitBold(
                                        fontSize: 14,
                                        color: theme.MprimaryText,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      controller.addressController.text,
                                      style: outfitRegular(
                                        fontSize: 12,
                                        color: theme.MsecondaryText,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : const SizedBox()),
                ),
              ],
            ),

            // Date & Time
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Date *',
                        style: outfitMedium(
                          fontSize: 14,
                          color: theme.MprimaryText,
                        ),
                      ),
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () async {
                          final now = DateTime.now();
                          final today = DateTime(now.year, now.month, now.day);
                          DateTime initial =
                              controller.scheduledDate.value != null
                              ? DateTime(
                                  controller.scheduledDate.value!.year,
                                  controller.scheduledDate.value!.month,
                                  controller.scheduledDate.value!.day,
                                )
                              : today;
                          DateTime firstDate = today;
                          if (initial.isBefore(firstDate)) {
                            firstDate = initial;
                          }
                          final date = await showDatePicker(
                            context: context,
                            initialDate: initial,
                            firstDate: firstDate,
                            lastDate: today.add(const Duration(days: 365 * 2)),
                            builder: (context, child) {
                              return Theme(
                                data: Theme.of(context).copyWith(
                                  colorScheme: theme.isDarkMode
                                      ? ColorScheme.dark(
                                          primary: const Color(0xFF8200DB),
                                          onPrimary: Colors.white,
                                          surface: theme.McardBackground,
                                          onSurface: theme.MprimaryText,
                                        )
                                      : ColorScheme.light(
                                          primary: const Color(0xFF8200DB),
                                          onPrimary: Colors.white,
                                          surface: Colors.white,
                                          onSurface: theme.MprimaryText,
                                        ),
                                ),
                                child: child!,
                              );
                            },
                          );
                          if (date != null) {
                            controller.scheduledDate.value = date;
                          }
                        },
                        child: Obx(
                          () => Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: theme.MsecondaryBackground,
                              border: Border.all(color: theme.MstrokeColor),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.calendar_today,
                                  size: 16,
                                  color: theme.MsecondaryText,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  controller.scheduledDate.value == null
                                      ? 'Select Date'
                                      : '${controller.scheduledDate.value!.day}/${controller.scheduledDate.value!.month}/${controller.scheduledDate.value!.year}',
                                  style: outfitRegular(
                                    fontSize: 14,
                                    color: theme.MprimaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Obx(
                        () => Text(
                          controller.noTimeRequired.value ? 'Time' : 'Time *',
                          style: outfitMedium(
                            fontSize: 14,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Obx(
                        () => GestureDetector(
                          onTap: controller.noTimeRequired.value
                              ? null
                              : () async {
                                  final time = await showTimePicker(
                                    context: context,
                                    initialTime:
                                        controller.scheduledTime.value ??
                                        TimeOfDay.now(),
                                    builder: (context, child) {
                                      final colorScheme = theme.isDarkMode
                                          ? ColorScheme.dark(
                                              primary: const Color(0xFF8200DB),
                                              onPrimary: Colors.white,
                                              secondary: const Color(
                                                0xFF8200DB,
                                              ),
                                              onSecondary: Colors.white,
                                              surface: theme.McardBackground,
                                              onSurface: theme.MprimaryText,
                                            )
                                          : ColorScheme.light(
                                              primary: const Color(0xFF8200DB),
                                              onPrimary: Colors.white,
                                              secondary: const Color(
                                                0xFF8200DB,
                                              ),
                                              onSecondary: Colors.white,
                                              surface: Colors.white,
                                              onSurface: theme.MprimaryText,
                                            );

                                      return Theme(
                                        data: Theme.of(context).copyWith(
                                          colorScheme: colorScheme,
                                          textButtonTheme: TextButtonThemeData(
                                            style: TextButton.styleFrom(
                                              foregroundColor: const Color(
                                                0xFF8200DB,
                                              ),
                                            ),
                                          ),
                                          dialogTheme: DialogThemeData(
                                            backgroundColor:
                                                theme.McardBackground,
                                          ),
                                          timePickerTheme: TimePickerThemeData(
                                            backgroundColor:
                                                theme.McardBackground,
                                            dayPeriodColor:
                                                WidgetStateColor.resolveWith((
                                                  states,
                                                ) {
                                                  if (states.contains(
                                                    WidgetState.selected,
                                                  )) {
                                                    return const Color(
                                                      0xFF8200DB,
                                                    );
                                                  }
                                                  return Colors.transparent;
                                                }),
                                            dayPeriodTextColor:
                                                WidgetStateColor.resolveWith((
                                                  states,
                                                ) {
                                                  if (states.contains(
                                                    WidgetState.selected,
                                                  )) {
                                                    return Colors.white;
                                                  }
                                                  return theme.MprimaryText;
                                                }),
                                            dayPeriodBorderSide:
                                                const BorderSide(
                                                  color: Color(0xFF8200DB),
                                                ),
                                          ),
                                        ),
                                        child: child!,
                                      );
                                    },
                                  );
                                  if (time != null) {
                                    controller.scheduledTime.value = time;
                                  }
                                },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: controller.noTimeRequired.value
                                  ? theme.MstrokeColor.withValues(alpha: 0.1)
                                  : theme.MsecondaryBackground,
                              border: Border.all(color: theme.MstrokeColor),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.access_time,
                                  size: 16,
                                  color: theme.MsecondaryText,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  controller.noTimeRequired.value
                                      ? 'N/A'
                                      : (controller.scheduledTime.value == null
                                            ? 'Select Time'
                                            : controller.scheduledTime.value!
                                                  .format(context)),
                                  style: outfitRegular(
                                    fontSize: 14,
                                    color: controller.noTimeRequired.value
                                        ? theme.MsecondaryText
                                        : theme.MprimaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Obx(
              () => Row(
                children: [
                  Checkbox(
                    value: controller.noTimeRequired.value,
                    onChanged: (val) =>
                        controller.noTimeRequired.value = val ?? false,
                    activeColor: const Color(0xFF8200DB),
                  ),
                  Text(
                    'No time required',
                    style: outfitRegular(
                      fontSize: 13,
                      color: theme.MsecondaryText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Notes
            Text(
              'Customer Notes',
              style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
            ),
            const SizedBox(height: 8),
            _buildSheetField(
              'Notes from customer about requirements...',
              controller.customerNotesController,
              theme,
              maxLines: 3,
            ),
            const SizedBox(height: 16),

            Text(
              'Internal Notes',
              style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
            ),
            const SizedBox(height: 8),
            _buildSheetField(
              'Notes for team members (e.g. gate codes, specific operational details)...',
              controller.siteVisitNotesController,
              theme,
              maxLines: 3,
            ),
            const SizedBox(height: 24),

            // Action Buttons
            Obx(
              () => Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                        side: BorderSide(color: theme.MstrokeColor),
                      ),
                      onPressed: () => Get.back(),
                      child: Text(
                        'Cancel',
                        style: outfitMedium(
                          fontSize: 15,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF8200DB),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                        elevation: 0,
                      ),
                      onPressed: controller.isLoading.value
                          ? null
                          : () => controller.submit(),
                      child: controller.isLoading.value
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              'Add Site Visit',
                              style: outfitBold(
                                fontSize: 15,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 60),
          ],
        ),
      ),
    ),
    isScrollControlled: true,
  );
}

Widget _buildSheetField(
  String hint,
  TextEditingController ctrl,
  ThemeConfig theme, {
  TextInputType keyboardType = TextInputType.text,
  int maxLines = 1,
  List<TextInputFormatter>? inputFormatters,
}) {
  return TextField(
    controller: ctrl,
    keyboardType: keyboardType,
    maxLines: maxLines,
    inputFormatters: inputFormatters,
    style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
    decoration: InputDecoration(
      hintText: hint,
      hintStyle: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
      filled: true,
      fillColor: theme.MsecondaryBackground,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: theme.MstrokeColor),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: theme.MstrokeColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: Color(0xFF8200DB)),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
  );
}
