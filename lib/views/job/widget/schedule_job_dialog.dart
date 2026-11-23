// import 'package:day_done/configure/app_style.dart';
// import 'package:day_done/configure/theme_helper.dart';
// import 'package:day_done/controller/owner/job/jobs_controller.dart';
// import 'package:day_done/controller/owner/job/job_details_controller.dart';
// import 'package:day_done/extenstion/size_box.dart';
// import 'package:day_done/widget/custom_button.dart';
// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:intl/intl.dart';

// class ScheduleJobDialog extends StatefulWidget {
//   final JobDetailsController controller;
//   const ScheduleJobDialog({super.key, required this.controller});

//   @override
//   State<ScheduleJobDialog> createState() => _ScheduleJobDialogState();
// }

// class _ScheduleJobDialogState extends State<ScheduleJobDialog> {
//   DateTime? selectedDate;
//   DateTime? selectedEndDate;
//   TimeOfDay? selectedTime;
//   List<String> selectedEmployeeIds = [];
//   bool isLoading = false;

//   bool showEndDate = false;
//   bool noTimeRequired = false;
//   bool isRecurring = false;
//   String recurringFrequency = 'Daily';
//   DateTime? recurringEndDate;

//   @override
//   void initState() {
//     super.initState();
//     final job = widget.controller.jobData.value;
//     if (job != null) {
//       selectedDate = job.scheduledAt;
//       selectedEndDate = job.endDate;
//       showEndDate = job.endDate != null;

//       isRecurring = job.isRecurring;
//       if (isRecurring || job.noTimeRequired == true) {
//         noTimeRequired = true;
//         selectedTime = null;
//       } else {
//         noTimeRequired = false;
//         if (job.scheduledAt != null) {
//           selectedTime = TimeOfDay.fromDateTime(job.scheduledAt!);
//         }
//       }
//       recurringFrequency = job.recurringFrequency;
//       if (recurringFrequency.isEmpty) {
//         recurringFrequency = 'Daily';
//       } else {
//         final lower = recurringFrequency.toLowerCase();
//         if (lower.contains('day')) {
//           recurringFrequency = 'Daily';
//         } else if (lower.contains('week')) {
//           recurringFrequency = 'Weekly';
//         } else if (lower.contains('month')) {
//           recurringFrequency = 'Monthly';
//         } else {
//           recurringFrequency = 'Daily';
//         }
//       }
//       recurringEndDate = job.recurringEndDate;

//       if (job.assignedEmployees != null && job.assignedEmployees!.isNotEmpty) {
//         selectedEmployeeIds = job.assignedEmployees!.cast<String>().toList();
//       }
//     }
//   }

//   Future<void> _pickDate() async {
//     final theme = ThemeConfig(context);
//     final job = widget.controller.jobData.value;
//     DateTime minDate = DateTime(2000);
//     DateTime maxDate = DateTime(2100);

//     if (job != null && job.flexibleDateStart != null) {
//       minDate = job.flexibleDateStart!;
//     }
//     if (job != null && job.flexibleDateEnd != null) {
//       maxDate = job.flexibleDateEnd!;
//       if (maxDate.isBefore(minDate)) maxDate = minDate;
//     }

//     DateTime initDate = selectedDate ?? DateTime.now();
//     if (initDate.isBefore(minDate)) initDate = minDate;
//     if (initDate.isAfter(maxDate)) initDate = maxDate;

//     final picked = await showDatePicker(
//       context: context,
//       initialDate: initDate,
//       firstDate: minDate,
//       lastDate: maxDate,
//       builder: (context, child) {
//         final colorScheme = theme.isDarkMode
//             ? ColorScheme.dark(
//                 primary: theme.activeColor,
//                 onPrimary: Colors.white,
//                 surface: theme.McardBackground,
//                 onSurface: theme.MprimaryText,
//               )
//             : ColorScheme.light(
//                 primary: theme.activeColor,
//                 onPrimary: Colors.white,
//                 surface: Colors.white,
//                 onSurface: theme.MprimaryText,
//               );

//         return Theme(
//           data: Theme.of(context).copyWith(
//             colorScheme: colorScheme,
//             datePickerTheme: DatePickerThemeData(
//               backgroundColor: theme.McardBackground,
//             ),
//           ),
//           child: child!,
//         );
//       },
//     );
//     if (picked != null) {
//       setState(() {
//         selectedDate = picked;
//         if (selectedEndDate != null && selectedEndDate!.isBefore(picked)) {
//           selectedEndDate = null;
//         }
//       });
//     }
//   }

//   Future<void> _pickEndDate() async {
//     final theme = ThemeConfig(context);
//     final job = widget.controller.jobData.value;
//     DateTime minDate = selectedDate ?? DateTime.now();
//     DateTime maxDate = DateTime(2100);

//     if (job != null && job.flexibleDateEnd != null) {
//       maxDate = job.flexibleDateEnd!;
//       if (maxDate.isBefore(minDate)) maxDate = minDate;
//     }

//     DateTime initDate =
//         selectedEndDate != null && !selectedEndDate!.isBefore(minDate)
//         ? selectedEndDate!
//         : minDate;
//     if (initDate.isAfter(maxDate)) initDate = maxDate;

//     final picked = await showDatePicker(
//       context: context,
//       initialDate: initDate,
//       firstDate: minDate,
//       lastDate: maxDate,
//       builder: (context, child) {
//         final colorScheme = theme.isDarkMode
//             ? ColorScheme.dark(
//                 primary: theme.activeColor,
//                 onPrimary: Colors.white,
//                 surface: theme.McardBackground,
//                 onSurface: theme.MprimaryText,
//               )
//             : ColorScheme.light(
//                 primary: theme.activeColor,
//                 onPrimary: Colors.white,
//                 surface: Colors.white,
//                 onSurface: theme.MprimaryText,
//               );

//         return Theme(
//           data: Theme.of(context).copyWith(
//             colorScheme: colorScheme,
//             datePickerTheme: DatePickerThemeData(
//               backgroundColor: theme.McardBackground,
//             ),
//           ),
//           child: child!,
//         );
//       },
//     );
//     if (picked != null) {
//       setState(() {
//         selectedEndDate = picked;
//       });
//     }
//   }

//   Future<void> _pickRecurringEndDate() async {
//     final theme = ThemeConfig(context);
//     final minDate = selectedDate ?? DateTime.now();
//     final picked = await showDatePicker(
//       context: context,
//       initialDate:
//           recurringEndDate != null && !recurringEndDate!.isBefore(minDate)
//           ? recurringEndDate!
//           : minDate,
//       firstDate: minDate,
//       lastDate: DateTime(2100),
//       builder: (context, child) {
//         final colorScheme = theme.isDarkMode
//             ? ColorScheme.dark(
//                 primary: theme.activeColor,
//                 onPrimary: Colors.white,
//                 surface: theme.McardBackground,
//                 onSurface: theme.MprimaryText,
//               )
//             : ColorScheme.light(
//                 primary: theme.activeColor,
//                 onPrimary: Colors.white,
//                 surface: Colors.white,
//                 onSurface: theme.MprimaryText,
//               );

//         return Theme(
//           data: Theme.of(context).copyWith(
//             colorScheme: colorScheme,
//             datePickerTheme: DatePickerThemeData(
//               backgroundColor: theme.McardBackground,
//             ),
//           ),
//           child: child!,
//         );
//       },
//     );
//     if (picked != null) {
//       setState(() {
//         recurringEndDate = picked;
//       });
//     }
//   }

//   Future<void> _pickTime() async {
//     final theme = ThemeConfig(context);
//     final time = await showTimePicker(
//       context: context,
//       initialTime: selectedTime ?? TimeOfDay.now(),
//       builder: (context, child) {
//         final colorScheme = theme.isDarkMode
//             ? ColorScheme.dark(
//                 primary: theme.activeColor,
//                 onPrimary: Colors.white,
//                 secondary: theme.activeColor,
//                 onSecondary: Colors.white,
//                 surface: theme.McardBackground,
//                 onSurface: theme.MprimaryText,
//               )
//             : ColorScheme.light(
//                 primary: theme.activeColor,
//                 onPrimary: Colors.white,
//                 secondary: theme.activeColor,
//                 onSecondary: Colors.white,
//                 surface: Colors.white,
//                 onSurface: theme.MprimaryText,
//               );

//         return Theme(
//           data: Theme.of(context).copyWith(
//             colorScheme: colorScheme,
//             timePickerTheme: TimePickerThemeData(
//               backgroundColor: theme.McardBackground,
//               dayPeriodColor: WidgetStateColor.resolveWith((states) {
//                 if (states.contains(WidgetState.selected)) {
//                   return theme.activeColor;
//                 }
//                 return Colors.transparent;
//               }),
//               dayPeriodTextColor: WidgetStateColor.resolveWith((states) {
//                 if (states.contains(WidgetState.selected)) {
//                   return Colors.white;
//                 }
//                 return theme.MprimaryText;
//               }),
//               dayPeriodBorderSide: BorderSide(color: theme.activeColor),
//             ),
//           ),
//           child: child!,
//         );
//       },
//     );
//     if (time != null) {
//       setState(() {
//         selectedTime = time;
//         noTimeRequired = false;
//       });
//     }
//   }

//   List<Map<String, String>> _getConflictingJobsForEmployees(
//     List<String> employeeIds,
//     DateTime? date,
//     DateTime? endDate,
//   ) {
//     if (date == null) return [];

//     if (!Get.isRegistered<JobsController>()) return [];
//     final jobsController = Get.find<JobsController>();

//     final newStart = DateTime(date.year, date.month, date.day);
//     final newEnd = endDate != null
//         ? DateTime(endDate.year, endDate.month, endDate.day)
//         : newStart;

//     final List<Map<String, String>> conflictingJobs = [];

//     for (var jobItem in jobsController.allJobs) {
//       final currentJobId = widget.controller.jobData.value?.id;
//       if (jobItem.id == currentJobId || jobItem.jobid == currentJobId) {
//         continue;
//       }

//       final status = jobItem.status.toLowerCase();
//       if (status == 'completed' ||
//           status == 'cancelled' ||
//           status == 'declined' ||
//           status == 'skipped') {
//         continue;
//       }

//       final isAssigned = (jobItem.assignedEmployees ?? []).any(
//         (e) => employeeIds.contains(e),
//       );
//       if (!isAssigned) continue;
//       if (jobItem.scheduledAt == null) continue;

//       final existingStart = DateTime(
//         jobItem.scheduledAt!.year,
//         jobItem.scheduledAt!.month,
//         jobItem.scheduledAt!.day,
//       );
//       final existingEnd = jobItem.endDate != null
//           ? DateTime(
//               jobItem.endDate!.year,
//               jobItem.endDate!.month,
//               jobItem.endDate!.day,
//             )
//           : existingStart;

//       final isOverlapping =
//           (newStart.isBefore(existingEnd) ||
//               newStart.isAtSameMomentAs(existingEnd)) &&
//           (existingStart.isBefore(newEnd) ||
//               existingStart.isAtSameMomentAs(newEnd));

//       if (isOverlapping) {
//         final ref = jobItem.jobReference.isNotEmpty
//             ? jobItem.jobReference
//             : (jobItem.id.isNotEmpty ? jobItem.id : 'Job');
//         final dateStr = DateFormat('dd/MM/yyyy').format(existingStart);
//         conflictingJobs.add({'reference': ref, 'date': dateStr});
//       }
//     }
//     return conflictingJobs;
//   }

//   Future<bool?> _showSchedulingConflictsDialog(
//     List<Map<String, String>> conflicts,
//   ) async {
//     return showDialog<bool>(
//       context: context,
//       builder: (context) {
//         return AlertDialog(
//           shape: RoundedRectangleBorder(
//             borderRadius: BorderRadius.circular(12),
//           ),
//           title: Row(
//             children: [
//               const Icon(Icons.warning_amber_rounded, color: Colors.orange),
//               const SizedBox(width: 8),
//               const Text("Scheduling Conflicts"),
//             ],
//           ),
//           content: Column(
//             mainAxisSize: MainAxisSize.min,
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               const Text(
//                 "The following jobs conflict with this schedule:",
//                 style: TextStyle(fontWeight: FontWeight.w500),
//               ),
//               const SizedBox(height: 12),
//               ...conflicts
//                   .take(5)
//                   .map(
//                     (c) => Padding(
//                       padding: const EdgeInsets.only(bottom: 4),
//                       child: Text("• ${c['reference']} on ${c['date']}"),
//                     ),
//                   ),
//               if (conflicts.length > 5)
//                 Padding(
//                   padding: const EdgeInsets.only(top: 4),
//                   child: Text("...and ${conflicts.length - 5} more."),
//                 ),
//             ],
//           ),
//           actions: [
//             TextButton(
//               onPressed: () => Navigator.of(context).pop(false),
//               child: const Text(
//                 "Go Back",
//                 style: TextStyle(color: Colors.grey),
//               ),
//             ),
//             ElevatedButton(
//               onPressed: () => Navigator.of(context).pop(true),
//               style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
//               child: const Text("Save Anyway"),
//             ),
//           ],
//         );
//       },
//     );
//   }

//   Future<void> _save() async {
//     if (selectedEmployeeIds.isEmpty) {
//       Get.snackbar(
//         "Missing Required Fields",
//         "Please select at least one employee.",
//         backgroundColor: Colors.red.shade600,
//         colorText: Colors.white,
//         snackPosition: SnackPosition.TOP,
//         margin: const EdgeInsets.all(16),
//       );
//       return;
//     }

//     if (isRecurring && recurringEndDate == null) {
//       Get.snackbar(
//         "Missing Required Fields",
//         "Please select an end date for the recurring schedule.",
//         backgroundColor: Colors.red.shade600,
//         colorText: Colors.white,
//         snackPosition: SnackPosition.TOP,
//         margin: const EdgeInsets.all(16),
//       );
//       return;
//     }

//     if (selectedDate != null && !noTimeRequired && selectedTime == null) {
//       Get.snackbar(
//         "Missing Required Fields",
//         "Please select a scheduled time.",
//         backgroundColor: Colors.red.shade600,
//         colorText: Colors.white,
//         snackPosition: SnackPosition.TOP,
//         margin: const EdgeInsets.all(16),
//       );
//       return;
//     }

//     if (selectedDate != null) {
//       final conflicts = _getConflictingJobsForEmployees(
//         selectedEmployeeIds,
//         selectedDate,
//         selectedEndDate,
//       );

//       if (conflicts.isNotEmpty) {
//         final saveAnyway = await _showSchedulingConflictsDialog(conflicts);
//         if (saveAnyway != true) {
//           return; // Abort save
//         }
//       }
//     }

//     setState(() => isLoading = true);

//     try {
//       final Map<String, dynamic> payload = {
//         'assignedEmployees': selectedEmployeeIds,
//       };

//       if (selectedDate != null) {
//         final hour = noTimeRequired ? 0 : (selectedTime?.hour ?? 0);
//         final minute = noTimeRequired ? 0 : (selectedTime?.minute ?? 0);
//         final finalDate = DateTime(
//           selectedDate!.year,
//           selectedDate!.month,
//           selectedDate!.day,
//           hour,
//           minute,
//         );
//         final finalEndDate = showEndDate && selectedEndDate != null
//             ? DateTime(
//                 selectedEndDate!.year,
//                 selectedEndDate!.month,
//                 selectedEndDate!.day,
//                 23,
//                 59,
//                 59,
//               )
//             : null;

//         payload['scheduledAt'] = finalDate;
//         payload['scheduledDate'] = DateFormat('yyyy-MM-dd').format(finalDate);
//         payload['noDateRequired'] = false;
//         payload['noTimeRequired'] = noTimeRequired;
//         payload['endDate'] = finalEndDate;

//         // Match web side: update status to scheduled when a date is set
//         payload['status'] = 'scheduled';

//         payload['isRecurring'] = isRecurring;
//         payload['recurringFrequency'] = isRecurring ? recurringFrequency : '';
//         payload['recurringEndDate'] = isRecurring && recurringEndDate != null
//             ? recurringEndDate!.toIso8601String().split('T')[0]
//             : null;
//         payload['recurringInterval'] = 1;
//         payload['recurringDays'] = [];
//       }

//       await widget.controller.db
//           .collection('jobs')
//           .doc(widget.controller.jobId.value)
//           .update(payload);

//       final currentJob = widget.controller.jobData.value;
//       if (currentJob != null) {
//         final updatedJob = selectedDate != null
//             ? currentJob.copyWith(
//                 scheduledAt: payload['scheduledAt'] as DateTime,
//                 endDate: payload['endDate'] as DateTime?,
//                 assignedEmployees: selectedEmployeeIds,
//                 status: 'scheduled',
//                 noDateRequired: false,
//                 noTimeRequired: noTimeRequired,
//                 isRecurring: isRecurring,
//                 recurringFrequency: isRecurring ? recurringFrequency : '',
//                 recurringEndDate: isRecurring ? recurringEndDate : null,
//               )
//             : currentJob.copyWith(assignedEmployees: selectedEmployeeIds);
//         widget.controller.jobData.value = updatedJob;
//         widget.controller.jobData.refresh();
//       }

//       Get.back();
//       Get.snackbar(
//         "Success",
//         selectedDate != null
//             ? "Job scheduled successfully."
//             : "Employees assigned successfully.",
//         backgroundColor: Colors.green,
//         colorText: Colors.white,
//       );

//       if (isRecurring && selectedDate != null) {
//         final jobToUse = widget.controller.jobData.value;
//         if (jobToUse != null &&
//             jobToUse.seriesId.isEmpty &&
//             jobToUse.status.toLowerCase() == 'scheduled') {
//           await widget.controller.createRecurringSeriesForJob(jobToUse);
//         }
//       }
//     } catch (e) {
//       Get.snackbar(
//         "Error",
//         "Failed to save: $e",
//         backgroundColor: Colors.red,
//         colorText: Colors.white,
//       );
//     } finally {
//       if (mounted) setState(() => isLoading = false);
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final theme = ThemeConfig(context);
//     final isRecurringReadOnly =
//         widget.controller.jobData.value?.seriesId.isNotEmpty ?? false;

//     return Dialog(
//       backgroundColor: theme.McardBackground,
//       shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
//       child: Padding(
//         padding: const EdgeInsets.all(20),
//         child: SingleChildScrollView(
//           child: Column(
//             mainAxisSize: MainAxisSize.min,
//             crossAxisAlignment: CrossAxisAlignment.start,
//             children: [
//               Text(
//                 "Schedule Job",
//                 style: AppStyle.tx16W500White.copyWith(
//                   fontSize: 18,
//                   color: theme.MprimaryText,
//                   fontWeight: FontWeight.bold,
//                 ),
//               ),
//               16.height,

//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   Text(
//                     "Start Date",
//                     style: TextStyle(color: theme.MsecondaryText, fontSize: 13),
//                   ),
//                   if (!showEndDate)
//                     GestureDetector(
//                       onTap: () => setState(() => showEndDate = true),
//                       child: Text(
//                         "+ Add Finish Date",
//                         style: TextStyle(
//                           color: theme.activeColor,
//                           fontSize: 13,
//                           fontWeight: FontWeight.w600,
//                         ),
//                       ),
//                     ),
//                 ],
//               ),
//               8.height,
//               InkWell(
//                 onTap: _pickDate,
//                 child: Container(
//                   padding: const EdgeInsets.symmetric(
//                     horizontal: 12,
//                     vertical: 14,
//                   ),
//                   decoration: BoxDecoration(
//                     border: Border.all(color: theme.MstrokeColor),
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                   child: Row(
//                     children: [
//                       Icon(
//                         Icons.calendar_today,
//                         size: 20,
//                         color: theme.MsecondaryText,
//                       ),
//                       8.width,
//                       Text(
//                         selectedDate != null
//                             ? DateFormat('dd MMM yyyy').format(selectedDate!)
//                             : "Select date",
//                         style: TextStyle(color: theme.MprimaryText),
//                       ),
//                     ],
//                   ),
//                 ),
//               ),

//               if (showEndDate) ...[
//                 16.height,
//                 Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                   children: [
//                     Text(
//                       "Finish Date",
//                       style: TextStyle(
//                         color: theme.MsecondaryText,
//                         fontSize: 13,
//                       ),
//                     ),
//                     GestureDetector(
//                       onTap: () => setState(() {
//                         showEndDate = false;
//                         selectedEndDate = null;
//                       }),
//                       child: Text(
//                         "Remove",
//                         style: TextStyle(
//                           color: Colors.red,
//                           fontSize: 13,
//                           fontWeight: FontWeight.w500,
//                         ),
//                       ),
//                     ),
//                   ],
//                 ),
//                 8.height,
//                 InkWell(
//                   onTap: _pickEndDate,
//                   child: Container(
//                     padding: const EdgeInsets.symmetric(
//                       horizontal: 12,
//                       vertical: 14,
//                     ),
//                     decoration: BoxDecoration(
//                       border: Border.all(color: theme.MstrokeColor),
//                       borderRadius: BorderRadius.circular(8),
//                     ),
//                     child: Row(
//                       children: [
//                         Icon(
//                           Icons.calendar_today_outlined,
//                           size: 20,
//                           color: theme.MsecondaryText,
//                         ),
//                         8.width,
//                         Text(
//                           selectedEndDate != null
//                               ? DateFormat(
//                                   'dd MMM yyyy',
//                                 ).format(selectedEndDate!)
//                               : "Select finish date",
//                           style: TextStyle(color: theme.MprimaryText),
//                         ),
//                       ],
//                     ),
//                   ),
//                 ),
//               ],

//               if (!isRecurring) ...[
//                 16.height,
//                 Row(
//                   mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                   children: [
//                     Text(
//                       "Time",
//                       style: TextStyle(color: theme.MsecondaryText, fontSize: 13),
//                     ),
//                     Row(
//                       children: [
//                         Checkbox(
//                           value: noTimeRequired,
//                           onChanged: (val) {
//                             final newVal = val ?? false;
//                             setState(() {
//                               noTimeRequired = newVal;
//                               if (newVal) selectedTime = null;
//                             });
//                             if (!newVal && selectedTime == null) {
//                               _pickTime();
//                             }
//                           },
//                           activeColor: theme.activeColor,
//                           visualDensity: VisualDensity.compact,
//                         ),
//                         Text(
//                           "No time is required",
//                           style: TextStyle(
//                             color: theme.MprimaryText,
//                             fontSize: 13,
//                           ),
//                         ),
//                       ],
//                     ),
//                   ],
//                 ),
//                 if (!noTimeRequired) ...[
//                   4.height,
//                   InkWell(
//                     onTap: _pickTime,
//                     child: Container(
//                       padding: const EdgeInsets.symmetric(
//                         horizontal: 12,
//                         vertical: 14,
//                       ),
//                       decoration: BoxDecoration(
//                         border: Border.all(color: theme.MstrokeColor),
//                         borderRadius: BorderRadius.circular(8),
//                       ),
//                       child: Row(
//                         children: [
//                           Icon(
//                             Icons.access_time,
//                             size: 20,
//                             color: theme.MsecondaryText,
//                           ),
//                           8.width,
//                           Text(
//                             selectedTime != null
//                                 ? selectedTime!.format(context)
//                                 : "Select time",
//                             style: TextStyle(color: theme.MprimaryText),
//                           ),
//                         ],
//                       ),
//                     ),
//                   ),
//                 ],
//               ],

//               16.height,
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   Text(
//                     "Recurring Job",
//                     style: TextStyle(
//                       color: theme.MprimaryText,
//                       fontSize: 14,
//                       fontWeight: FontWeight.w600,
//                     ),
//                   ),
//                   Switch(
//                     value: isRecurring,
//                     onChanged: isRecurringReadOnly
//                         ? null
//                         : (val) {
//                       setState(() {
//                         isRecurring = val;
//                         if (val) {
//                           noTimeRequired = true;
//                           selectedTime = null;
//                         } else {
//                           final job = widget.controller.jobData.value;
//                           noTimeRequired = job?.noTimeRequired ?? false;
//                         }
//                       });
//                     },
//                     activeThumbColor: theme.activeColor,
//                   ),
//                 ],
//               ),
//               if (isRecurring) ...[
//                 8.height,
//                 Container(
//                   padding: const EdgeInsets.all(12),
//                   decoration: BoxDecoration(
//                     color: theme.MstrokeColor.withOpacity(0.3),
//                     borderRadius: BorderRadius.circular(8),
//                   ),
//                   child: Column(
//                     crossAxisAlignment: CrossAxisAlignment.start,
//                     children: [
//                       Text(
//                         "Frequency",
//                         style: TextStyle(
//                           color: theme.MsecondaryText,
//                           fontSize: 12,
//                         ),
//                       ),
//                       4.height,
//                       Container(
//                         padding: const EdgeInsets.symmetric(horizontal: 12),
//                         decoration: BoxDecoration(
//                           color: theme.McardBackground,
//                           border: Border.all(color: theme.MstrokeColor),
//                           borderRadius: BorderRadius.circular(8),
//                         ),
//                         child: DropdownButtonHideUnderline(
//                           child: DropdownButton<String>(
//                             value: recurringFrequency,
//                             isExpanded: true,
//                             dropdownColor: theme.McardBackground,
//                             items: ['Daily', 'Weekly', 'Monthly'].map((
//                               String value,
//                             ) {
//                               return DropdownMenuItem<String>(
//                                 value: value,
//                                 child: Text(
//                                   value,
//                                   style: TextStyle(color: theme.MprimaryText),
//                                 ),
//                               );
//                             }).toList(),
//                             onChanged: isRecurringReadOnly
//                                 ? null
//                                 : (val) {
//                                     if (val != null)
//                                       setState(() => recurringFrequency = val);
//                                   },
//                           ),
//                         ),
//                       ),
//                       12.height,
//                       Text(
//                         "Recurring End Date *",
//                         style: TextStyle(
//                           color: theme.MsecondaryText,
//                           fontSize: 12,
//                         ),
//                       ),
//                       4.height,
//                       InkWell(
//                         onTap: isRecurringReadOnly ? null : _pickRecurringEndDate,
//                         child: Container(
//                           padding: const EdgeInsets.symmetric(
//                             horizontal: 12,
//                             vertical: 14,
//                           ),
//                           decoration: BoxDecoration(
//                             color: theme.McardBackground,
//                             border: Border.all(color: theme.MstrokeColor),
//                             borderRadius: BorderRadius.circular(8),
//                           ),
//                           child: Row(
//                             children: [
//                               Icon(
//                                 Icons.event_busy,
//                                 size: 20,
//                                 color: theme.MsecondaryText,
//                               ),
//                               8.width,
//                               Text(
//                                 recurringEndDate != null
//                                     ? DateFormat(
//                                         'dd MMM yyyy',
//                                       ).format(recurringEndDate!)
//                                     : "Select recurring end date",
//                                 style: TextStyle(color: theme.MprimaryText),
//                               ),
//                             ],
//                           ),
//                         ),
//                       ),
//                     ],
//                   ),
//                 ),
//               ],

//               16.height,
//               Text(
//                 "Employees *",
//                 style: TextStyle(color: theme.MsecondaryText, fontSize: 13),
//               ),
//               8.height,
//               Container(
//                 width: double.infinity,
//                 padding: const EdgeInsets.symmetric(
//                   horizontal: 12,
//                   vertical: 8,
//                 ),
//                 decoration: BoxDecoration(
//                   border: Border.all(color: theme.MstrokeColor),
//                   borderRadius: BorderRadius.circular(8),
//                 ),
//                 child: widget.controller.employees.isEmpty
//                     ? Text(
//                         "No employees available",
//                         style: TextStyle(color: theme.MsecondaryText),
//                       )
//                     : Wrap(
//                         spacing: 8,
//                         runSpacing: 8,
//                         children: widget.controller.employees.map((emp) {
//                           final id = emp['id'] as String;
//                           final name =
//                               emp['fullName'] ?? emp['name'] ?? "Unknown";
//                           final isSelected = selectedEmployeeIds.contains(id);
//                           return FilterChip(
//                             label: Text(
//                               name,
//                               style: TextStyle(
//                                 color: isSelected
//                                     ? Colors.white
//                                     : theme.MprimaryText,
//                                 fontSize: 13,
//                               ),
//                             ),
//                             selected: isSelected,
//                             selectedColor: theme.activeColor,
//                             checkmarkColor: Colors.white,
//                             backgroundColor: theme.McardBackground,
//                             shape: RoundedRectangleBorder(
//                               borderRadius: BorderRadius.circular(20),
//                               side: BorderSide(
//                                 color: isSelected
//                                     ? theme.activeColor
//                                     : theme.MstrokeColor,
//                               ),
//                             ),
//                             onSelected: (bool selected) {
//                               setState(() {
//                                 if (selected) {
//                                   selectedEmployeeIds.add(id);
//                                 } else {
//                                   selectedEmployeeIds.remove(id);
//                                 }
//                               });
//                             },
//                           );
//                         }).toList(),
//                       ),
//               ),
//               24.height,
//               Row(
//                 children: [
//                   Expanded(
//                     child: CustomButton(
//                       text: "Cancel",
//                       onTap: () => Get.back(),
//                       height: 48,
//                       borderRadius: BorderRadius.circular(8),
//                       boxColor: Colors.transparent,
//                       textColor: theme.MprimaryText,
//                       border: Border.all(color: theme.MstrokeColor),
//                     ),
//                   ),
//                   16.width,
//                   Expanded(
//                     child: CustomButton(
//                       text: "Save",
//                       isLoading: isLoading,
//                       onTap: _save,
//                       height: 48,
//                       borderRadius: BorderRadius.circular(8),
//                       colors: [theme.activeColor, theme.activeColor],
//                     ),
//                   ),
//                 ],
//               ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
