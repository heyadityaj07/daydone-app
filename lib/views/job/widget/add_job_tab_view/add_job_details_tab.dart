import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/AddJobController.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/views/job/widget/select_customer_dialog.dart';
import 'package:day_done/widget/check_box.dart';
import 'package:day_done/widget/custom_button.dart';
import 'package:day_done/widget/custom_dropdown.dart';
import 'package:day_done/widget/custom_textform_field.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class AddJobDetailsTab extends GetView<AddJobController> {
  const AddJobDetailsTab({super.key});

  Widget _buildSectionLabel(String text, ThemeConfig theme) {
    return Text(
      text,
      style: AppStyle.tx14W4001111.copyWith(
        color: theme.MprimaryText,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  String _mapEndConditionToUI(String backendValue) {
    switch (backendValue.toLowerCase()) {
      case 'on_date':
      case 'specific date':
      case 'specific_date':
      case 'date':
        return "On specific date";
      case 'after a number of times':
      case 'after':
      case 'times':
      case 'after_times':
      case 'number_of_times':
        return "After a number of times";
      case 'never':
      default:
        return "Never";
    }
  }

  void _showEmployeePicker(BuildContext context, ThemeConfig theme) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.55,
        minChildSize: 0.3,
        maxChildSize: 0.9,
        expand: false,
        builder: (_, scrollController) => Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: theme.MstrokeColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                "Assign Team Members",
                style: AppStyle.tx16W500White.copyWith(
                  color: theme.MprimaryText,
                ),
              ),
              16.height,
              Expanded(
                child: Obx(() {
                  final list = <Map<String, dynamic>>[];
                  final uid = controller.currentUserId;
                  if (uid != null) {
                    bool hasMe = controller.employees.any(
                      (e) => e['id'] == uid,
                    );
                    if (!hasMe) {
                      list.add({
                        'id': uid,
                        'name':
                            '${AppPreferences.getDisplayName() ?? "Me"} (You)',
                        'email': AppPreferences.getEmail(),
                      });
                    }
                  }
                  for (var emp in controller.employees) {
                    var empId = emp['id'] as String;
                    if (empId == uid) {
                      list.add({
                        'id': empId,
                        'name':
                            '${emp['fullName'] ?? emp['name'] ?? "Me"} (You)',
                        'email': emp['email'],
                      });
                    } else {
                      list.add(emp);
                    }
                  }

                  return ListView.builder(
                    controller: scrollController,
                    itemCount: list.length,
                    itemBuilder: (context, index) {
                      var emp = list[index];
                      var empId = emp['id'] as String;
                      return Obx(
                        () => CheckboxListTile(
                          title: Text(
                            emp['name'] ?? emp['fullName'] ?? "Unknown",
                          ),
                          value: controller.selectedEmployeeIds.contains(empId),
                          activeColor: primary,
                          onChanged: (val) {
                            if (val == true) {
                              controller.selectedEmployeeIds.add(empId);
                            } else {
                              controller.selectedEmployeeIds.remove(empId);
                            }

                            // ─── 2. Allow Customer to Choose Start Date (Flexible Date) ───
                            // Obx(() {
                            //   if (controller.isRecurring.value ||
                            //       controller.noDateRequired.value) {
                            //     return const SizedBox.shrink();
                            //   }
                            //   final flexEnabled = controller.flexibleDateEnabled.value;
                            //   final start = controller.flexibleDateStart.value;
                            //   final end = controller.flexibleDateEnd.value;
                            //   final schedStart = controller.scheduledDate.value;
                            //   final schedEnd = controller.scheduledEndDate.value;
                            //   final time = controller.scheduledTime.value;

                            //   int durationDays = 1;
                            //   if (schedStart != null && schedEnd != null) {
                            //     durationDays = schedEnd.difference(schedStart).inDays + 1;
                            //   }

                            //   return Container(
                            //     width: double.infinity,
                            //     decoration: BoxDecoration(
                            //       color: theme.McardBackground,
                            //       borderRadius: BorderRadius.circular(16),
                            //       border: Border.all(color: theme.MstrokeColor),
                            //     ),
                            //     padding: const EdgeInsets.all(16),
                            //     margin: const EdgeInsets.only(bottom: 20),
                            //     child: Column(
                            //       crossAxisAlignment: CrossAxisAlignment.start,
                            //       children: [
                            //         Row(
                            //           children: [
                            //             CustomCheckBox(
                            //               isChecked: flexEnabled,
                            //               onTap: () {
                            //                 controller.flexibleDateEnabled.value = !flexEnabled;
                            //               },
                            //             ),
                            //             10.width,
                            //             Icon(
                            //               Icons.calendar_month_outlined,
                            //               size: 20,
                            //               color: theme.MprimaryText,
                            //             ),
                            //             6.width,
                            //             Expanded(
                            //               child: Text(
                            //                 "Allow client to select date range",
                            //                 style: AppStyle.tx14W4001111.copyWith(
                            //                   fontSize: 15,
                            //                   fontWeight: FontWeight.w600,
                            //                   color: theme.MprimaryText,
                            //                 ),
                            //               ),
                            //             ),
                            //           ],
                            //         ),
                            //         if (flexEnabled) ...[
                            //           16.height,
                            //           Container(
                            //             padding: const EdgeInsets.all(16),
                            //             decoration: BoxDecoration(
                            //               color: theme.isDarkMode
                            //                   ? const Color(0xFF1E3A8A).withOpacity(0.15)
                            //                   : const Color(0xFFEFF6FF), // blue-50
                            //               borderRadius: BorderRadius.circular(12),
                            //               border: Border.all(
                            //                 color: theme.isDarkMode
                            //                     ? const Color(0xFF3B82F6).withOpacity(0.3)
                            //                     : const Color(0xFFBFDBFE), // blue-200
                            //               ),
                            //             ),
                            //             child: Column(
                            //               crossAxisAlignment: CrossAxisAlignment.start,
                            //               children: [
                            //                 Row(
                            //                   children: [
                            //                     Expanded(
                            //                       child: Column(
                            //                         crossAxisAlignment:
                            //                             CrossAxisAlignment.start,
                            //                         children: [
                            //                           RichText(
                            //                             text: TextSpan(
                            //                               text: "Earliest Start Date ",
                            //                               style: AppStyle.tx14W4001111.copyWith(
                            //                                 fontSize: 14,
                            //                                 fontWeight: FontWeight.w500,
                            //                                 color: theme.MprimaryText,
                            //                               ),
                            //                               children: const [
                            //                                 TextSpan(
                            //                                   text: "*",
                            //                                   style: TextStyle(
                            //                                     color: Colors.red,
                            //                                   ),
                            //                                 ),
                            //                               ],
                            //                             ),
                            //                           ),
                            //                           8.height,
                            //                           GestureDetector(
                            //                             onTap: () async {
                            //                               DateTime initDate =
                            //                                   start ?? DateTime.now();
                            //                               final date = await showDatePicker(
                            //                                 context: context,
                            //                                 initialDate: initDate,
                            //                                 firstDate: DateTime(2000),
                            //                                 lastDate: DateTime(2100),
                            //                                 builder: (context, child) {
                            //                                   return Theme(
                            //                                     data: Theme.of(context).copyWith(
                            //                                       colorScheme: theme.isDarkMode
                            //                                           ? ColorScheme.dark(
                            //                                               primary: primary,
                            //                                               onPrimary:
                            //                                                   Colors.white,
                            //                                               surface: theme
                            //                                                   .McardBackground,
                            //                                               onSurface: theme
                            //                                                   .MprimaryText,
                            //                                             )
                            //                                           : ColorScheme.light(
                            //                                               primary: primary,
                            //                                               onPrimary:
                            //                                                   Colors.white,
                            //                                               surface: theme
                            //                                                   .McardBackground,
                            //                                               onSurface: theme
                            //                                                   .MprimaryText,
                            //                                             ),
                            //                                       dialogTheme: DialogThemeData(
                            //                                         backgroundColor:
                            //                                             theme.McardBackground,
                            //                                       ),
                            //                                     ),
                            //                                     child: child!,
                            //                                   );
                            //                                 },
                            //                               );
                            //                               if (date != null) {
                            //                                 controller.flexibleDateStart.value =
                            //                                     date;
                            //                                 if (controller
                            //                                             .flexibleDateEnd
                            //                                             .value !=
                            //                                         null &&
                            //                                     controller
                            //                                         .flexibleDateEnd
                            //                                         .value!
                            //                                         .isBefore(date)) {
                            //                                   controller.flexibleDateEnd.value =
                            //                                       null;
                            //                                 }
                            //                                 controller.scheduledDate.value =
                            //                                     date;
                            //                                 if (controller
                            //                                             .scheduledEndDate
                            //                                             .value !=
                            //                                         null &&
                            //                                     controller
                            //                                         .scheduledEndDate
                            //                                         .value!
                            //                                         .isBefore(date)) {
                            //                                   controller
                            //                                           .scheduledEndDate
                            //                                           .value =
                            //                                       null;
                            //                                 }
                            //                               }
                            //                             },
                            //                             child: Container(
                            //                               padding: const EdgeInsets.symmetric(
                            //                                 horizontal: 12,
                            //                                 vertical: 12,
                            //                               ),
                            //                               decoration: BoxDecoration(
                            //                                 color: theme.isDarkMode
                            //                                     ? theme.McardBackground
                            //                                     : Colors.white,
                            //                                 borderRadius: BorderRadius.circular(
                            //                                   10,
                            //                                 ),
                            //                                 border: Border.all(
                            //                                   color: theme.isDarkMode
                            //                                       ? theme.MstrokeColor
                            //                                       : const Color(0xFFBFDBFE),
                            //                                 ),
                            //                               ),
                            //                               child: Row(
                            //                                 mainAxisAlignment:
                            //                                     MainAxisAlignment.spaceBetween,
                            //                                 children: [
                            //                                   Obx(() {
                            //                                     final currentStart = controller
                            //                                         .flexibleDateStart
                            //                                         .value;
                            //                                     return Text(
                            //                                       currentStart != null
                            //                                           ? DateFormat(
                            //                                               'dd MMM yyyy',
                            //                                             ).format(currentStart)
                            //                                           : "Select Date",
                            //                                       style: AppStyle.tx14W4001111
                            //                                           .copyWith(
                            //                                             color:
                            //                                                 currentStart != null
                            //                                                 ? theme.MprimaryText
                            //                                                 : theme
                            //                                                       .MsecondaryText,
                            //                                           ),
                            //                                     );
                            //                                   }),
                            //                                   Icon(
                            //                                     Icons.calendar_today_outlined,
                            //                                     size: 18,
                            //                                     color: theme.isDarkMode
                            //                                         ? primary
                            //                                         : Colors.blue,
                            //                                   ),
                            //                                 ],
                            //                               ),
                            //                             ),
                            //                           ),
                            //                         ],
                            //                       ),
                            //                     ),
                            //                     12.width,
                            //                     Expanded(
                            //                       child: Column(
                            //                         crossAxisAlignment:
                            //                             CrossAxisAlignment.start,
                            //                         children: [
                            //                           RichText(
                            //                             text: TextSpan(
                            //                               text: "Latest Start Date ",
                            //                               style: AppStyle.tx14W4001111.copyWith(
                            //                                 fontSize: 14,
                            //                                 fontWeight: FontWeight.w500,
                            //                                 color: theme.MprimaryText,
                            //                               ),
                            //                               children: const [
                            //                                 TextSpan(
                            //                                   text: "*",
                            //                                   style: TextStyle(
                            //                                     color: Colors.red,
                            //                                   ),
                            //                                 ),
                            //                               ],
                            //                             ),
                            //                           ),
                            //                           8.height,
                            //                           GestureDetector(
                            //                             onTap: () async {
                            //                               final firstLimit =
                            //                                   start ?? DateTime(2000);
                            //                               DateTime initDate =
                            //                                   end ?? (start ?? DateTime.now());
                            //                               if (initDate.isBefore(firstLimit)) {
                            //                                 initDate = firstLimit;
                            //                               }
                            //                               final date = await showDatePicker(
                            //                                 context: context,
                            //                                 initialDate: initDate,
                            //                                 firstDate: firstLimit,
                            //                                 lastDate: DateTime(2100),
                            //                                 builder: (context, child) {
                            //                                   return Theme(
                            //                                     data: Theme.of(context).copyWith(
                            //                                       colorScheme: theme.isDarkMode
                            //                                           ? ColorScheme.dark(
                            //                                               primary: primary,
                            //                                               onPrimary:
                            //                                                   Colors.white,
                            //                                               surface: theme
                            //                                                   .McardBackground,
                            //                                               onSurface: theme
                            //                                                   .MprimaryText,
                            //                                             )
                            //                                           : ColorScheme.light(
                            //                                               primary: primary,
                            //                                               onPrimary:
                            //                                                   Colors.white,
                            //                                               surface: theme
                            //                                                   .McardBackground,
                            //                                               onSurface: theme
                            //                                                   .MprimaryText,
                            //                                             ),
                            //                                       dialogTheme: DialogThemeData(
                            //                                         backgroundColor:
                            //                                             theme.McardBackground,
                            //                                       ),
                            //                                     ),
                            //                                     child: child!,
                            //                                   );
                            //                                 },
                            //                               );
                            //                               if (date != null) {
                            //                                 controller.flexibleDateEnd.value =
                            //                                     date;
                            //                                 controller.scheduledEndDate.value =
                            //                                     date;
                            //                                 if (controller
                            //                                             .scheduledDate
                            //                                             .value !=
                            //                                         null &&
                            //                                     controller.scheduledDate.value!
                            //                                         .isAfter(date)) {
                            //                                   controller.scheduledDate.value =
                            //                                       date;
                            //                                 }
                            //                               }
                            //                             },
                            //                             child: Container(
                            //                               padding: const EdgeInsets.symmetric(
                            //                                 horizontal: 12,
                            //                                 vertical: 12,
                            //                               ),
                            //                               decoration: BoxDecoration(
                            //                                 color: theme.isDarkMode
                            //                                     ? theme.McardBackground
                            //                                     : Colors.white,
                            //                                 borderRadius: BorderRadius.circular(
                            //                                   10,
                            //                                 ),
                            //                                 border: Border.all(
                            //                                   color: theme.isDarkMode
                            //                                       ? theme.MstrokeColor
                            //                                       : const Color(0xFFBFDBFE),
                            //                                 ),
                            //                               ),
                            //                               child: Row(
                            //                                 mainAxisAlignment:
                            //                                     MainAxisAlignment.spaceBetween,
                            //                                 children: [
                            //                                   Obx(() {
                            //                                     final currentEnd = controller
                            //                                         .flexibleDateEnd
                            //                                         .value;
                            //                                     return Text(
                            //                                       currentEnd != null
                            //                                           ? DateFormat(
                            //                                               'dd MMM yyyy',
                            //                                             ).format(currentEnd)
                            //                                           : "Select Date",
                            //                                       style: AppStyle.tx14W4001111
                            //                                           .copyWith(
                            //                                             color:
                            //                                                 currentEnd != null
                            //                                                 ? theme.MprimaryText
                            //                                                 : theme
                            //                                                       .MsecondaryText,
                            //                                           ),
                            //                                     );
                            //                                   }),
                            //                                   Icon(
                            //                                     Icons.calendar_today_outlined,
                            //                                     size: 18,
                            //                                     color: theme.isDarkMode
                            //                                         ? primary
                            //                                         : Colors.blue,
                            //                                   ),
                            //                                 ],
                            //                               ),
                            //                             ),
                            //                           ),
                            //                         ],
                            //                       ),
                            //                     ),
                            //                   ],
                            //                 ),
                            //               ],
                            //             ),
                            //           ),
                            //           12.height,
                            //           if (schedStart != null || schedEnd != null)
                            //             Container(
                            //               width: double.infinity,
                            //               padding: const EdgeInsets.all(12),
                            //               decoration: BoxDecoration(
                            //                 color: theme.MsecondaryBackground.withOpacity(0.5),
                            //                 borderRadius: BorderRadius.circular(10),
                            //                 border: Border.all(color: theme.MstrokeColor),
                            //               ),
                            //               child: Column(
                            //                 crossAxisAlignment: CrossAxisAlignment.start,
                            //                 children: [
                            //                   Text(
                            //                     "Current Schedule",
                            //                     style: AppStyle.tx14W4001111.copyWith(
                            //                       fontSize: 13,
                            //                       fontWeight: FontWeight.bold,
                            //                       color: theme.MprimaryText,
                            //                     ),
                            //                   ),
                            //                   4.height,
                            //                   Text(
                            //                     "${schedStart != null ? DateFormat('yyyy-MM-dd').format(schedStart) : ''}"
                            //                     "${schedEnd != null ? ' → ${DateFormat('yyyy-MM-dd').format(schedEnd)}' : ''}"
                            //                     "${time != null ? ' at ${time.format(context)}' : ''}"
                            //                     "   (Duration: $durationDays day${durationDays > 1 ? 's' : ''})",
                            //                     style: AppStyle.tx14W4001111.copyWith(
                            //                       fontSize: 13,
                            //                       color: theme.MsecondaryText,
                            //                     ),
                            //                   ),
                            //                   4.height,
                            //                   Text(
                            //                     "Duration is set by the owner and remains unchanged.",
                            //                     style: AppStyle.tx14W4001111.copyWith(
                            //                       fontSize: 11,
                            //                       color: theme.MsecondaryText,
                            //                     ),
                            //                   ),
                            //                 ],
                            //               ),
                            //             ),
                            //           8.height,
                            //           Text(
                            //             "The Proposed Start Date will be used as a fallback. The customer can choose any start date within this range. Job duration remains unchanged.",
                            //             style: AppStyle.tx14W4001111.copyWith(
                            //               fontSize: 12,
                            //               color: const Color(0xFF1D4ED8), // blue-700
                            //             ),
                            //           ),
                            //         ],
                            //       ],
                            //     ),
                            //   );
                          },
                        ),
                      );
                    },
                  );
                }),
              ),
              20.height,
              SafeArea(
                top: false,
                child: CustomButton(
                  textColor: theme.MprimaryText,
                  text: "Done",
                  onTap: () => Navigator.of(ctx).pop(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecurringOptions(BuildContext context, ThemeConfig theme) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
      ),
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionLabel("Start Date *", theme),
          8.height,
          Obx(
            () => CustomTextformField(
              readOnly: true,
              onTap: () => _selectDate(context, theme),
              hintText: controller.scheduledDate.value == null
                  ? "Select date"
                  : DateFormat(
                      'dd/MM/yyyy',
                    ).format(controller.scheduledDate.value!),
              prefix: Icon(
                Icons.calendar_today_outlined,
                size: 18,
                color: theme.MsecondaryText,
              ),
            ),
          ),
          16.height,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildSectionLabel("Repeat every", theme),
              8.height,
              Row(
                children: [
                  Expanded(
                    flex: 1,
                    child: TextFormField(
                      initialValue: controller.recurringInterval.value
                          .toString(),
                      keyboardType: TextInputType.number,
                      onChanged: (val) => controller.recurringInterval.value =
                          int.tryParse(val) ?? 1,
                      style: AppStyle.tx14W4001111.copyWith(
                        color: theme.MprimaryText,
                      ),
                      decoration: InputDecoration(
                        filled: true,
                        fillColor: theme.McardBackground,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: theme.MstrokeColor),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: primary),
                        ),
                      ),
                    ),
                  ),
                  12.width,
                  Expanded(
                    flex: 2,
                    child: CustomDropdownField(
                      items: const ['days', 'weeks', 'months', 'years'],
                      value: controller.recurringFrequency.value,
                      onChanged: (val) =>
                          controller.recurringFrequency.value = val ?? 'weeks',
                    ),
                  ),
                ],
              ),
              16.height,
              _buildSectionLabel("Ends", theme),
              8.height,
              CustomDropdownField(
                items: const [
                  "Never",
                  "On specific date",
                  "After a number of times",
                ],
                value: _mapEndConditionToUI(
                  controller.recurringEndCondition.value,
                ),
                onChanged: (val) {
                  String backendCondition = 'never';
                  if (val == 'On specific date')
                    backendCondition = 'date';
                  else if (val == 'After a number of times')
                    backendCondition = 'times';
                  controller.recurringEndCondition.value = backendCondition;
                },
              ),
              Obx(() {
                if (controller.recurringEndCondition.value == 'date') {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      8.height,
                      CustomTextformField(
                        readOnly: true,
                        onTap: () async {
                          final DateTime minDate =
                              controller.scheduledDate.value ?? DateTime.now();
                          DateTime initial =
                              controller.recurringEndDate.value ??
                              minDate.add(const Duration(days: 30));
                          if (initial.isBefore(minDate)) {
                            initial = minDate;
                          }
                          final DateTime? picked = await showDatePicker(
                            context: context,
                            initialDate: initial,
                            firstDate: minDate,
                            lastDate: DateTime(2101),
                          );
                          if (picked != null) {
                            controller.recurringEndDate.value = picked;
                          }
                        },
                        hintText: controller.recurringEndDate.value == null
                            ? "Select date"
                            : DateFormat(
                                'dd/MM/yyyy',
                              ).format(controller.recurringEndDate.value!),
                        suffix: Icon(
                          Icons.calendar_today_outlined,
                          size: 18,
                          color: theme.MsecondaryText,
                        ),
                      ),
                    ],
                  );
                } else if (controller.recurringEndCondition.value == 'times') {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      8.height,
                      TextFormField(
                        initialValue: controller.recurringOccurrences.value
                            .toString(),
                        keyboardType: TextInputType.number,
                        onChanged: (val) =>
                            controller.recurringOccurrences.value =
                                int.tryParse(val) ?? 1,
                        style: AppStyle.tx14W4001111.copyWith(
                          color: theme.MprimaryText,
                        ),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: theme.McardBackground,
                          hintText: "Times",
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: theme.MstrokeColor),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: primary),
                          ),
                        ),
                      ),
                    ],
                  );
                }
                return const SizedBox.shrink();
              }),
            ],
          ),
          16.height,
          Obx(
            () => (controller.recurringFrequency.value == 'weeks')
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionLabel("Repeat on", theme),
                      8.height,
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        // Days: int value = web format (Sun=0...Sat=6), label = display string
                        children:
                            [
                              [0, 'Sun'],
                              [1, 'Mon'],
                              [2, 'Tue'],
                              [3, 'Wed'],
                              [4, 'Thu'],
                              [5, 'Fri'],
                              [6, 'Sat'],
                            ].map((pair) {
                              final int dayInt = pair[0] as int;
                              final String dayLabel = pair[1] as String;
                              return Obx(() {
                                bool selected = controller.recurringDays
                                    .contains(dayInt);
                                return GestureDetector(
                                  onTap: () =>
                                      controller.toggleRecurringDay(dayInt),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? primary
                                          : theme.MsecondaryBackground,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: selected
                                            ? primary
                                            : theme.MstrokeColor,
                                      ),
                                    ),
                                    child: Text(
                                      dayLabel,
                                      style: AppStyle.tx14W4001111.copyWith(
                                        fontSize: 12,
                                        color: selected
                                            ? Colors.white
                                            : theme.MprimaryText,
                                        fontWeight: selected
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                      ),
                                    ),
                                  ),
                                );
                              });
                            }).toList(),
                      ),
                      16.height,
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Future<void> _selectDate(BuildContext context, ThemeConfig theme) async {
    final now = DateTime.now();
    final todayMidnight = DateTime(now.year, now.month, now.day);

    DateTime initial = controller.scheduledDate.value ?? todayMidnight;

    while (controller.isDateHoliday(initial)) {
      initial = initial.add(const Duration(days: 1));
    }

    DateTime minDate = DateTime(2000);
    DateTime maxDate = DateTime(2101);
    if (controller.flexibleDateEnabled.value) {
      if (controller.flexibleDateStart.value != null) {
        minDate = controller.flexibleDateStart.value!;
      }
      if (controller.flexibleDateEnd.value != null) {
        maxDate = controller.flexibleDateEnd.value!;
        if (maxDate.isBefore(minDate)) maxDate = minDate;
      }
    }

    if (initial.isBefore(minDate)) initial = minDate;
    if (initial.isAfter(maxDate)) initial = maxDate;

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: minDate,
      lastDate: maxDate,
      selectableDayPredicate: (DateTime val) => !controller.isDateHoliday(val),
      builder: (context, child) {
        final colorScheme = theme.isDarkMode
            ? ColorScheme.dark(
                primary: primary,
                onPrimary: Colors.white,
                surface: theme.McardBackground,
                onSurface: theme.MprimaryText,
                surfaceContainerHighest: theme.MsecondaryBackground,
              )
            : ColorScheme.light(
                primary: primary,
                onPrimary: Colors.white,
                surface: Colors.white,
                onSurface: theme.MprimaryText,
              );

        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: colorScheme,
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(foregroundColor: primary),
            ),
            dialogTheme: DialogThemeData(
              backgroundColor: theme.McardBackground,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      controller.scheduledDate.value = picked;
      if (controller.scheduledEndDate.value != null &&
          controller.scheduledEndDate.value!.isBefore(picked)) {
        // Clear end date if it's now before the newly selected start date
        controller.scheduledEndDate.value = null;
      }
    }
  }

  Future<void> _selectEndDate(BuildContext context, ThemeConfig theme) async {
    final now = DateTime.now();
    final todayMidnight = DateTime(now.year, now.month, now.day);

    DateTime initial =
        controller.scheduledEndDate.value ??
        controller.scheduledDate.value ??
        todayMidnight;

    while (controller.isDateHoliday(initial)) {
      initial = initial.add(const Duration(days: 1));
    }

    DateTime minDate = controller.scheduledDate.value ?? DateTime(2000);
    DateTime maxDate = DateTime(2101);

    if (controller.flexibleDateEnabled.value) {
      if (controller.flexibleDateStart.value != null &&
          controller.flexibleDateStart.value!.isAfter(minDate)) {
        minDate = controller.flexibleDateStart.value!;
      }
      if (controller.flexibleDateEnd.value != null) {
        maxDate = controller.flexibleDateEnd.value!;
        if (maxDate.isBefore(minDate)) maxDate = minDate;
      }
    }

    if (initial.isBefore(minDate)) {
      initial = minDate;
    }
    if (initial.isAfter(maxDate)) {
      initial = maxDate;
    }

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: minDate,
      lastDate: maxDate,
      selectableDayPredicate: (DateTime val) => !controller.isDateHoliday(val),
      builder: (context, child) {
        final colorScheme = theme.isDarkMode
            ? ColorScheme.dark(
                primary: primary,
                onPrimary: Colors.white,
                surface: theme.McardBackground,
                onSurface: theme.MprimaryText,
              )
            : ColorScheme.light(
                primary: primary,
                onPrimary: Colors.white,
                surface: theme.McardBackground,
                onSurface: theme.MprimaryText,
              );
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: colorScheme,
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(foregroundColor: primary),
            ),
            dialogTheme: DialogThemeData(
              backgroundColor: theme.McardBackground,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      controller.scheduledEndDate.value = picked;
    }
  }

  Future<void> _selectTime(
    BuildContext context,
    ThemeConfig theme, {
    bool isFinish = false,
  }) async {
    final target = isFinish
        ? controller.scheduledEndTime
        : controller.scheduledTime;
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: target.value ?? TimeOfDay.now(),
      builder: (context, child) {
        final colorScheme = theme.isDarkMode
            ? ColorScheme.dark(
                primary: primary,
                onPrimary: Colors.white,
                secondary: primary,
                onSecondary: Colors.white,
                surface: theme.McardBackground,
                onSurface: theme.MprimaryText,
              )
            : ColorScheme.light(
                primary: primary,
                onPrimary: Colors.white,
                secondary: primary,
                onSecondary: Colors.white,
                surface: Colors.white,
                onSurface: theme.MprimaryText,
              );

        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: colorScheme,
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(foregroundColor: primary),
            ),
            dialogTheme: DialogThemeData(
              backgroundColor: theme.McardBackground,
            ),
            timePickerTheme: TimePickerThemeData(
              backgroundColor: theme.McardBackground,
              dayPeriodColor: WidgetStateColor.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return primary;
                }
                return Colors.transparent;
              }),
              dayPeriodTextColor: WidgetStateColor.resolveWith((states) {
                if (states.contains(WidgetState.selected)) {
                  return Colors.white;
                }
                return theme.MprimaryText;
              }),
              dayPeriodBorderSide: const BorderSide(color: primary),
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      target.value = picked;
      controller.noTimeRequired.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── From Enquiry Banner ──
        Obx(() {
          if (controller.fromEnquiryId.value.isEmpty) {
            return const SizedBox.shrink();
          }
          return Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFE8F5E9),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFF81C784)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline,
                  color: Color(0xFF388E3C),
                  size: 18,
                ),
                8.width,
                Expanded(
                  child: Text(
                    'Pre-filled from customer enquiry. Review and complete the details below.',
                    style: AppStyle.tx14W4001111.copyWith(
                      fontSize: 12,
                      color: const Color(0xFF2E7D32),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),

        // ── Job Limit Banner (Free Plan) ──
        Obx(() {
          if (!controller.isJobLimitReached.value) {
            return const SizedBox.shrink();
          }
          return Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: Colors.red,
                  size: 20,
                ),
                12.width,
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Monthly Job Limit Reached",
                        style: AppStyle.tx14W4001111.copyWith(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        "You have used all 4 jobs for this month. Upgrade to Trade or Pro for unlimited jobs.",
                        style: AppStyle.tx14W4001111.copyWith(
                          fontSize: 12,
                          color: Colors.red.withOpacity(0.8),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
        // ── Job Status Selector ─────────────────────
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.MstrokeColor),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.flag_outlined,
                    size: 18,
                    color: theme.MsecondaryText,
                  ),
                  8.width,
                  Text(
                    'Job Status',
                    style: AppStyle.tx14W4001111.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: theme.MprimaryText,
                    ),
                  ),
                ],
              ),
              _buildAddJobStatusDropdown(context, controller, theme),
            ],
          ),
        ),
        16.height,

        Row(
          key: controller.customerKey,
          children: [
            Icon(Icons.person_outline, size: 20, color: theme.MsecondaryText),
            8.width,
            Expanded(child: _buildSectionLabel("Customer Details *", theme)),
          ],
        ),
        8.height,
        Obx(() {
          final customerId = controller.selectedCustomerId.value;
          final customerName = controller.selectedCustomerName.value;
          if (customerId.isNotEmpty && customerName.isNotEmpty) {
            final customer = controller.customers.firstWhereOrNull(
              (c) => c['id'] == customerId,
            );
            final email = customer?['email'] ?? '';
            final phone = (customer?['phone'] ?? customer?['phoneNumber'] ?? '')
                .toString();
            final initial = customerName.isNotEmpty
                ? customerName[0].toUpperCase()
                : '?';
            final address = controller.customerAddressController.text;

            return Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.McardBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.MstrokeColor),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: const BoxDecoration(
                      color: primary,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      initial,
                      style: AppStyle.tx16W500White.copyWith(fontSize: 20),
                    ),
                  ),
                  16.width,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          customerName,
                          style: AppStyle.tx14W4001111.copyWith(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: theme.MprimaryText,
                          ),
                        ),
                        if (email.isNotEmpty) ...[
                          8.height,
                          Row(
                            children: [
                              Icon(
                                Icons.email_outlined,
                                size: 14,
                                color: theme.MsecondaryText,
                              ),
                              8.width,
                              Expanded(
                                child: Text(
                                  email,
                                  style: AppStyle.tx14W4001111.copyWith(
                                    fontSize: 13,
                                    color: theme.MsecondaryText,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (phone.isNotEmpty) ...[
                          8.height,
                          Row(
                            children: [
                              Icon(
                                Icons.phone_outlined,
                                size: 14,
                                color: theme.MsecondaryText,
                              ),
                              8.width,
                              Expanded(
                                child: Text(
                                  phone,
                                  style: AppStyle.tx14W4001111.copyWith(
                                    fontSize: 13,
                                    color: theme.MsecondaryText,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (address.isNotEmpty) ...[
                          8.height,
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(top: 2),
                                child: Icon(
                                  Icons.location_on_outlined,
                                  size: 14,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                              8.width,
                              Expanded(
                                child: Text(
                                  address,
                                  style: AppStyle.tx14W4001111.copyWith(
                                    fontSize: 13,
                                    color: theme.MsecondaryText,
                                  ),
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
            );
          }
          return CustomTextformField(
            readOnly: true,
            onTap:
                (controller.editingDraftId.value.isNotEmpty &&
                    controller.jobStatus.value.toLowerCase() != 'draft')
                ? null
                : () {
                    showDialog(
                      context: context,
                      builder: (context) => SelectCustomerDialog(
                        customers: controller.customers,
                        onSelect: (customer) =>
                            controller.selectCustomer(customer),
                      ),
                    );
                  },
            controller: TextEditingController(text: "Select customer"),
            hintText: "Select customer",
            prefix: Icon(
              Icons.person_outline,
              size: 20,
              color: theme.MsecondaryText,
            ),
            suffix: Icon(Icons.arrow_drop_down, color: theme.MsecondaryText),
          );
        }),

        10.height,
        Text(
          "Customer cannot be changed after job creation.",
          style: AppStyle.tx14W4001111.copyWith(
            fontSize: 12,
            color: theme.MsecondaryText,
          ),
        ),
        16.height,
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: theme.MsecondaryText,
                      ),
                      8.width,
                      Expanded(
                        child: _buildSectionLabel("Property Address *", theme),
                      ),
                    ],
                  ),
                  8.height,
                  Obx(() {
                    final addresses = controller.availableAddresses;
                    final currentAddr =
                        controller.customerAddressController.text;

                    if (addresses.length <= 1) {
                      // Single address → greyed-out read-only
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          // color: theme.isDarkMode
                          //     ? const Color(0xFF1A1A2E)
                          //     : const Color(0xFFF5F5F5),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: theme.MstrokeColor),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                currentAddr.isNotEmpty
                                    ? currentAddr
                                    : 'No address on file',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    // Multiple addresses → DropdownButton
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 0,
                      ),
                      decoration: BoxDecoration(
                        color: theme.MprimaryBackground,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: theme.MstrokeColor),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          value: addresses.contains(currentAddr)
                              ? currentAddr
                              : (addresses.isNotEmpty ? addresses.first : null),
                          icon: Icon(
                            Icons.keyboard_arrow_down,
                            color: theme.MsecondaryText,
                            size: 20,
                          ),
                          dropdownColor: theme.McardBackground,
                          style: TextStyle(
                            fontSize: 14,
                            color: theme.MprimaryText,
                          ),
                          items: addresses.map((String val) {
                            return DropdownMenuItem<String>(
                              value: val,
                              child: Text(val),
                            );
                          }).toList(),
                          onChanged: (String? newValue) {
                            if (newValue != null) {
                              controller.selectAddress(newValue);
                            }
                          },
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            12.width,
            Expanded(
              child: Obx(
                () => controller.jobsRequireWorkOrderNumbers.value
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.document_scanner,
                                size: 16,
                                color: theme.MsecondaryText,
                              ),
                              8.width,
                              Expanded(
                                child: _buildSectionLabel(
                                  "Work Order Number",
                                  theme,
                                ),
                              ),
                            ],
                          ),
                          8.height,
                          CustomTextformField(
                            controller: controller.jobTitleController,
                            hintText: "Enter work order number (optional)",
                          ),
                        ],
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ],
        ),
        16.height,

        // ── Assigned Employees Card (website-style) ─────────────────
        Container(
          key: controller.assignedEmployeeKey,
          width: double.infinity,
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.MstrokeColor),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Section header
              Row(
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 18,
                    color: theme.MprimaryText,
                  ),
                  8.width,
                  Text(
                    "Assigned Employees",
                    style: AppStyle.tx14W4001111.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: theme.MprimaryText,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    "*",
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              6.height,
              Text(
                "Please assign at least one employee (or yourself) to this job",
                style: AppStyle.tx14W4001111.copyWith(
                  fontSize: 12,
                  color: theme.MsecondaryText,
                ),
              ),
              12.height,
              // Employee chips + picker
              GestureDetector(
                onTap: () => _showEmployeePicker(context, theme),
                child: Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: theme.MprimaryBackground,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: theme.MstrokeColor),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Obx(() {
                          final info = controller.selectedEmployeesInfo;
                          if (info.isEmpty) {
                            return Text(
                              "Select team members",
                              style: AppStyle.tx14W4001111.copyWith(
                                color: theme.MsecondaryText,
                              ),
                            );
                          }
                          return Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: info.map((emp) {
                              return Chip(
                                label: Text(
                                  emp['name']!,
                                  style: AppStyle.tx14W4001111.copyWith(
                                    fontSize: 11,
                                    color: primary,
                                  ),
                                ),
                                backgroundColor: primary.withOpacity(0.1),
                                deleteIcon: const Icon(
                                  Icons.close,
                                  size: 14,
                                  color: primary,
                                ),
                                onDeleted: () =>
                                    controller.removeEmployee(emp['id']!),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20),
                                  side: const BorderSide(color: primary),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 2,
                                ),
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              );
                            }).toList(),
                          );
                        }),
                      ),
                      8.width,
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.person_outline,
                            color: theme.MsecondaryText,
                            size: 18,
                          ),
                          Icon(
                            Icons.arrow_drop_down,
                            color: theme.MsecondaryText,
                            size: 18,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        16.height,

        // ── Scheduling Card (website-style) ─────────────────────────
        Container(
          key: controller.scheduleDateKey,
          width: double.infinity,
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.MstrokeColor),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Section header
              Row(
                children: [
                  Icon(
                    Icons.calendar_month_outlined,
                    size: 18,
                    color: theme.MprimaryText,
                  ),
                  8.width,
                  Text(
                    "Scheduling",
                    style: AppStyle.tx14W4001111.copyWith(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: theme.MprimaryText,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    "*",
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              12.height,
              // No Date Required checkbox
              Obx(
                () => Row(
                  children: [
                    CustomCheckBox(
                      isChecked: controller.noDateRequired.value,
                      onTap: () {
                        controller.noDateRequired.value =
                            !controller.noDateRequired.value;
                        if (controller.noDateRequired.value) {
                          controller.scheduledDate.value = null;
                          controller.scheduledTime.value = null;
                          controller.noTimeRequired.value = false;
                          controller.isRecurring.value = false;
                        }
                      },
                    ),
                    12.width,
                    Text(
                      "No Date Required (job won't go to calendar)",
                      style: AppStyle.tx14W4001111.copyWith(
                        fontSize: 13,
                        color: theme.MprimaryText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
              Obx(() {
                if (controller.noDateRequired.value) {
                  return const SizedBox.shrink();
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    16.height,
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildSectionLabel("Scheduled Date *", theme),
                              8.height,
                              CustomTextformField(
                                readOnly: true,
                                onTap: () => _selectDate(context, theme),
                                hintText: controller.scheduledDate.value == null
                                    ? "Select date"
                                    : DateFormat(
                                        'dd-MM-yyyy',
                                      ).format(controller.scheduledDate.value!),
                                suffix: Icon(
                                  Icons.calendar_today_outlined,
                                  size: 18,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        16.width,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  _buildSectionLabel("End Date", theme),
                                  4.width,
                                  Text(
                                    "(optional)",
                                    style: TextStyle(
                                      color: theme.MsecondaryText,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                              8.height,
                              CustomTextformField(
                                readOnly: true,
                                onTap: () => _selectEndDate(context, theme),
                                hintText:
                                    controller.scheduledEndDate.value == null
                                    ? "Select date"
                                    : DateFormat('dd-MM-yyyy').format(
                                        controller.scheduledEndDate.value!,
                                      ),
                                suffix: Icon(
                                  Icons.calendar_today_outlined,
                                  size: 18,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                              4.height,
                              Text(
                                "Leave empty for a single-day job",
                                style: TextStyle(
                                  color: theme.MsecondaryText,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    16.height,
                    Row(
                      children: [
                        CustomCheckBox(
                          isChecked: controller.noTimeRequired.value,
                          onTap: () {
                            controller.noTimeRequired.value =
                                !controller.noTimeRequired.value;
                            if (controller.noTimeRequired.value) {
                              controller.scheduledTime.value = null;
                            }
                          },
                        ),
                        12.width,
                        Text(
                          "No Time Required (Any time)",
                          style: AppStyle.tx14W4001111.copyWith(
                            fontSize: 13,
                            color: theme.MprimaryText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    if (!controller.noTimeRequired.value) ...[
                      16.height,
                      _buildSectionLabel("Scheduled Time (Optional)", theme),
                      8.height,
                      CustomTextformField(
                        readOnly: true,
                        onTap: () => _selectTime(context, theme),
                        hintText: controller.scheduledTime.value == null
                            ? "Select time"
                            : controller.scheduledTime.value!.format(context),
                        suffix: Icon(
                          Icons.keyboard_arrow_down,
                          color: theme.MsecondaryText,
                        ),
                      ),
                      16.height,
                      _buildSectionLabel("Finish Time (Optional)", theme),
                      8.height,
                      CustomTextformField(
                        readOnly: true,
                        onTap: () =>
                            _selectTime(context, theme, isFinish: true),
                        hintText: controller.scheduledEndTime.value == null
                            ? "Select time"
                            : controller.scheduledEndTime.value!.format(
                                context,
                              ),
                        suffix: controller.scheduledEndTime.value == null
                            ? Icon(
                                Icons.keyboard_arrow_down,
                                color: theme.MsecondaryText,
                              )
                            : GestureDetector(
                                onTap: () =>
                                    controller.scheduledEndTime.value = null,
                                child: Icon(
                                  Icons.clear,
                                  size: 18,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                      ),
                    ],
                  ],
                );
              }),
            ],
          ),
        ),
        Obx(() {
          if (controller.noDateRequired.value) {
            return const SizedBox.shrink();
          }
          return Column(
            children: [
              24.height,
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: theme.McardBackground,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.MstrokeColor),
                ),
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.sync_alt,
                          color: theme.MsecondaryText,
                          size: 20,
                        ),
                        8.width,
                        Expanded(
                          child: Text(
                            "Recurring Settings",
                            style: AppStyle.tx14W4001111.copyWith(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: theme.MprimaryText,
                            ),
                          ),
                        ),
                        Text(
                          "Enable Recurring",
                          style: AppStyle.tx14W4001111.copyWith(
                            fontSize: 12,
                            color: theme.MsecondaryText,
                          ),
                        ),
                        8.width,
                        Obx(
                          () => Switch(
                            value: controller.isRecurring.value,
                            onChanged: (val) {
                              controller.isRecurring.value = val;
                            },
                            activeThumbColor: primary,
                          ),
                        ),
                      ],
                    ),
                    Obx(
                      () => controller.isRecurring.value
                          ? _buildRecurringOptions(context, theme)
                          : const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
              24.height,
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [_buildSectionLabel("Additional Settings", theme)],
              ),
              8.height,
              Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  color: theme.McardBackground,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: theme.MstrokeColor),
                ),
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: primary.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.notifications_active_outlined,
                        color: primary,
                        size: 20,
                      ),
                    ),
                    12.width,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "24-Hour Reminder",
                            style: AppStyle.tx14W4001111.copyWith(
                              fontSize: 14,
                              color: theme.MprimaryText,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            "Send customer a reminder 24h before job",
                            style: AppStyle.tx14W4001111.copyWith(
                              fontSize: 12,
                              color: theme.MsecondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Obx(
                      () => Switch(
                        value: controller.remindCustomer24h.value,
                        onChanged: (val) {
                          controller.remindCustomer24h.value = val;
                        },
                        activeThumbColor: primary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildAddJobStatusDropdown(
    BuildContext context,
    AddJobController controller,
    ThemeConfig theme,
  ) {
    return Theme(
      data: Theme.of(context).copyWith(
        hoverColor: Colors.transparent,
        splashColor: Colors.transparent,
        highlightColor: Colors.transparent,
      ),
      child: PopupMenuButton<String>(
        tooltip: "Change Status",
        offset: const Offset(0, 30),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        color: theme.McardBackground,
        onSelected: (val) {
          if (val == 'Scheduled') {
            final hasDate =
                controller.scheduledDate.value != null &&
                !controller.noDateRequired.value;
            final hasEmployee = controller.selectedEmployeeIds.isNotEmpty;

            if (!hasDate && !hasEmployee) {
              Get.snackbar(
                "Compulsory Fields Missing",
                "Please select a date under Scheduling and assign at least one employee.",
                backgroundColor: Colors.red,
                colorText: Colors.white,
                snackPosition: SnackPosition.BOTTOM,
              );
              return;
            } else if (!hasDate) {
              Get.snackbar(
                "Date Required",
                "Please select a date under Scheduling to schedule this job.",
                backgroundColor: Colors.amber.shade800,
                colorText: Colors.white,
                snackPosition: SnackPosition.BOTTOM,
              );
              return;
            } else if (!hasEmployee) {
              Get.snackbar(
                "Employee Required",
                "Please assign at least one employee to schedule this job.",
                backgroundColor: Colors.amber.shade800,
                colorText: Colors.white,
                snackPosition: SnackPosition.BOTTOM,
              );
              return;
            }
          }
          controller.jobStatus.value = val;
        },
        itemBuilder: (context) {
          return [
            PopupMenuItem<String>(
              value: 'Created',
              child: Row(
                children: [
                  Icon(
                    Icons.create_outlined,
                    size: 16,
                    color: theme.MsecondaryText,
                  ),
                  8.width,
                  Text(
                    'Created',
                    style: TextStyle(color: theme.MprimaryText, fontSize: 13),
                  ),
                ],
              ),
            ),
            PopupMenuItem<String>(
              value: 'Scheduled',
              child: Row(
                children: [
                  Icon(
                    Icons.calendar_today_outlined,
                    size: 16,
                    color: theme.MsecondaryText,
                  ),
                  8.width,
                  Text(
                    'Scheduled',
                    style: TextStyle(color: theme.MprimaryText, fontSize: 13),
                  ),
                ],
              ),
            ),
            PopupMenuItem<String>(
              value: 'Skipped',
              child: Row(
                children: [
                  Icon(
                    Icons.cancel_outlined,
                    size: 16,
                    color: theme.MsecondaryText,
                  ),
                  8.width,
                  Text(
                    'Skipped',
                    style: TextStyle(color: theme.MprimaryText, fontSize: 13),
                  ),
                ],
              ),
            ),
          ];
        },
        child: Obx(() {
          final currentStatus = controller.jobStatus.value;
          Color bg = const Color(0xFFF3E8FF); // purple
          Color border = const Color(0xFFE9D5FF);
          Color text = const Color(0xFF6B21A8);

          if (currentStatus.toLowerCase() == 'waiting' ||
              currentStatus.toLowerCase() == 'pending') {
            bg = Colors.yellow.shade700.withOpacity(0.2);
            border = Colors.yellow.shade700.withOpacity(0.5);
            text = Colors.yellow.shade700;
          } else if (currentStatus == 'Scheduled') {
            bg = const Color(0xFFE0F2FE); // blue
            border = const Color(0xFFBAE6FD);
            text = const Color(0xFF0369A1);
          } else if (currentStatus == 'Skipped') {
            bg = const Color(0xFFFEE2E2); // red
            border = const Color(0xFFFECACA);
            text = const Color(0xFFB91C1C);
          }

          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  currentStatus,
                  style: TextStyle(
                    fontSize: 12,
                    color: text,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.keyboard_arrow_down, size: 14, color: text),
              ],
            ),
          );
        }),
      ),
    );
  }
}
