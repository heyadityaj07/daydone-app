import 'package:day_done/model/schedule_clash.dart';
import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/interactive_tour_controller.dart';
import 'package:day_done/controller/owner/job/job_details_controller.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/widget/check_box.dart';
import 'package:day_done/widget/custom_button.dart';
import 'package:day_done/widget/custom_dropdown.dart';
import 'package:day_done/widget/custom_textform_field.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class DetailsTabView extends StatelessWidget {
  const DetailsTabView({super.key});

  String _mapFrequencyToUI(String frequency) {
    switch (frequency.toLowerCase()) {
      case 'daily':
      case 'days':
        return "Days";
      case 'weekly':
      case 'weeks':
        return "Weeks";
      case 'monthly':
      case 'months':
        return "Months";
      case 'yearly':
      case 'years':
        return "Years";
      default:
        return "Weeks";
    }
  }

  String _mapEndConditionToUI(String condition) {
    switch (condition.toLowerCase()) {
      case 'on specific date':
      case 'on date':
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

  List<String> _getAvailableAddresses(Map<String, dynamic> customer) {
    final List<String> addresses = [];

    final primaryAddr =
        customer['address'] ?? customer['customerAddress'] ?? '';
    if (primaryAddr.toString().isNotEmpty) {
      addresses.add(primaryAddr.toString());
    }

    if (customer['addresses'] != null && customer['addresses'] is List) {
      for (var addr in customer['addresses']) {
        if (addr.toString().isNotEmpty &&
            !addresses.contains(addr.toString())) {
          addresses.add(addr.toString());
        }
      }
    }

    if (customer['sites'] != null && customer['sites'] is List) {
      for (var site in customer['sites']) {
        String siteAddr = '';
        if (site is String) {
          siteAddr = site;
        } else if (site is Map) {
          siteAddr = site['address'] ?? '';
        }
        if (siteAddr.isNotEmpty && !addresses.contains(siteAddr)) {
          addresses.add(siteAddr);
        }
      }
    }

    if (customer['properties'] != null) {
      final props = customer['properties'];
      if (props is List) {
        for (var prop in props) {
          if (prop is Map && prop['address'] != null) {
            String addr = prop['address'].toString();
            if (addr.isNotEmpty && !addresses.contains(addr)) {
              addresses.add(addr);
            }
          }
        }
      } else if (props is Map) {
        props.forEach((key, value) {
          if (value is Map && value['address'] != null) {
            String addr = value['address'].toString();
            if (addr.isNotEmpty && !addresses.contains(addr)) {
              addresses.add(addr);
            }
          }
        });
      }
    }

    return addresses;
  }

  String _getRecurrenceSummary(HomeJobModel job) {
    final interval = job.recurringInterval ?? 1;
    final freq = job.recurringFrequency.toLowerCase();

    String freqStr = '';
    if (freq == 'daily' || freq == 'days') {
      freqStr = interval == 1 ? 'Day' : 'Days';
    } else if (freq == 'weekly' || freq == 'weeks') {
      freqStr = interval == 1 ? 'Week' : 'Weeks';
    } else if (freq == 'biweekly') {
      return 'Every 2 Weeks';
    } else if (freq == 'monthly' || freq == 'months') {
      freqStr = interval == 1 ? 'Month' : 'Months';
    } else if (freq == 'yearly' || freq == 'years') {
      freqStr = interval == 1 ? 'Year' : 'Years';
    } else if (freq == 'quarterly') {
      return 'Every 3 Months';
    } else {
      freqStr = freq;
    }

    // Add day list if weekly
    String daysStr = '';
    if ((freq == 'weekly' || freq == 'weeks') &&
        job.recurringDays != null &&
        job.recurringDays!.isNotEmpty) {
      final List<String> shortDays = [];
      final Map<String, String> shortDayMap = {
        '1': 'Mon',
        'monday': 'Mon',
        'mon': 'Mon',
        '2': 'Tue',
        'tuesday': 'Tue',
        'tue': 'Tue',
        '3': 'Wed',
        'wednesday': 'Wed',
        'wed': 'Wed',
        '4': 'Thu',
        'thursday': 'Thu',
        'thu': 'Thu',
        '5': 'Fri',
        'friday': 'Fri',
        'fri': 'Fri',
        '6': 'Sat',
        'saturday': 'Sat',
        'sat': 'Sat',
        '7': 'Sun',
        'sunday': 'Sun',
        'sun': 'Sun',
        '0': 'Sun',
      };
      for (var d in job.recurringDays!) {
        final key = d.toString().toLowerCase().trim();
        if (shortDayMap.containsKey(key)) {
          shortDays.add(shortDayMap[key]!);
        }
      }
      if (shortDays.isNotEmpty) {
        daysStr = ' on ${shortDays.join(', ')}';
      }
    }

    return 'Every $interval $freqStr$daysStr';
  }

  Widget _buildSiteVisitDetailsView(
    BuildContext context,
    JobDetailsController c,
    ThemeConfig theme,
    HomeJobModel job,
    Map<String, dynamic> customer,
    String customerName,
    String email,
    String phone,
    String initial,
    String address,
    bool isLocked,
  ) {
    final siteVisitScheduleDate = job.effectiveScheduledDate;
    final siteVisitTimeLabel =
        siteVisitScheduleDate != null &&
            (siteVisitScheduleDate.hour != 0 ||
                siteVisitScheduleDate.minute != 0 ||
                siteVisitScheduleDate.second != 0)
        ? DateFormat('hh:mm a').format(siteVisitScheduleDate)
        : (job.noTimeRequired ? 'No time required' : 'No Time');

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(0, 8, 0, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Customer Details Card ──────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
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
                  Row(
                    children: [
                      Icon(
                        Icons.person_outline,
                        size: 20,
                        color: theme.MsecondaryText,
                      ),
                      8.width,
                      Text(
                        "Customer Details *",
                        style: AppStyle.tx14W4001111.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ],
                  ),
                  12.height,
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: theme.isDarkMode
                          ? Colors.black12
                          : const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: theme.MstrokeColor),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: const BoxDecoration(
                            color: Color(0xFF8200DB),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            initial,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        14.width,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                customerName,
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: theme.MprimaryText,
                                ),
                              ),
                              if (email.isNotEmpty) ...[
                                6.height,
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
                                        style: TextStyle(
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
                                6.height,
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
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: theme.MsecondaryText,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              if (address.isNotEmpty) ...[
                                6.height,
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.location_on_outlined,
                                      size: 14,
                                      color: theme.MsecondaryText,
                                    ),
                                    8.width,
                                    Expanded(
                                      child: Text(
                                        address,
                                        style: TextStyle(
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
                  ),
                  8.height,
                  Text(
                    "Customer cannot be changed after job creation.",
                    style: TextStyle(color: theme.MsecondaryText, fontSize: 12),
                  ),
                  16.height,
                  Text(
                    "Property Address *",
                    style: AppStyle.tx14W4001111.copyWith(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: theme.MprimaryText,
                    ),
                  ),
                  8.height,
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: theme.isDarkMode
                          ? Colors.black26
                          : const Color(0xFFF9FAFB),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: theme.MstrokeColor),
                    ),
                    child: Text(
                      address.isNotEmpty ? address : 'No address provided',
                      style: TextStyle(
                        fontSize: 14,
                        color: address.isNotEmpty
                            ? theme.MprimaryText
                            : theme.MsecondaryText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          16.height,

          // ── Assigned Employees Card ────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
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
                  Row(
                    children: [
                      Icon(
                        Icons.people_outline,
                        size: 20,
                        color: theme.MprimaryText,
                      ),
                      8.width,
                      Text(
                        "Assigned Employees *",
                        style: AppStyle.tx14W4001111.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ],
                  ),
                  6.height,
                  Text(
                    "Please assign at least one employee (or yourself) to this job",
                    style: TextStyle(fontSize: 12, color: theme.MsecondaryText),
                  ),
                  12.height,
                  GestureDetector(
                    onTap: isLocked
                        ? null
                        : () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (_) =>
                                  _AssignEmployeesSheet(controller: c),
                            );
                          },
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
                            child: c.assignedEmployeeNames.isEmpty
                                ? Text(
                                    "Select team members",
                                    style: TextStyle(
                                      color: theme.MsecondaryText,
                                      fontSize: 14,
                                    ),
                                  )
                                : Wrap(
                                    spacing: 8,
                                    runSpacing: 4,
                                    children: c.assignedEmployeeNames.map((
                                      name,
                                    ) {
                                      final isDark = theme.isDarkMode;
                                      return Chip(
                                        label: Text(
                                          name,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: isDark
                                                ? const Color(0xFFD8B4FE)
                                                : const Color(0xFF8200DB),
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                        backgroundColor: isDark
                                            ? const Color(
                                                0xFF8200DB,
                                              ).withValues(alpha: 0.2)
                                            : const Color(0xFFF3E8FF),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            20,
                                          ),
                                          side: BorderSide(
                                            color: isDark
                                                ? const Color(
                                                    0xFF8200DB,
                                                  ).withValues(alpha: 0.5)
                                                : const Color(0xFFD8B4FE),
                                          ),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 2,
                                        ),
                                        materialTapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      );
                                    }).toList(),
                                  ),
                          ),
                          Icon(
                            Icons.keyboard_arrow_down,
                            color: theme.MsecondaryText,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          16.height,

          // ── Site Visit Schedule Card ───────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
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
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 18,
                        color: Color(0xFF8200DB),
                      ),
                      8.width,
                      Text(
                        "Site Visit Schedule",
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: theme.MprimaryText,
                        ),
                      ),
                      const Spacer(),
                      if (!isLocked)
                        GestureDetector(
                          onTap: () =>
                              _showEditScheduleModal(context, c, theme, job),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3E8FF),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(0xFFD8B4FE),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: const [
                                Icon(
                                  Icons.edit_outlined,
                                  size: 13,
                                  color: Color(0xFF8200DB),
                                ),
                                SizedBox(width: 4),
                                Text(
                                  "Edit",
                                  style: TextStyle(
                                    color: Color(0xFF8200DB),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  16.height,
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Date",
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.MsecondaryText,
                              ),
                            ),
                            6.height,
                            Text(
                              siteVisitScheduleDate != null
                                  ? DateFormat(
                                      'EEE, dd MMM yyyy',
                                    ).format(siteVisitScheduleDate)
                                  : 'No Date',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: theme.MprimaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Time",
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.MsecondaryText,
                              ),
                            ),
                            6.height,
                            Text(
                              siteVisitTimeLabel,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: theme.MprimaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── Notes Card ──────────────────────────────
          Builder(
            builder: (context) {
              final effectiveInternalNotes = job.internalNotes.isNotEmpty
                  ? job.internalNotes
                  : job.siteVisitNotes;
              if (job.customerNotes.isEmpty && effectiveInternalNotes.isEmpty) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(top: 16, left: 16, right: 16),
                child: Container(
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
                      Row(
                        children: [
                          const Icon(
                            Icons.note_alt_outlined,
                            size: 18,
                            color: Color(0xFF8200DB),
                          ),
                          8.width,
                          Text(
                            "Visit Notes",
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: theme.MprimaryText,
                            ),
                          ),
                        ],
                      ),
                      if (effectiveInternalNotes.isNotEmpty) ...[
                        12.height,
                        Text(
                          "Internal Notes",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: theme.MsecondaryText,
                          ),
                        ),
                        4.height,
                        Text(
                          effectiveInternalNotes,
                          style: TextStyle(
                            fontSize: 13,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ],
                      if (job.customerNotes.isNotEmpty) ...[
                        12.height,
                        Text(
                          "Customer Notes",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: theme.MsecondaryText,
                          ),
                        ),
                        4.height,
                        Text(
                          job.customerNotes,
                          style: TextStyle(
                            fontSize: 13,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _showEditScheduleModal(
    BuildContext context,
    JobDetailsController c,
    ThemeConfig theme,
    HomeJobModel job,
  ) {
    final effectiveScheduleDate = job.effectiveScheduledDate;
    DateTime selectedDate = effectiveScheduleDate ?? DateTime.now();
    TimeOfDay? selectedTime;
    if (job.scheduledTime != null && job.scheduledTime!.isNotEmpty) {
      try {
        final parts = job.scheduledTime!.split(':');
        selectedTime = TimeOfDay(
          hour: int.parse(parts[0]),
          minute: int.parse(parts[1]),
        );
      } catch (_) {}
    } else if (effectiveScheduleDate != null && !job.noTimeRequired) {
      selectedTime = TimeOfDay.fromDateTime(effectiveScheduleDate);
    }
    final Rx<DateTime> dateObs = selectedDate.obs;
    final Rx<TimeOfDay?> timeObs = Rx<TimeOfDay?>(selectedTime);
    final RxBool noTimeObs = job.noTimeRequired.obs;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
            16.height,
            Row(
              children: [
                const Icon(
                  Icons.calendar_today_outlined,
                  color: Color(0xFF8200DB),
                  size: 20,
                ),
                8.width,
                Text(
                  "Edit Site Visit Schedule",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: theme.MprimaryText,
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(ctx),
                  icon: Icon(
                    Icons.close,
                    color: theme.MsecondaryText,
                    size: 20,
                  ),
                ),
              ],
            ),
            const Divider(),
            12.height,
            Text(
              "Date *",
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: theme.MprimaryText,
              ),
            ),
            8.height,
            Obx(
              () => InkWell(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: dateObs.value,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2040),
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
                          dialogTheme: DialogThemeData(
                            backgroundColor: theme.McardBackground,
                          ),
                        ),
                        child: child!,
                      );
                    },
                  );
                  if (picked != null) dateObs.value = picked;
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: theme.MstrokeColor),
                    color: theme.MprimaryBackground,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.calendar_month_outlined,
                        size: 18,
                        color: theme.MsecondaryText,
                      ),
                      10.width,
                      Text(
                        DateFormat('EEE, dd MMM yyyy').format(dateObs.value),
                        style: TextStyle(
                          fontSize: 14,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            16.height,
            Obx(
              () => CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  "No time required",
                  style: TextStyle(color: theme.MprimaryText, fontSize: 14),
                ),
                value: noTimeObs.value,
                activeColor: const Color(0xFF8200DB),
                checkboxShape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                side: BorderSide(
                  color: theme.isDarkMode ? Colors.white38 : theme.MstrokeColor,
                ),
                onChanged: (val) => noTimeObs.value = val ?? false,
              ),
            ),
            Obx(() {
              if (noTimeObs.value) return const SizedBox.shrink();
              final time = timeObs.value ?? const TimeOfDay(hour: 9, minute: 0);
              final timeStr =
                  "${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}";
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Time *",
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: theme.MprimaryText,
                    ),
                  ),
                  8.height,
                  InkWell(
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: context,
                        initialTime: time,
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
                              dialogTheme: DialogThemeData(
                                backgroundColor: theme.McardBackground,
                              ),
                            ),
                            child: child!,
                          );
                        },
                      );
                      if (picked != null) timeObs.value = picked;
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: theme.MstrokeColor),
                        color: theme.MprimaryBackground,
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.access_time,
                            size: 18,
                            color: theme.MsecondaryText,
                          ),
                          10.width,
                          Text(
                            timeStr,
                            style: TextStyle(
                              fontSize: 14,
                              color: theme.MprimaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  16.height,
                ],
              );
            }),
            16.height,
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF8200DB),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                onPressed: () {
                  final d = dateObs.value;
                  final noTime = noTimeObs.value;
                  DateTime schedAt;
                  String timeStr = '';
                  if (noTime) {
                    schedAt = DateTime(d.year, d.month, d.day);
                  } else {
                    final t =
                        timeObs.value ?? const TimeOfDay(hour: 9, minute: 0);
                    schedAt = DateTime(
                      d.year,
                      d.month,
                      d.day,
                      t.hour,
                      t.minute,
                    );
                    timeStr =
                        "${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}";
                  }
                  c.updateSiteVisitSchedule(
                    date: schedAt,
                    time: timeStr,
                    noTimeRequired: noTime,
                  );
                  Navigator.pop(ctx);
                },
                child: const Text(
                  "Save Schedule",
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecurringDetailsCard(
    BuildContext context,
    ThemeConfig theme,
    HomeJobModel job,
  ) {
    final repeats = _getRecurrenceSummary(job);
    final startDateStr = job.scheduledAt != null
        ? DateFormat('dd-MM-yyyy').format(job.scheduledAt!)
        : 'N/A';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.sync, size: 20, color: theme.MprimaryText),
              8.width,
              Text(
                "Recurring Details",
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: theme.MprimaryText,
                ),
              ),
            ],
          ),
          20.height,
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Repeats",
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.MsecondaryText,
                      ),
                    ),
                    4.height,
                    Text(
                      repeats,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: theme.MprimaryText,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Start Date",
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.MsecondaryText,
                      ),
                    ),
                    4.height,
                    Text(
                      startDateStr,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: theme.MprimaryText,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "End Date",
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.MsecondaryText,
                      ),
                    ),
                    4.height,
                    Text(
                      job.recurringEndDate != null
                          ? DateFormat(
                              'dd-MM-yyyy',
                            ).format(job.recurringEndDate!)
                          : (job.recurringEndCondition.toLowerCase() == 'never'
                                ? 'Never'
                                : 'N/A'),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: theme.MprimaryText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecurringOptions(
    BuildContext context,
    ThemeConfig theme,
    HomeJobModel job,
    JobDetailsController c,
  ) {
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
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionLabel("Start Date *", theme),
                    8.height,
                    CustomTextformField(
                      readOnly: true,
                      onTap: c.isJobLocked || job.seriesId.isNotEmpty
                          ? null
                          : () async {
                              DateTime initial =
                                  job.scheduledAt ?? DateTime.now();
                              final date = await showDatePicker(
                                context: context,
                                initialDate: initial,
                                firstDate: DateTime(2000),
                                lastDate: DateTime(2100),
                                builder: (context, child) {
                                  final pickerColor = job.isSiteVisit
                                      ? const Color(0xFF8200DB)
                                      : primary;
                                  return Theme(
                                    data: Theme.of(context).copyWith(
                                      colorScheme: theme.isDarkMode
                                          ? ColorScheme.dark(
                                              primary: pickerColor,
                                              onPrimary: Colors.white,
                                              surface: theme.McardBackground,
                                              onSurface: theme.MprimaryText,
                                            )
                                          : ColorScheme.light(
                                              primary: pickerColor,
                                              onPrimary: Colors.white,
                                              surface: theme.McardBackground,
                                              onSurface: theme.MprimaryText,
                                            ),
                                      dialogTheme: DialogThemeData(
                                        backgroundColor: theme.McardBackground,
                                      ),
                                    ),
                                    child: child!,
                                  );
                                },
                              );
                              if (date != null) {
                                c.jobData.value = c.jobData.value!.copyWith(
                                  scheduledAt: date,
                                );
                                c.markUnsavedChange('scheduledAt', date);
                                c.markUnsavedChange(
                                  'scheduledDate',
                                  DateFormat('yyyy-MM-dd').format(date),
                                );
                              }
                            },
                      controller: TextEditingController(
                        text: job.scheduledAt != null
                            ? DateFormat('dd-MM-yyyy').format(job.scheduledAt!)
                            : "Select date",
                      ),
                      hintText: "Select date",
                      suffix: Icon(
                        Icons.calendar_today_outlined,
                        size: 18,
                        color: theme.MsecondaryText,
                      ),
                    ),
                    16.height,
                    _buildSectionLabel("Repeat every", theme),
                    8.height,
                    Row(
                      children: [
                        Expanded(
                          flex: 1,
                          child: TextFormField(
                            initialValue:
                                (job.recurringInterval == null ||
                                    job.recurringInterval.toString().isEmpty ||
                                    job.recurringInterval.toString() == "0" ||
                                    job.recurringInterval.toString() == "null")
                                ? "1"
                                : job.recurringInterval.toString(),
                            keyboardType: TextInputType.number,
                            readOnly: job.seriesId.isNotEmpty,
                            onChanged: (val) {
                              int parsed = int.tryParse(val) ?? 1;
                              c.jobData.value = c.jobData.value!.copyWith(
                                recurringInterval: parsed.toString(),
                              );
                              c.updateJobFields({'recurringInterval': parsed});
                            },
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
                                borderSide: BorderSide(
                                  color: theme.MstrokeColor,
                                ),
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
                            items: const ["Days", "Weeks", "Months", "Years"],
                            value: job.recurringFrequency.isNotEmpty
                                ? _mapFrequencyToUI(job.recurringFrequency)
                                : "Weeks",
                            onChanged: job.seriesId.isNotEmpty
                                ? null
                                : (val) {
                                    String backendFreq = (val ?? "Weeks")
                                        .toLowerCase();
                                    c.jobData.value = c.jobData.value!.copyWith(
                                      recurringFrequency: backendFreq,
                                    );
                                    c.updateJobFields({
                                      'recurringFrequency': backendFreq,
                                    });
                                  },
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              16.height,
              Container(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionLabel("Ends", theme),
                    8.height,
                    CustomDropdownField(
                      items: const [
                        "Never",
                        "On specific date",
                        "After a number of times",
                      ],
                      value: _mapEndConditionToUI(job.recurringEndCondition),
                      onChanged: job.seriesId.isNotEmpty
                          ? null
                          : (val) {
                              String backendCondition = 'never';
                              if (val == 'On specific date') {
                                backendCondition = 'date';
                              } else if (val == 'After a number of times') {
                                backendCondition = 'times';
                              }

                              c.jobData.value = c.jobData.value!.copyWith(
                                recurringEndCondition: backendCondition,
                              );
                              c.updateJobFields({
                                'recurringEndCondition': backendCondition,
                              });
                            },
                    ),
                    if (_mapEndConditionToUI(job.recurringEndCondition) ==
                        "On specific date")
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          8.height,
                          CustomTextformField(
                            readOnly: true,
                            onTap: job.seriesId.isNotEmpty
                                ? null
                                : () async {
                                    final DateTime minDate =
                                        job.scheduledAt ?? DateTime.now();
                                    DateTime initial =
                                        job.recurringEndDate ??
                                        minDate.add(const Duration(days: 30));
                                    if (initial.isBefore(minDate)) {
                                      initial = minDate;
                                    }
                                    final DateTime? picked =
                                        await showDatePicker(
                                          context: context,
                                          initialDate: initial,
                                          firstDate: minDate,
                                          lastDate: DateTime(2101),
                                        );
                                    if (picked != null) {
                                      c.jobData.value = c.jobData.value!
                                          .copyWith(recurringEndDate: picked);
                                      c.updateJobFields({
                                        'recurringEndDate': picked
                                            .toIso8601String()
                                            .split('T')[0],
                                      });
                                    }
                                  },
                            hintText: job.recurringEndDate == null
                                ? "Select date"
                                : DateFormat(
                                    'dd/MM/yyyy',
                                  ).format(job.recurringEndDate!),
                            suffix: Icon(
                              Icons.calendar_today_outlined,
                              size: 18,
                              color: theme.MsecondaryText,
                            ),
                          ),
                        ],
                      )
                    else if (_mapEndConditionToUI(job.recurringEndCondition) ==
                        "After a number of times")
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          8.height,
                          TextFormField(
                            initialValue: job.recurringOccurrences.toString(),
                            keyboardType: TextInputType.number,
                            readOnly: job.seriesId.isNotEmpty,
                            onChanged: (val) {
                              int parsed = int.tryParse(val) ?? 1;
                              c.jobData.value = c.jobData.value!.copyWith(
                                recurringOccurrences: parsed,
                              );
                              c.updateJobFields({
                                'recurringTimes': parsed,
                                'recurringOccurrences': parsed,
                              });
                            },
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
                                borderSide: BorderSide(
                                  color: theme.MstrokeColor,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: const BorderSide(color: primary),
                              ),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
          16.height,
          if (_mapFrequencyToUI(job.recurringFrequency) == "Weeks")
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionLabel("Repeat on", theme),
                8.height,
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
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
                        bool selected =
                            job.recurringDays?.contains(dayInt.toString()) ??
                            false;
                        return GestureDetector(
                          onTap: job.seriesId.isNotEmpty
                              ? null
                              : () {
                                  List<String> currentDays = List.from(
                                    job.recurringDays ?? [],
                                  );
                                  if (currentDays.contains(dayInt.toString())) {
                                    currentDays.remove(dayInt.toString());
                                  } else {
                                    currentDays.add(dayInt.toString());
                                  }
                                  c.jobData.value = c.jobData.value!.copyWith(
                                    recurringDays: currentDays,
                                  );
                                  c.updateJobFields({
                                    'recurringDays': currentDays
                                        .map((e) => int.parse(e))
                                        .toList(),
                                  });
                                },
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
                                color: selected ? primary : theme.MstrokeColor,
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
                      }).toList(),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildSectionLabel(String text, ThemeConfig theme) {
    return Text(
      text,
      style: AppStyle.tx14W4001111.copyWith(
        color: theme.MprimaryText,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.find<JobDetailsController>();
    final theme = ThemeConfig(context);

    return Obx(() {
      final job = c.jobData.value;
      if (job == null) {
        return const Center(child: Text('No job details available'));
      }

      final isLocked = c.isJobLocked;

      final customer = c.customerData;
      final customerName =
          customer['fullName'] ?? customer['name'] ?? job.customerName;
      final email = customer['email'] as String? ?? '';
      final phone =
          (customer['phone'] ?? customer['phoneNumber'] ?? '') as String;
      final initial = customerName.isNotEmpty
          ? customerName[0].toUpperCase()
          : '?';

      final displayPropertyAddress = job.propertyAddress.isNotEmpty
          ? job.propertyAddress
          : (job.customerAddress.isNotEmpty
                ? job.customerAddress
                : (customer['address'] as String? ?? ''));

      final address = displayPropertyAddress;

      if (job.isSiteVisit) {
        return _buildSiteVisitDetailsView(
          context,
          c,
          theme,
          job,
          customer,
          customerName,
          email,
          phone,
          initial,
          address,
          isLocked,
        );
      }

      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(0, 8, 0, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Job Status Selector ─────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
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
                    _buildAddJobStatusDropdown(context, c, theme, job),
                  ],
                ),
              ),
            ),
            16.height,

            // ── Customer Details ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.person_outline,
                        size: 20,
                        color: theme.MsecondaryText,
                      ),
                      8.width,
                      Expanded(
                        child: _buildSectionLabel("Customer Details *", theme),
                      ),
                    ],
                  ),
                  8.height,
                  Container(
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
                            style: AppStyle.tx16W500White.copyWith(
                              fontSize: 20,
                            ),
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
                  ),
                ],
              ),
            ),
            12.height,
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                "Customer cannot be changed after job creation.",
                style: AppStyle.tx14W4001111.copyWith(
                  fontSize: 12,
                  color: theme.MsecondaryText,
                ),
              ),
            ),
            16.height,

            // ── Property Address & Work Order ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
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
                              child: _buildSectionLabel(
                                "Property Address *",
                                theme,
                              ),
                            ),
                          ],
                        ),
                        8.height,
                        _PropertyAddressPicker(
                          controller: c,
                          theme: theme,
                          isLocked: isLocked,
                        ),
                      ],
                    ),
                  ),
                  12.width,
                  // Expanded(
                  //   child: Column(
                  //     crossAxisAlignment: CrossAxisAlignment.start,
                  //     children: [
                  //       Row(
                  //         children: [
                  //           Icon(
                  //             Icons.document_scanner,
                  //             size: 16,
                  //             color: theme.MsecondaryText,
                  //           ),
                  //           8.width,
                  //           Expanded(
                  //             child: _buildSectionLabel(
                  //               c.tenantData['jobsRequireWorkOrderNumbers'] ==
                  //                       true
                  //                   ? 'Work Order Number'
                  //                   : 'Job Reference',
                  //               theme,
                  //             ),
                  //           ),
                  //         ],
                  //       ),
                  //       8.height,
                  //       CustomTextformField(
                  //         readOnly: isLocked,
                  //         controller: TextEditingController(
                  //           text:
                  //               c.tenantData['jobsRequireWorkOrderNumbers'] ==
                  //                   true
                  //               ? job.worksOrder
                  //               : (job.jobReference.isNotEmpty
                  //                     ? job.jobReference
                  //                     : job.worksOrder),
                  //         ),
                  //         onChanged: (val) {
                  //           if (c.tenantData['jobsRequireWorkOrderNumbers'] ==
                  //               true) {
                  //             c.markUnsavedChange('worksOrder', val);
                  //           } else {
                  //             c.markUnsavedChange('jobReference', val);
                  //           }
                  //         },
                  //         hintText:
                  //             c.tenantData['jobsRequireWorkOrderNumbers'] ==
                  //                 true
                  //             ? "Enter work order number (optional)"
                  //             : "Enter job reference (optional)",
                  //       ),
                  //     ],
                  //   ),
                  // ),
                ],
              ),
            ),
            16.height,

            // ── Assigned Employees Card ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                key: Get.isRegistered<InteractiveTourController>()
                    ? InteractiveTourController.to.ownerSelectionKey
                    : null,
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
                      ],
                    ),
                    6.height,
                    Text(
                      "Assign team members to this job (enforced when scheduling)",
                      style: AppStyle.tx14W4001111.copyWith(
                        fontSize: 12,
                        color: theme.MsecondaryText,
                      ),
                    ),
                    12.height,
                    GestureDetector(
                      onTap: isLocked
                          ? null
                          : () {
                              showModalBottomSheet(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: Colors.transparent,
                                builder: (_) =>
                                    _AssignEmployeesSheet(controller: c),
                              );
                            },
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
                              child: c.assignedEmployeeNames.isEmpty
                                  ? Text(
                                      "Select team members",
                                      style: AppStyle.tx14W4001111.copyWith(
                                        color: theme.MsecondaryText,
                                      ),
                                    )
                                  : Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      children: c.assignedEmployeeNames.map((
                                        name,
                                      ) {
                                        final isSiteVisit =
                                            c.jobData.value?.isSiteVisit ==
                                            true;
                                        final memberChipColor = isSiteVisit
                                            ? const Color(0xFF8200DB)
                                            : primary;
                                        return Chip(
                                          label: Text(
                                            name,
                                            style: AppStyle.tx14W4001111
                                                .copyWith(
                                                  fontSize: 11,
                                                  color:
                                                      (theme.isDarkMode &&
                                                          isSiteVisit)
                                                      ? const Color(0xFFD8B4FE)
                                                      : memberChipColor,
                                                ),
                                          ),
                                          backgroundColor: memberChipColor
                                              .withValues(
                                                alpha: theme.isDarkMode
                                                    ? 0.2
                                                    : 0.1,
                                              ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                            side: BorderSide(
                                              color:
                                                  (theme.isDarkMode &&
                                                      isSiteVisit)
                                                  ? const Color(
                                                      0xFF8200DB,
                                                    ).withValues(alpha: 0.5)
                                                  : memberChipColor,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 4,
                                            vertical: 2,
                                          ),
                                          materialTapTargetSize:
                                              MaterialTapTargetSize.shrinkWrap,
                                        );
                                      }).toList(),
                                    ),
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
            ),
            16.height,

            // ── Scheduling Card ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: GestureDetector(
                onTap: () {
                  // showDialog(
                  //   context: context,
                  //   builder: (_) => ScheduleJobDialog(controller: c),
                  // );
                },
                child: Container(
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
                        ],
                      ),
                      12.height,
                      Row(
                        children: [
                          CustomCheckBox(
                            isChecked: job.noDateRequired,
                            onTap: isLocked
                                ? () {}
                                : () {
                                    final newValue = !job.noDateRequired;
                                    c.jobData.value = c.jobData.value!.copyWith(
                                      noDateRequired: newValue,
                                      noTimeRequired: newValue
                                          ? true
                                          : job.noTimeRequired,
                                    );
                                    c.markUnsavedChange(
                                      'noDateRequired',
                                      newValue,
                                    );
                                    if (newValue) {
                                      c.markUnsavedChange(
                                        'noTimeRequired',
                                        true,
                                      );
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
                      if (!job.noDateRequired) ...[
                        16.height,
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildSectionLabel("Scheduled Date", theme),
                                  8.height,
                                  Container(
                                    key:
                                        Get.isRegistered<
                                          InteractiveTourController
                                        >()
                                        ? InteractiveTourController
                                              .to
                                              .dateSelectionKey
                                        : null,
                                    child: CustomTextformField(
                                      readOnly: true,
                                      onTap: isLocked
                                          ? null
                                          : () async {
                                              bool isTour =
                                                  Get.isRegistered<
                                                    InteractiveTourController
                                                  >() &&
                                                  InteractiveTourController
                                                          .to
                                                          .isActive
                                                          .value ==
                                                      true;
                                              DateTime firstAllowed = isTour
                                                  ? DateTime.now()
                                                  : DateTime(2000);
                                              DateTime lastAllowed = isTour
                                                  ? DateTime.now()
                                                  : (job.endDate ??
                                                        DateTime(2100));

                                              DateTime initial =
                                                  job.scheduledAt ??
                                                  DateTime.now();
                                              if (initial.isAfter(
                                                lastAllowed,
                                              )) {
                                                initial = lastAllowed;
                                              }

                                              final date = await showDatePicker(
                                                context: context,
                                                initialDate: initial,
                                                firstDate: firstAllowed,
                                                lastDate: lastAllowed,
                                                builder: (context, child) {
                                                  final pickerColor =
                                                      job.isSiteVisit
                                                      ? const Color(0xFF8200DB)
                                                      : primary;
                                                  return Theme(
                                                    data: Theme.of(context).copyWith(
                                                      colorScheme:
                                                          theme.isDarkMode
                                                          ? ColorScheme.dark(
                                                              primary:
                                                                  pickerColor,
                                                              onPrimary:
                                                                  Colors.white,
                                                              surface: theme
                                                                  .McardBackground,
                                                              onSurface: theme
                                                                  .MprimaryText,
                                                            )
                                                          : ColorScheme.light(
                                                              primary:
                                                                  pickerColor,
                                                              onPrimary:
                                                                  Colors.white,
                                                              surface: theme
                                                                  .McardBackground,
                                                              onSurface: theme
                                                                  .MprimaryText,
                                                            ),
                                                      dialogTheme: DialogThemeData(
                                                        backgroundColor: theme
                                                            .McardBackground,
                                                      ),
                                                    ),
                                                    child: child!,
                                                  );
                                                },
                                              );
                                              if (date != null) {
                                                c.jobData.value = c
                                                    .jobData
                                                    .value!
                                                    .copyWith(
                                                      scheduledAt: date,
                                                    );
                                                c.markUnsavedChange(
                                                  'scheduledAt',
                                                  date,
                                                );
                                                c.markUnsavedChange(
                                                  'scheduledDate',
                                                  DateFormat(
                                                    'yyyy-MM-dd',
                                                  ).format(date),
                                                );
                                              }
                                            },
                                      controller: TextEditingController(
                                        text: job.scheduledAt != null
                                            ? DateFormat(
                                                'dd-MM-yyyy',
                                              ).format(job.scheduledAt!)
                                            : "Select date",
                                      ),
                                      hintText: "Select date",
                                      suffix:
                                          job.scheduledAt != null && !isLocked
                                          ? GestureDetector(
                                              onTap: () {
                                                c.clearScheduledDate();
                                              },
                                              child: Icon(
                                                Icons.clear,
                                                size: 18,
                                                color: theme.MsecondaryText,
                                              ),
                                            )
                                          : Icon(
                                              Icons.calendar_today_outlined,
                                              size: 18,
                                              color: theme.MsecondaryText,
                                            ),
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
                                    onTap: isLocked
                                        ? null
                                        : () async {
                                            DateTime firstAllowed =
                                                job.scheduledAt ??
                                                DateTime(2000);
                                            DateTime lastAllowed = DateTime(
                                              2100,
                                            );

                                            DateTime initial =
                                                job.endDate ??
                                                (job.scheduledAt ??
                                                    DateTime.now());
                                            if (initial.isBefore(firstAllowed))
                                              initial = firstAllowed;

                                            final date = await showDatePicker(
                                              context: context,
                                              initialDate: initial,
                                              firstDate: firstAllowed,
                                              lastDate: lastAllowed,
                                              builder: (context, child) {
                                                final pickerColor =
                                                    job.isSiteVisit
                                                    ? const Color(0xFF8200DB)
                                                    : primary;
                                                return Theme(
                                                  data: Theme.of(context).copyWith(
                                                    colorScheme:
                                                        theme.isDarkMode
                                                        ? ColorScheme.dark(
                                                            primary:
                                                                pickerColor,
                                                            onPrimary:
                                                                Colors.white,
                                                            surface: theme
                                                                .McardBackground,
                                                            onSurface: theme
                                                                .MprimaryText,
                                                          )
                                                        : ColorScheme.light(
                                                            primary:
                                                                pickerColor,
                                                            onPrimary:
                                                                Colors.white,
                                                            surface: theme
                                                                .McardBackground,
                                                            onSurface: theme
                                                                .MprimaryText,
                                                          ),
                                                    dialogTheme:
                                                        DialogThemeData(
                                                          backgroundColor: theme
                                                              .McardBackground,
                                                        ),
                                                  ),
                                                  child: child!,
                                                );
                                              },
                                            );
                                            if (date != null) {
                                              c.updateJobFields({
                                                'endDate': date,
                                              });
                                            }
                                          },
                                    controller: TextEditingController(
                                      text: job.endDate != null
                                          ? DateFormat(
                                              'dd-MM-yyyy',
                                            ).format(job.endDate!)
                                          : "Select date",
                                    ),
                                    hintText: "Select date",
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
                              isChecked: job.noTimeRequired,
                              onTap: () {
                                final newValue = !job.noTimeRequired;
                                if (newValue) {
                                  c.jobData.value = c.jobData.value!.copyWith(
                                    noTimeRequired: newValue,
                                    scheduledTime: 'N/A:--',
                                  );
                                  if (job.scheduledEndTime != null) {
                                    c.markUnsavedChange('scheduledEndTime', '');
                                  }
                                  c.markUnsavedChange(
                                    'noTimeRequired',
                                    newValue,
                                  );
                                  c.markUnsavedChange(
                                    'scheduledTime',
                                    'N/A:--',
                                  );
                                } else {
                                  c.jobData.value = c.jobData.value!.copyWith(
                                    noTimeRequired: newValue,
                                  );
                                  c.markUnsavedChange(
                                    'noTimeRequired',
                                    newValue,
                                  );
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
                        if (!job.noTimeRequired) ...[
                          16.height,
                          _buildSectionLabel("Scheduled Time", theme),
                          8.height,
                          CustomTextformField(
                            readOnly: true,
                            onTap: isLocked
                                ? null
                                : () async {
                                    final picked = await showTimePicker(
                                      context: context,
                                      initialTime: job.scheduledAt != null
                                          ? TimeOfDay.fromDateTime(
                                              job.scheduledAt!,
                                            )
                                          : TimeOfDay.now(),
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
                                            textButtonTheme:
                                                TextButtonThemeData(
                                                  style: TextButton.styleFrom(
                                                    foregroundColor: primary,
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
                                                      return primary;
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
                                                    color: primary,
                                                  ),
                                            ),
                                          ),
                                          child: child!,
                                        );
                                      },
                                    );
                                    if (picked != null) {
                                      final now =
                                          job.scheduledAt ?? DateTime.now();
                                      final newDate = DateTime(
                                        now.year,
                                        now.month,
                                        now.day,
                                        picked.hour,
                                        picked.minute,
                                      );
                                      final formattedTime = DateFormat(
                                        'HH:mm',
                                      ).format(newDate);
                                      c.jobData.value = c.jobData.value!
                                          .copyWith(
                                            scheduledAt: newDate,
                                            scheduledTime: formattedTime,
                                          );
                                      c.markUnsavedChange(
                                        'scheduledAt',
                                        newDate,
                                      );
                                      c.markUnsavedChange(
                                        'scheduledTime',
                                        formattedTime,
                                      );
                                    }
                                  },
                            controller: TextEditingController(
                              text:
                                  (job.scheduledTime == null ||
                                      job.scheduledTime!.isEmpty ||
                                      job.scheduledTime == 'N/A' ||
                                      job.scheduledTime == 'N/A:--')
                                  ? "Select time"
                                  : job.scheduledTime!,
                            ),
                            hintText: "Select time",
                            suffix:
                                (job.scheduledTime != null &&
                                    job.scheduledTime!.isNotEmpty &&
                                    job.scheduledTime != 'N/A' &&
                                    job.scheduledTime != 'N/A:--' &&
                                    !isLocked)
                                ? GestureDetector(
                                    onTap: () {
                                      c.clearScheduledTime();
                                    },
                                    child: Icon(
                                      Icons.clear,
                                      size: 18,
                                      color: theme.MsecondaryText,
                                    ),
                                  )
                                : Icon(
                                    Icons.keyboard_arrow_down,
                                    color: theme.MsecondaryText,
                                  ),
                          ),
                          if (!job.isSiteVisit) ...[
                            16.height,
                            _buildSectionLabel("Finish Time (Optional)", theme),
                            8.height,
                            CustomTextformField(
                              readOnly: true,
                              onTap: isLocked
                                  ? null
                                  : () async {
                                      final current = minutesOfDay(
                                        job.scheduledEndTime,
                                      );
                                      final picked = await showTimePicker(
                                        context: context,
                                        initialTime: current == null
                                            ? TimeOfDay.now()
                                            : TimeOfDay(
                                                hour: current ~/ 60,
                                                minute: current % 60,
                                              ),
                                      );
                                      if (picked == null) return;
                                      c.markUnsavedChange(
                                        'scheduledEndTime',
                                        '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}',
                                      );
                                    },
                              controller: TextEditingController(
                                text:
                                    minutesOfDay(job.scheduledEndTime) == null
                                    ? "Select time"
                                    : job.scheduledEndTime!,
                              ),
                              hintText: "Select time",
                              suffix:
                                  minutesOfDay(job.scheduledEndTime) != null &&
                                      !isLocked
                                  ? GestureDetector(
                                      onTap: () => c.markUnsavedChange(
                                        'scheduledEndTime',
                                        '',
                                      ),
                                      child: Icon(
                                        Icons.clear,
                                        size: 18,
                                        color: theme.MsecondaryText,
                                      ),
                                    )
                                  : Icon(
                                      Icons.keyboard_arrow_down,
                                      color: theme.MsecondaryText,
                                    ),
                            ),
                          ],
                        ],
                      ],
                      14.height,
                      // A customer can only choose a date after a quote exists. The
                      // quote acceptance flow reads this existing flexible-date flag.
                      Builder(
                        builder: (context) {
                          final hasQuote =
                              job.hasQuote ||
                              (job.quoteMode.isNotEmpty &&
                                  job.quoteMode != 'none');
                          final canChooseStartDate = hasQuote && !isLocked;
                          final disabledColor = theme.MdisabledText;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Divider(color: theme.MstrokeColor, height: 32),
                              GestureDetector(
                                onTap: canChooseStartDate
                                    ? () => c.markUnsavedChange(
                                        'flexibleDateEnabled',
                                        !job.flexibleDateEnabled,
                                      )
                                    : null,
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: Checkbox(
                                        value: job.flexibleDateEnabled,
                                        onChanged: canChooseStartDate
                                            ? (value) => c.markUnsavedChange(
                                                'flexibleDateEnabled',
                                                value ?? false,
                                              )
                                            : null,
                                        activeColor: primary,
                                        side: BorderSide(
                                          color: canChooseStartDate
                                              ? theme.MsecondaryText
                                              : disabledColor,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                      ),
                                    ),
                                    8.width,
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.calendar_today_outlined,
                                                size: 15,
                                                color: canChooseStartDate
                                                    ? theme.MsecondaryText
                                                    : disabledColor,
                                              ),
                                              5.width,
                                              Expanded(
                                                child: Text(
                                                  'Allow customer to choose start date when accepting quotation',
                                                  style: TextStyle(
                                                    fontSize: 13,
                                                    fontWeight: FontWeight.w500,
                                                    color: canChooseStartDate
                                                        ? theme.MprimaryText
                                                        : disabledColor,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          if (!hasQuote) ...[
                                            4.height,
                                            Text(
                                              'Create a quotation from the Pricing tab to enable customer date selection.',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: disabledColor,
                                              ),
                                            ),
                                          ],

                                          if (job.flexibleDateEnabled) ...[
                                            16.height,
                                            Builder(
                                              builder: (context) {
                                                final start =
                                                    job.flexibleDateStart;
                                                final end = job.flexibleDateEnd;
                                                final isDark = theme.isDarkMode;

                                                return Container(
                                                  padding: const EdgeInsets.all(
                                                    12,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: isDark
                                                        ? const Color(
                                                            0xFF1E3A8A,
                                                          ).withOpacity(0.15)
                                                        : const Color(
                                                            0xFFEFF6FF,
                                                          ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          10,
                                                        ),
                                                    border: Border.all(
                                                      color: isDark
                                                          ? const Color(
                                                              0xFF3B82F6,
                                                            ).withOpacity(0.3)
                                                          : const Color(
                                                              0xFFBFDBFE,
                                                            ),
                                                    ),
                                                  ),
                                                  child: Row(
                                                    children: [
                                                      Expanded(
                                                        child: Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            RichText(
                                                              text: TextSpan(
                                                                text:
                                                                    "Earliest Start Date ",
                                                                style: TextStyle(
                                                                  fontSize: 12,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w500,
                                                                  color: theme
                                                                      .MprimaryText,
                                                                ),
                                                                children: const [
                                                                  TextSpan(
                                                                    text: "*",
                                                                    style: TextStyle(
                                                                      color: Colors
                                                                          .red,
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                            6.height,
                                                            GestureDetector(
                                                              onTap: () async {
                                                                final date = await showDatePicker(
                                                                  context:
                                                                      context,
                                                                  initialDate:
                                                                      start ??
                                                                      DateTime.now(),
                                                                  firstDate:
                                                                      DateTime(
                                                                        2000,
                                                                      ),
                                                                  lastDate:
                                                                      DateTime(
                                                                        2100,
                                                                      ),
                                                                  builder:
                                                                      (
                                                                        context,
                                                                        child,
                                                                      ) {
                                                                        final pickerColor =
                                                                            job.isSiteVisit
                                                                            ? const Color(
                                                                                0xFF8200DB,
                                                                              )
                                                                            : primary;
                                                                        return Theme(
                                                                          data:
                                                                              Theme.of(
                                                                                context,
                                                                              ).copyWith(
                                                                                colorScheme: theme.isDarkMode
                                                                                    ? ColorScheme.dark(
                                                                                        primary: pickerColor,
                                                                                        onPrimary: Colors.white,
                                                                                        surface: theme.McardBackground,
                                                                                        onSurface: theme.MprimaryText,
                                                                                      )
                                                                                    : ColorScheme.light(
                                                                                        primary: pickerColor,
                                                                                        onPrimary: Colors.white,
                                                                                        surface: theme.McardBackground,
                                                                                        onSurface: theme.MprimaryText,
                                                                                      ),
                                                                                dialogTheme: DialogThemeData(
                                                                                  backgroundColor: theme.McardBackground,
                                                                                ),
                                                                              ),
                                                                          child:
                                                                              child!,
                                                                        );
                                                                      },
                                                                );
                                                                if (date !=
                                                                    null) {
                                                                  c.markUnsavedChange(
                                                                    'flexibleDateStart',
                                                                    date,
                                                                  );
                                                                  if (end !=
                                                                          null &&
                                                                      end.isBefore(
                                                                        date,
                                                                      )) {
                                                                    c.markUnsavedChange(
                                                                      'flexibleDateEnd',
                                                                      null,
                                                                    );
                                                                  }
                                                                  if (job.endDate !=
                                                                          null &&
                                                                      job.endDate!
                                                                          .isBefore(
                                                                            date,
                                                                          )) {
                                                                    c.markUnsavedChange(
                                                                      'endDate',
                                                                      null,
                                                                    );
                                                                  }
                                                                }
                                                              },
                                                              child: Container(
                                                                padding:
                                                                    const EdgeInsets.symmetric(
                                                                      horizontal:
                                                                          10,
                                                                      vertical:
                                                                          10,
                                                                    ),
                                                                decoration: BoxDecoration(
                                                                  color: isDark
                                                                      ? theme
                                                                            .McardBackground
                                                                      : Colors
                                                                            .white,
                                                                  borderRadius:
                                                                      BorderRadius.circular(
                                                                        8,
                                                                      ),
                                                                  border: Border.all(
                                                                    color:
                                                                        isDark
                                                                        ? theme
                                                                              .MstrokeColor
                                                                        : const Color(
                                                                            0xFFBFDBFE,
                                                                          ),
                                                                  ),
                                                                ),
                                                                child: Row(
                                                                  mainAxisAlignment:
                                                                      MainAxisAlignment
                                                                          .spaceBetween,
                                                                  children: [
                                                                    Text(
                                                                      start !=
                                                                              null
                                                                          ? DateFormat(
                                                                              'dd MMM yyyy',
                                                                            ).format(
                                                                              start,
                                                                            )
                                                                          : "Select Date",
                                                                      style: TextStyle(
                                                                        fontSize:
                                                                            12,
                                                                        color:
                                                                            start !=
                                                                                null
                                                                            ? theme.MprimaryText
                                                                            : theme.MsecondaryText,
                                                                      ),
                                                                    ),
                                                                    Icon(
                                                                      Icons
                                                                          .calendar_today_outlined,
                                                                      size: 14,
                                                                      color:
                                                                          job.isSiteVisit
                                                                          ? const Color(
                                                                              0xFF8200DB,
                                                                            )
                                                                          : (isDark
                                                                                ? primary
                                                                                : Colors.blue),
                                                                    ),
                                                                  ],
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      12.width,
                                                      Expanded(
                                                        child: Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            RichText(
                                                              text: TextSpan(
                                                                text:
                                                                    "Latest Start Date ",
                                                                style: TextStyle(
                                                                  fontSize: 12,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w500,
                                                                  color: theme
                                                                      .MprimaryText,
                                                                ),
                                                                children: const [
                                                                  TextSpan(
                                                                    text: "*",
                                                                    style: TextStyle(
                                                                      color: Colors
                                                                          .red,
                                                                    ),
                                                                  ),
                                                                ],
                                                              ),
                                                            ),
                                                            6.height,
                                                            GestureDetector(
                                                              onTap: () async {
                                                                final firstLimit =
                                                                    start ??
                                                                    DateTime(
                                                                      2000,
                                                                    );
                                                                DateTime
                                                                initDate =
                                                                    end ??
                                                                    (start ??
                                                                        DateTime.now());
                                                                if (initDate
                                                                    .isBefore(
                                                                      firstLimit,
                                                                    )) {
                                                                  initDate =
                                                                      firstLimit;
                                                                }
                                                                final date = await showDatePicker(
                                                                  context:
                                                                      context,
                                                                  initialDate:
                                                                      initDate,
                                                                  firstDate:
                                                                      firstLimit,
                                                                  lastDate:
                                                                      DateTime(
                                                                        2100,
                                                                      ),
                                                                  builder:
                                                                      (
                                                                        context,
                                                                        child,
                                                                      ) {
                                                                        final pickerColor =
                                                                            job.isSiteVisit
                                                                            ? const Color(
                                                                                0xFF8200DB,
                                                                              )
                                                                            : primary;
                                                                        return Theme(
                                                                          data:
                                                                              Theme.of(
                                                                                context,
                                                                              ).copyWith(
                                                                                colorScheme: theme.isDarkMode
                                                                                    ? ColorScheme.dark(
                                                                                        primary: pickerColor,
                                                                                        onPrimary: Colors.white,
                                                                                        surface: theme.McardBackground,
                                                                                        onSurface: theme.MprimaryText,
                                                                                      )
                                                                                    : ColorScheme.light(
                                                                                        primary: pickerColor,
                                                                                        onPrimary: Colors.white,
                                                                                        surface: theme.McardBackground,
                                                                                        onSurface: theme.MprimaryText,
                                                                                      ),
                                                                                dialogTheme: DialogThemeData(
                                                                                  backgroundColor: theme.McardBackground,
                                                                                ),
                                                                              ),
                                                                          child:
                                                                              child!,
                                                                        );
                                                                      },
                                                                );
                                                                if (date !=
                                                                    null) {
                                                                  c.markUnsavedChange(
                                                                    'flexibleDateEnd',
                                                                    date,
                                                                  );
                                                                }
                                                              },
                                                              child: Container(
                                                                padding:
                                                                    const EdgeInsets.symmetric(
                                                                      horizontal:
                                                                          10,
                                                                      vertical:
                                                                          10,
                                                                    ),
                                                                decoration: BoxDecoration(
                                                                  color: isDark
                                                                      ? theme
                                                                            .McardBackground
                                                                      : Colors
                                                                            .white,
                                                                  borderRadius:
                                                                      BorderRadius.circular(
                                                                        8,
                                                                      ),
                                                                  border: Border.all(
                                                                    color:
                                                                        isDark
                                                                        ? theme
                                                                              .MstrokeColor
                                                                        : const Color(
                                                                            0xFFBFDBFE,
                                                                          ),
                                                                  ),
                                                                ),
                                                                child: Row(
                                                                  mainAxisAlignment:
                                                                      MainAxisAlignment
                                                                          .spaceBetween,
                                                                  children: [
                                                                    Text(
                                                                      end != null
                                                                          ? DateFormat(
                                                                              'dd MMM yyyy',
                                                                            ).format(
                                                                              end,
                                                                            )
                                                                          : "Select Date",
                                                                      style: TextStyle(
                                                                        fontSize:
                                                                            12,
                                                                        color:
                                                                            end !=
                                                                                null
                                                                            ? theme.MprimaryText
                                                                            : theme.MsecondaryText,
                                                                      ),
                                                                    ),
                                                                    Icon(
                                                                      Icons
                                                                          .calendar_today_outlined,
                                                                      size: 14,
                                                                      color:
                                                                          job.isSiteVisit
                                                                          ? const Color(
                                                                              0xFF8200DB,
                                                                            )
                                                                          : (isDark
                                                                                ? primary
                                                                                : Colors.blue),
                                                                    ),
                                                                  ],
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                );
                                              },
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),

            if (!job.noDateRequired) ...[
              24.height,
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: job.seriesId.isNotEmpty
                    ? _buildRecurringDetailsCard(context, theme, job)
                    : Container(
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
                                Switch(
                                  value: job.isRecurring,
                                  onChanged: isLocked || job.seriesId.isNotEmpty
                                      ? null
                                      : (val) {
                                          c.jobData.value = c.jobData.value!
                                              .copyWith(isRecurring: val);
                                          c.updateJobFields({
                                            'isRecurring': val,
                                          });
                                        },
                                  activeTrackColor: primary,
                                ),
                              ],
                            ),
                            if (job.isRecurring)
                              _buildRecurringOptions(context, theme, job, c),
                          ],
                        ),
                      ),
              ),
            ],

            // Additional Settings
            if (!(job.noDateRequired))
              Padding(
                padding: const EdgeInsets.only(left: 20.0, right: 20),
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: theme.McardBackground,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: theme.MstrokeColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Additional Settings',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: theme.MprimaryText,
                        ),
                      ),

                      const SizedBox(height: 16),

                      Row(
                        children: [
                          // Bell icon
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: theme.isDarkMode
                                  ? const Color(0xFF1E3A5F)
                                  : const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.notifications_none_rounded,
                              size: 22,
                              color: theme.isDarkMode
                                  ? const Color(0xFF60A5FA)
                                  : const Color(0xFF2563EB),
                            ),
                          ),

                          const SizedBox(width: 12),

                          // Title + description
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '24-Hour Reminder',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w500,
                                    color: theme.MprimaryText,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Send customer a reminder 24h before job',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: theme.MsecondaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),

                          // Switch
                          Switch(
                            value: job.remind24Hrs ?? false,
                            activeThumbColor: theme.switchActiveTrack,
                            inactiveTrackColor: theme.switchInactiveTrack,
                            onChanged: isLocked
                                ? null
                                : (value) {
                                    // Update reactive jobData so Obx rebuilds
                                    // and the switch visually reflects the change
                                    c.jobData.value = c.jobData.value!.copyWith(
                                      remind24Hrs: value,
                                    );
                                    c.markUnsavedChange('remind24Hrs', value);
                                  },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

            if (c.tenantData['features']?['wasteManagementEnabled'] ==
                true) ...[
              16.height,
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  decoration: BoxDecoration(
                    color: theme.McardBackground,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.MstrokeColor),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Builder(
                      builder: (context) {
                        final val = job.requiresWasteManagement;
                        return GestureDetector(
                          onTap: isLocked
                              ? null
                              : () {
                                  c.jobData.value = job.copyWith(
                                    requiresWasteManagement: !val,
                                  );
                                  c.markUnsavedChange(
                                    'requiresWasteManagement',
                                    !val,
                                  );
                                },
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: Checkbox(
                                  value: val,
                                  onChanged: isLocked
                                      ? null
                                      : (v) {
                                          c.jobData.value = job.copyWith(
                                            requiresWasteManagement: v ?? false,
                                          );
                                          c.markUnsavedChange(
                                            'requiresWasteManagement',
                                            v ?? false,
                                          );
                                        },
                                  activeColor: primary,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                              10.width,
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Requires Waste Management",
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: theme.MprimaryText,
                                      ),
                                    ),
                                    2.height,
                                    Text(
                                      "If enabled, waste management details can be recorded for this job.",
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: theme.MsecondaryText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(height: 50),

            // // ── Additional Settings (Description, etc.) ──
            // 24.height,
            // Padding(
            //   padding: const EdgeInsets.symmetric(horizontal: 16),
            //   child: Row(
            //     crossAxisAlignment: CrossAxisAlignment.start,
            //     children: [_buildSectionLabel("Job Description", theme)],
            //   ),
            // ),
            // 8.height,
            // Padding(
            //   padding: const EdgeInsets.symmetric(horizontal: 16),
            //   child: Container(
            //     width: double.infinity,
            //     decoration: BoxDecoration(
            //       color: theme.McardBackground,
            //       borderRadius: BorderRadius.circular(12),
            //       border: Border.all(color: theme.MstrokeColor),
            //     ),
            //     padding: const EdgeInsets.all(16),
            //     child: CustomTextformField(
            //       maxLines: 5,
            //       controller: TextEditingController(text: job.description),
            //       onChanged: (val) {
            //         c.markUnsavedChange('description', val);
            //       },
            //       hintText: "Enter job description",
            //     ),
            //   ),
            // ),
            // if (c.hasUnsavedChanges.value) ...[
            //   16.height,
            //   Padding(
            //     padding: const EdgeInsets.symmetric(horizontal: 16),
            //     child: CustomButton(
            //       text: c.isSavingChanges.value ? "Saving..." : "Save Changes",
            //       onTap: c.isSavingChanges.value
            //           ? null
            //           : () => c.saveUnsavedChanges(),
            //     ),
            //   ),
            // ],
            24.height,
          ],
        ),
      );
    });
  }

  Widget _buildAddJobStatusDropdown(
    BuildContext context,
    JobDetailsController controller,
    ThemeConfig theme,
    var job,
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
        onSelected: (val) async {
          if (controller.isJobFullyPaidAndCompleted) return;

          try {
            if (val == 'Scheduled') {
              final currentJob = controller.jobData.value ?? job;
              final bool missingDate =
                  (!currentJob.noDateRequired &&
                  currentJob.scheduledAt == null);
              final bool missingEmployee =
                  (currentJob.assignedEmployees == null ||
                  currentJob.assignedEmployees!.isEmpty);
              final bool missingTime =
                  (!currentJob.noDateRequired &&
                  !currentJob.noTimeRequired &&
                  (currentJob.scheduledTime == null ||
                      currentJob.scheduledTime!.isEmpty ||
                      currentJob.scheduledTime == 'N/A:--' ||
                      currentJob.scheduledTime == 'N/A'));

              if (missingDate || missingEmployee || missingTime) {
                final List<String> missingFields = [];
                if (missingEmployee) missingFields.add("Assigned Employee");
                if (missingDate) missingFields.add("Scheduled Date");
                if (missingTime) missingFields.add("Scheduled Time");

                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    backgroundColor: theme.McardBackground,
                    title: Text(
                      "Scheduling Required",
                      style: TextStyle(color: theme.MprimaryText),
                    ),
                    content: Text(
                      "Please assign: ${missingFields.join(', ')} before changing status to Scheduled.",
                      style: TextStyle(color: theme.MsecondaryText),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text("OK"),
                      ),
                    ],
                  ),
                );
                return;
              }

              await controller.onScheduleJobTapped(context);
            } else if (val == 'Completed') {
              await controller.completeJobWithProgress(context: context);
            } else {
              await controller.updateStatus(val.toLowerCase());
            }
          } catch (e) {
            debugPrint("Error changing job status from dropdown: $e");
            AppSnackbar().show(
              title: "Error",
              message: "Failed to change status: $e",
              type: SnackType.error,
            );
          }
        },
        itemBuilder: (context) {
          final String currentStatus = (job.status ?? '').toLowerCase();

          PopupMenuItem<String> buildItem(String value, IconData icon) {
            return PopupMenuItem<String>(
              value: value,
              child: Row(
                children: [
                  Icon(icon, size: 16, color: theme.MsecondaryText),
                  8.width,
                  Text(
                    value,
                    style: TextStyle(color: theme.MprimaryText, fontSize: 13),
                  ),
                ],
              ),
            );
          }

          List<PopupMenuItem<String>> items = [];

          if (currentStatus == 'skipped') {
            items.add(buildItem('Scheduled', Icons.calendar_today_outlined));
          } else if (currentStatus == 'waiting') {
            items.add(buildItem('Scheduled', Icons.calendar_today_outlined));
            items.add(buildItem('Completed', Icons.check_circle_outline));
            items.add(buildItem('Skipped', Icons.block_outlined));
          } else if (currentStatus == 'scheduled') {
            items.add(buildItem('Completed', Icons.check_circle_outline));
            items.add(buildItem('Skipped', Icons.block_outlined));
            items.add(buildItem('Waiting', Icons.hourglass_empty_outlined));
          } else {
            // Default for 'created' or other states
            items.add(buildItem('Scheduled', Icons.calendar_today_outlined));
            items.add(buildItem('Waiting', Icons.hourglass_empty_outlined));
            items.add(buildItem('Skipped', Icons.block_outlined));
          }

          return items;
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: controller.getStatusColor(job.status).withValues(alpha: 0.2),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: controller
                  .getStatusColor(job.status)
                  .withValues(alpha: 0.5),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                controller.getStatusLabel(job.status),
                style: TextStyle(
                  fontSize: 12,
                  color: controller.getStatusColor(job.status),
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.keyboard_arrow_down,
                size: 14,
                color: controller.getStatusColor(job.status),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Property Address Picker ──────────────────────────────────────────────────
/// Fully reactive address picker.
/// Reads currentAddress directly from controller so it updates immediately.
/// Always shows a dropdown-style field. Tap is disabled when locked or
/// when there is only one address.
class _PropertyAddressPicker extends StatelessWidget {
  final JobDetailsController controller;
  final ThemeConfig theme;
  final bool isLocked;

  const _PropertyAddressPicker({
    required this.controller,
    required this.theme,
    required this.isLocked,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final job = controller.jobData.value;
      final currentAddress = (job?.propertyAddress.isNotEmpty == true
          ? job!.propertyAddress
          : (job?.customerAddress.isNotEmpty == true
                ? job!.customerAddress
                : (controller.customerData['address']?.toString() ?? '')));

      final addresses = controller.getAvailableCustomerAddresses();
      final canPick = !isLocked && addresses.length > 1;
      final displayAddr = currentAddress.isNotEmpty
          ? currentAddress
          : 'No address on file';

      if (!canPick) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: theme.MstrokeColor),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  displayAddr,
                  style: TextStyle(fontSize: 14, color: theme.MsecondaryText),
                ),
              ),
              if (isLocked)
                Icon(Icons.lock_outline, size: 16, color: theme.MsecondaryText),
            ],
          ),
        );
      }

      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
        decoration: BoxDecoration(
          color: theme.MprimaryBackground,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: theme.MstrokeColor),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            isExpanded: true,
            value: addresses.contains(currentAddress)
                ? currentAddress
                : (addresses.isNotEmpty ? addresses.first : null),
            icon: Icon(
              Icons.keyboard_arrow_down,
              color: theme.MsecondaryText,
              size: 20,
            ),
            dropdownColor: theme.McardBackground,
            style: TextStyle(fontSize: 14, color: theme.MprimaryText),
            items: addresses.map((String val) {
              return DropdownMenuItem<String>(value: val, child: Text(val));
            }).toList(),
            onChanged: (String? newValue) {
              if (newValue != null) {
                // Update reactive jobData immediately
                controller.jobData.value = controller.jobData.value!.copyWith(
                  propertyAddress: newValue,
                  customerAddress: newValue,
                );
                // Persist to Firestore
                controller.updateJobFields({
                  'propertyAddress': newValue,
                  'customerAddress': newValue,
                });
              }
            },
          ),
        ),
      );
    });
  }
}

class _AssignEmployeesSheet extends StatefulWidget {
  final JobDetailsController controller;
  const _AssignEmployeesSheet({required this.controller});
  @override
  State<_AssignEmployeesSheet> createState() => _AssignEmployeesSheetState();
}

class _AssignEmployeesSheetState extends State<_AssignEmployeesSheet> {
  List<String> _selectedIds = [];
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final job = widget.controller.jobData.value;
    if (job != null) {
      _selectedIds = List<String>.from(job.assignedEmployees ?? []);
    }
  }

  Future<void> _save() async {
    final job = widget.controller.jobData.value;
    final currentStatus = (job?.status ?? '').toLowerCase();
    final bool isScheduled = currentStatus == 'scheduled';

    if (_selectedIds.isEmpty && isScheduled) {
      final theme = ThemeConfig(context);
      final isSiteVisit = job?.isSiteVisit == true;
      final primaryActionColor = isSiteVisit
          ? const Color(0xFF8200DB)
          : primary;
      final bool? proceed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: theme.McardBackground,
          title: Text(
            "Unassign Team Members?",
            style: TextStyle(color: theme.MprimaryText),
          ),
          content: Text(
            "Scheduled jobs require at least one assigned team member. Unassigning all team members will change the job status to Waiting.",
            style: TextStyle(color: theme.MsecondaryText),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: primaryActionColor,
              ),
              child: const Text(
                "Proceed",
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      );
      if (proceed != true) return;
    }

    setState(() => _saving = true);
    try {
      final Map<String, dynamic> updates = {
        'assignedEmployees': _selectedIds.toList(),
      };
      if (_selectedIds.isEmpty && isScheduled) {
        updates['status'] = 'waiting';
      }
      await widget.controller.updateJobFields(updates);
      if (mounted) Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final allEmps = widget.controller.employees;
    final isSiteVisit = widget.controller.jobData.value?.isSiteVisit == true;
    final primaryActionColor = isSiteVisit ? const Color(0xFF8200DB) : primary;

    final list = <Map<String, dynamic>>[];
    final uid = AppPreferences.getUserId();
    if (uid != null) {
      bool hasMe = allEmps.any((e) => e['id'] == uid);
      if (!hasMe) {
        list.add({
          'id': uid,
          'name': '${AppPreferences.getDisplayName() ?? "Me"} (You)',
          'email': AppPreferences.getEmail(),
        });
      }
    }
    for (var emp in allEmps) {
      // Only show employees where assignable is true (or unset, defaults to true)
      final isAssignable = emp['assignable'] != false;
      if (!isAssignable) continue;

      var empId = emp['id'] as String;
      if (empId == uid) {
        list.add({
          'id': empId,
          'name': '${emp['fullName'] ?? emp['name'] ?? "Me"} (You)',
          'email': emp['email'],
        });
      } else {
        list.add(emp);
      }
    }

    return DraggableScrollableSheet(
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
                fontWeight: FontWeight.bold,
              ),
            ),
            16.height,
            Expanded(
              child: ListView.builder(
                controller: scrollController,
                itemCount: list.length,
                itemBuilder: (context, index) {
                  var emp = list[index];
                  var empId = emp['id'] as String;
                  bool isSel = _selectedIds.contains(empId);
                  return CheckboxListTile(
                    title: Text(
                      emp['name'] ?? emp['fullName'] ?? "Unknown",
                      style: TextStyle(
                        color: theme.MprimaryText,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    value: isSel,
                    activeColor: primaryActionColor,
                    checkColor: Colors.white,
                    checkboxShape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                    side: BorderSide(
                      color: theme.isDarkMode
                          ? Colors.white38
                          : theme.MstrokeColor,
                    ),
                    onChanged: (val) {
                      setState(() {
                        if (val == true) {
                          _selectedIds.add(empId);
                        } else {
                          _selectedIds.remove(empId);
                        }
                      });
                    },
                  );
                },
              ),
            ),
            20.height,
            SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                child: CustomButton(
                  boxColor: primaryActionColor,
                  textColor: Colors.white,
                  text: _saving ? "Saving..." : "Done",
                  onTap: _saving ? null : _save,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
