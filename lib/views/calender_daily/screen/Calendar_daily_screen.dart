import 'package:day_done/widgets/motion.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/calendar/calendarcontroller.dart';
import 'package:day_done/controller/owner/settings/site_visit_calendar_controller.dart';
import 'package:day_done/model/calendar_time_grid.dart';
import 'package:day_done/model/holiday_request_model.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/model/private_event.dart';
import 'package:day_done/model/site_visit_model.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/widget/calendar/calendar_entry.dart';
import 'package:day_done/widget/calendar/calendar_layout_toggle.dart';
import 'package:day_done/widget/calendar/private_event_widgets.dart';
import 'package:day_done/widget/calendar/schedule_month_view.dart';
import 'package:day_done/widget/calendar/time_grid_view.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

class CalendarDailyScreen extends GetView<CalendarController> {
  const CalendarDailyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      body: SafeArea(
        child: Column(
          children: revealAll([
            // ═══════════════════════════════════════════
            // HEADER
            // ═══════════════════════════════════════════
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Calendar',
                        style: outfitBold(
                          fontSize: 22,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ],
                  ),
                  // Action buttons row
                  Row(
                    children: [
                      Obx(
                        () => CalendarLayoutToggle(
                          value: controller.layout.value,
                          onChanged: (v) => controller.layout.value = v,
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Sync to the phone's calendar
                      Pressable(
                        onTap: () => Get.toNamed(Routes.calendarSync),
                        child: Semantics(
                          button: true,
                          label: 'Sync to phone calendar',
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: theme.MsecondaryBackground,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.event_repeat_rounded,
                              size: 18,
                              color: primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // My Holidays button
                      GestureDetector(
                        onTap: () => Get.toNamed(Routes.holiday),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: theme.MsecondaryBackground,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'Holidays',
                            style: outfitMedium(fontSize: 12, color: primary),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // ═══════════════════════════════════════════
            // VIEW TYPE TOGGLE TABS
            // ═══════════════════════════════════════════
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: theme.isDarkMode
                      ? const Color(0xFF1E293B)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    _viewToggleButton('Daily', context),
                    _viewToggleButton('Weekly', context),
                    _viewToggleButton('Monthly', context),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ═══════════════════════════════════════════
            // EMPLOYEE FILTER
            // ═══════════════════════════════════════════
            Obx(() {
              final addEvent = PrivateEventButton(
                date: () => controller.selectedDate.value,
              );
              if (controller.employees.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Align(
                    alignment: Alignment.centerRight,
                    child: addEvent,
                  ),
                );
              }
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    const Icon(Icons.people_outline, size: 18, color: textGray),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonHideUnderline(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: theme.McardBackground,
                            border: Border.all(color: theme.MstrokeColor),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: DropdownButton<String>(
                            value: controller.selectedEmployee.value,
                            isExpanded: true,
                            icon: Icon(
                              Icons.keyboard_arrow_down,
                              color: theme.MsecondaryText,
                            ),
                            dropdownColor: theme.McardBackground,
                            items: [
                              DropdownMenuItem(
                                value: 'all',
                                child: Text(
                                  'All Employees',
                                  style: outfitRegular(
                                    fontSize: 13,
                                    color: theme.MprimaryText,
                                  ),
                                ),
                              ),
                              ...controller.employees.map((emp) {
                                final name =
                                    emp['fullName'] ??
                                    emp['name'] ??
                                    emp['email'] ??
                                    'Unknown';
                                return DropdownMenuItem<String>(
                                  value: emp['id'],
                                  child: Text(
                                    name,
                                    style: outfitRegular(
                                      fontSize: 13,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                );
                              }),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                controller.selectedEmployee.value = val;
                                controller.selectedEmployee.refresh();
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    addEvent,
                  ],
                ),
              );
            }),
            const SizedBox(height: 12),

            // ═══════════════════════════════════════════
            // DATE NAVIGATION
            // ═══════════════════════════════════════════
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () => controller.previousDay(),
                    icon: const Icon(Icons.chevron_left),
                    color: theme.MsecondaryText,
                  ),
                  Expanded(
                    child: Column(
                      children: [
                        Obx(
                          () => Text(
                            controller.getFormattedDate(),
                            style: outfitMedium(
                              fontSize: 15,
                              color: theme.MprimaryText,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        Obx(
                          () => controller.isToday()
                              ? const SizedBox()
                              : GestureDetector(
                                  onTap: () => controller.goToToday(),
                                  child: Text(
                                    'Today',
                                    style: outfitMedium(
                                      fontSize: 12,
                                      color: primary,
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => controller.nextDay(),
                    icon: const Icon(Icons.chevron_right),
                    color: theme.MsecondaryText,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),

            // ═══════════════════════════════════════════
            // CONTENT AREA
            // ═══════════════════════════════════════════
            Obx(() {
              // Explicitly touch reactive variables to ensure this Obx tracks them
              controller.selectedEmployee.value;
              controller.jobs.length;
              controller.selectedDate.value;
              controller.holidays.length;
              controller.siteVisits.length;
              controller.privateEvents.toList();
              final isSchedule =
                  controller.layout.value == CalendarLayout.schedule;

              if (controller.isLoading.value) {
                return const Expanded(
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              return Expanded(
                child: Reveal(
                  index: 7,
                  child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: KeyedSubtree(
                    key: ValueKey(
                      '${controller.selectedView.value}_${controller.selectedEmployee.value}_$isSchedule',
                    ),
                    child: isSchedule
                        ? _buildScheduleView(context)
                        : controller.selectedView.value == 'Daily'
                        ? _buildDailyView(context)
                        : controller.selectedView.value == 'Weekly'
                        ? _buildWeeklyView(context, theme)
                        : _buildMonthlyView(context),
                  ),
                ),
                ),
              );
            }),
          ], keepTail: 1),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════
  // SCHEDULE LAYOUT
  // ═══════════════════════════════════════════════════════
  Widget _buildScheduleView(BuildContext context) {
    // Captured now: AnimatedSwitcher keeps the outgoing view alive briefly.
    final view = controller.selectedView.value;

    void openDay(DateTime date) {
      controller.selectedDate.value = date;
      controller.focusedDay.value = date;
      controller.setViewType('Daily');
    }

    return Obx(() {
      // Rebuild when assignees or tasks change.
      controller.employees.length;
      controller.tasks.length;
      controller.privateEvents.toList();

      if (view == 'Monthly') {
        final month = controller.focusedDay.value;
        return ScheduleMonthView(
          month: month,
          days: [
            for (final date in monthGridDates(month))
              _scheduleDay(date, context),
          ],
          onDayTap: openDay,
          onPreviousMonth: controller.previousDay,
          onNextMonth: controller.nextDay,
        );
      }

      final date = controller.selectedDate.value;
      final dates = view == 'Weekly' ? weekOf(date) : [date];
      return TimeGridView(
        // A new period starts with a fresh scroll position.
        key: ValueKey('$view-${DateUtils.dateOnly(dates.first)}'),
        days: [for (final d in dates) _scheduleDay(d, context)],
        onDayTap: openDay,
      );
    });
  }

  ScheduleDay _scheduleDay(DateTime date, BuildContext context) {
    final jobs = controller.getJobsForDate(date);
    return ScheduleDay(
      date: date,
      total: jobs.fold<double>(0, (s, j) => s + j.totalAmount),
      entries: [
        for (final holiday in controller.getHolidaysForDate(date))
          CalendarEntry.holiday(
            holiday,
            onTap: () => _showHolidayDetailsSheet(holiday, context),
          ),
        for (final event in controller.getPrivateEventsForDate(date))
          CalendarEntry.privateEvent(
            event,
            date,
            onTap: () =>
                showPrivateEventSheet(context, event: event, date: date),
          ),
        for (final visit in controller.getSiteVisitsForDate(date))
          CalendarEntry.siteVisit(
            visit,
            timeLabel: controller.formatTime(visit.scheduledAt),
            onTap: () => _showSiteVisitDetailsDialog(context, visit),
          ),
        for (final job in jobs) _scheduleJob(job),
      ],
    );
  }

  CalendarEntry _scheduleJob(HomeJobModel job) {
    final accent = controller.getPaymentBorderColor(job);
    final names = controller
        .getAssignedEmployeesForJob(job)
        .map((e) => e['fullName'] ?? e['name'] ?? e['email'])
        .whereType<Object>()
        .join(', ');
    return CalendarEntry.job(
      job,
      timeLabel: controller.formatTime(
        job.scheduledAt,
        noTime: job.noTimeRequired,
        scheduledTime: job.scheduledTime,
      ),
      details: [
        names,
        job.propertyAddress.isNotEmpty
            ? job.propertyAddress
            : job.customerAddress,
      ],
      accent: accent == Colors.transparent ? null : accent,
      onTap: () => Get.toNamed(Routes.jobDetails, arguments: job.id),
    );
  }

  // ═══════════════════════════════════════════════════════
  // DAILY VIEW
  // ═══════════════════════════════════════════════════════
  Widget _buildDailyView(BuildContext context) {
    final theme = ThemeConfig(context);
    return Obx(() {
      final date = controller.selectedDate.value;
      final dayJobs = controller.getJobsForDate(date);
      final daySiteVisits = controller.getSiteVisitsForDate(date);
      final dayHolidays = controller.getHolidaysForDate(date);
      final dayEvents = controller.getPrivateEventsForDate(date);

      if (dayJobs.isEmpty &&
          daySiteVisits.isEmpty &&
          dayHolidays.isEmpty &&
          dayEvents.isEmpty) {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.calendar_today, size: 64, color: textGray),
              const SizedBox(height: 16),
              Text(
                'Nothing scheduled for this day',
                style: outfitMedium(fontSize: 16, color: textGray),
              ),
              const SizedBox(height: 8),
              Text(
                'No jobs, site visits, or holidays.',
                style: outfitRegular(fontSize: 13, color: textGray),
              ),
            ],
          ),
        );
      }

      return ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    DateFormat('EEEE, d MMMM').format(date),
                    style: outfitBold(fontSize: 16, color: theme.MprimaryText),
                  ),
                ),
                if (daySiteVisits.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF7C3AED).withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${daySiteVisits.length} visit${daySiteVisits.length > 1 ? 's' : ''}',
                      style: outfitBold(
                        fontSize: 11,
                        color: const Color(0xFF7C3AED),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                if (dayJobs.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '${dayJobs.length} job${dayJobs.length > 1 ? 's' : ''}',
                      style: outfitBold(fontSize: 11, color: primary),
                    ),
                  ),
                ],
              ],
            ),
          ),
          // Holidays (at the top of the day)
          ...dayHolidays.map((h) => _dailyHolidayCard(h, context)),
          ...dayEvents.map((e) => PrivateEventCard(event: e, date: date)),
          // Site Visits
          ...daySiteVisits.map((sv) => _siteVisitCard(sv, context)),
          // Jobs
          ...dayJobs.map((job) => _dailyJobCard(job, context)),
        ],
      );
    });
  }

  Widget _dailyHolidayCard(HolidayRequest holiday, BuildContext context) {
    final theme = ThemeConfig(context);
    final isDark = theme.isDarkMode;
    final isOwner = controller.isOwnerEmployee(holiday.employeeId);
    final isApproved = holiday.status.toLowerCase() == 'approved';

    // Accent color — green for approved, amber for pending
    final accentColor = isApproved
        ? const Color(0xFF10B981)
        : const Color(0xFFF59E0B);

    final daysCount = holiday.duration;
    final durationLabel = '$daysCount day${daysCount == '1' ? '' : 's'}';

    // Date display — same date = single date, otherwise range
    final startDateStr = DateFormat('dd MMM').format(holiday.startDate);
    final endDateStr = DateFormat('dd MMM yyyy').format(holiday.endDate);
    final isSameDay =
        holiday.startDate.year == holiday.endDate.year &&
        holiday.startDate.month == holiday.endDate.month &&
        holiday.startDate.day == holiday.endDate.day;
    // A one-day holiday reads "Time: All day", like web's daily view.
    final dateLabel = isSameDay
        ? 'Time: All day'
        : '$startDateStr - $endDateStr';

    return GestureDetector(
      onTap: () => _showHolidayDetailsSheet(holiday, context),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: isDark
              ? const Color(0xFF1A2330)
              : isApproved
              ? const Color(0xFFF0FDF4)
              : const Color(0xFFFFFBEB),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: accentColor.withValues(alpha: isDark ? 0.4 : 0.25),
            width: 1,
          ),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Left accent bar (matches web's left border style)
              Container(
                width: 4,
                decoration: BoxDecoration(
                  color: accentColor,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(12),
                    bottomLeft: Radius.circular(12),
                  ),
                ),
              ),
              // Card content
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Row 1: Holiday icon + "Holiday" label + status badge
                      Row(
                        children: [
                          Icon(
                            Icons.beach_access_rounded,
                            size: 16,
                            color: accentColor,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Holiday',
                            style: outfitBold(
                              fontSize: 14,
                              color: theme.MprimaryText,
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Status badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isApproved
                                      ? Icons.check_circle_rounded
                                      : Icons.hourglass_top_rounded,
                                  size: 11,
                                  color: accentColor,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  isApproved ? 'Approved' : 'Pending',
                                  style: outfitMedium(
                                    fontSize: 11,
                                    color: accentColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      // Row 2: Employee name + role badge
                      Row(
                        children: [
                          Icon(
                            Icons.person_outline_rounded,
                            size: 14,
                            color: theme.MsecondaryText,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              holiday.employeeName,
                              style: outfitMedium(
                                fontSize: 13,
                                color: theme.MprimaryText,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: isOwner
                                  ? const Color(
                                      0xFF9333EA,
                                    ).withValues(alpha: 0.12)
                                  : theme.MsecondaryBackground,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              isOwner ? 'Owner' : 'Employee',
                              style: outfitMedium(
                                fontSize: 10,
                                color: isOwner
                                    ? const Color(0xFF9333EA)
                                    : theme.MsecondaryText,
                              ),
                            ),
                          ),
                        ],
                      ),

                      // Row 3: Note (if present)
                      if (holiday.note.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              Icons.notes_rounded,
                              size: 14,
                              color: theme.MsecondaryText,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                holiday.note.trim(),
                                style: outfitRegular(
                                  fontSize: 12,
                                  color: theme.MsecondaryText,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],

                      const SizedBox(height: 8),

                      // Row 4: Date + duration pill
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(
                                isSameDay
                                    ? Icons.access_time_rounded
                                    : Icons.calendar_today_outlined,
                                size: 13,
                                color: theme.MsecondaryText,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                dateLabel,
                                style: outfitRegular(
                                  fontSize: 12,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: accentColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              durationLabel,
                              style: outfitBold(
                                fontSize: 11,
                                color: accentColor,
                              ),
                            ),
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
    );
  }

  void _showHolidayDetailsSheet(HolidayRequest holiday, BuildContext context) {
    final theme = ThemeConfig(context);
    final isOwner = controller.isOwnerEmployee(holiday.employeeId);
    final isApproved = holiday.status.toLowerCase() == 'approved';

    final startDateStr = DateFormat(
      'EEEE, dd MMMM yyyy',
    ).format(holiday.startDate);
    final endDateStr = DateFormat('EEEE, dd MMMM yyyy').format(holiday.endDate);

    Get.bottomSheet(
      SafeArea(
        child: Container(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Handle bar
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
                const SizedBox(height: 18),

                // Header Row
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: isApproved
                            ? const Color(0xFF10B981).withValues(alpha: 0.15)
                            : const Color(0xFFF59E0B).withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Icon(
                          Icons.beach_access_rounded,
                          color: isApproved
                              ? const Color(0xFF10B981)
                              : const Color(0xFFF59E0B),
                          size: 26,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  holiday.employeeName,
                                  style: outfitBold(
                                    fontSize: 18,
                                    color: theme.MprimaryText,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: isOwner
                                      ? const Color(
                                          0xFF9333EA,
                                        ).withValues(alpha: 0.15)
                                      : theme.MsecondaryBackground,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  isOwner ? 'Owner' : 'Employee',
                                  style: outfitMedium(
                                    fontSize: 11,
                                    color: isOwner
                                        ? const Color(0xFF9333EA)
                                        : theme.MsecondaryText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (holiday.employeeEmail.isNotEmpty)
                            Text(
                              holiday.employeeEmail,
                              style: outfitRegular(
                                fontSize: 12,
                                color: theme.MsecondaryText,
                              ),
                            ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: isApproved
                            ? const Color(0xFF10B981).withValues(alpha: 0.15)
                            : const Color(0xFFF59E0B).withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        isApproved ? 'Approved' : 'Pending',
                        style: outfitBold(
                          fontSize: 12,
                          color: isApproved
                              ? const Color(0xFF10B981)
                              : const Color(0xFFF59E0B),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Divider(height: 1, color: theme.MstrokeColor),
                const SizedBox(height: 16),

                // Detail rows
                _holidayDetailRow(
                  icon: Icons.calendar_today_rounded,
                  label: 'Duration',
                  value:
                      '${holiday.duration} day${holiday.duration == '1' ? '' : 's'}',
                  theme: theme,
                ),
                const SizedBox(height: 10),
                _holidayDetailRow(
                  icon: Icons.play_arrow_rounded,
                  label: 'From',
                  value: startDateStr,
                  theme: theme,
                  valueColor: primary,
                ),
                const SizedBox(height: 10),
                _holidayDetailRow(
                  icon: Icons.stop_rounded,
                  label: 'To',
                  value: endDateStr,
                  theme: theme,
                ),

                if (holiday.note.trim().isNotEmpty) ...[
                  const SizedBox(height: 10),
                  _holidayDetailRow(
                    icon: Icons.notes_rounded,
                    label: 'Reason',
                    value: holiday.note.trim(),
                    theme: theme,
                  ),
                ],

                const SizedBox(height: 24),

                // Action button — always fully visible
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Get.back();
                      Get.toNamed(Routes.holiday);
                    },
                    icon: const Icon(Icons.calendar_month_rounded, size: 18),
                    label: const Text('Manage Holidays'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: outfitBold(fontSize: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    );
  }

  Widget _holidayDetailRow({
    required IconData icon,
    required String label,
    required String value,
    required ThemeConfig theme,
    Color? valueColor,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: theme.MsecondaryText),
        const SizedBox(width: 10),
        SizedBox(
          width: 70,
          child: Text(
            label,
            style: outfitRegular(fontSize: 13, color: theme.MsecondaryText),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: outfitMedium(
              fontSize: 13,
              color: valueColor ?? theme.MprimaryText,
            ),
          ),
        ),
      ],
    );
  }

  Widget _siteVisitSlotCard(SiteVisitSlotModel slot, BuildContext context) {
    final theme = ThemeConfig(context);
    final timeStr = controller.formatTime(slot.startTime);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
      decoration: BoxDecoration(
        color: const Color(0xFF7C3AED).withOpacity(0.05),
        border: Border.all(color: theme.MstrokeColor),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.event_available, color: Color(0xFF7C3AED), size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Open Site Visit Slot',
                  style: outfitBold(
                    fontSize: 15,
                    color: const Color(0xFF7C3AED),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Available for customers to book',
                  style: outfitRegular(
                    fontSize: 13,
                    color: theme.MsecondaryText,
                  ),
                ),
              ],
            ),
          ),
          Text(
            timeStr,
            style: outfitMedium(fontSize: 14, color: const Color(0xFF7C3AED)),
          ),
        ],
      ),
    );
  }

  Widget _siteVisitCard(SiteVisit sv, BuildContext context) {
    final theme = ThemeConfig(context);
    final timeStr = sv.noTimeRequired
        ? 'No time specified'
        : (sv.scheduledAt != null
              ? controller.formatTime(sv.scheduledAt)
              : 'No time');

    Color statusBg;
    Color statusFg;
    String statusLabel;
    switch (sv.status.toLowerCase()) {
      case 'converted':
        statusBg = Colors.green.shade100;
        statusFg = Colors.green.shade700;
        statusLabel = 'Converted';
        break;
      case 'completed':
        statusBg = Colors.blue.shade100;
        statusFg = Colors.blue.shade700;
        statusLabel = 'Completed';
        break;
      default:
        statusBg = Colors.amber.shade100;
        statusFg = Colors.amber.shade700;
        statusLabel = 'Scheduled';
    }

    return GestureDetector(
      onTap: () => _showSiteVisitDetailsDialog(context, sv),
      child: Stack(
        children: [
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF7C3AED).withOpacity(0.05),
                  const Color(0xFF9333EA).withOpacity(0.08),
                ],
              ),
              border: Border.all(color: theme.MstrokeColor),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    const Icon(
                      Icons.content_paste_go,
                      color: Color(0xFF7C3AED),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Site Visit',
                      style: outfitBold(
                        fontSize: 16,
                        color: const Color(0xFF7C3AED),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: statusBg,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        statusLabel,
                        style: outfitMedium(fontSize: 11, color: statusFg),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Customer Name
                Row(
                  children: [
                    Icon(
                      Icons.person_outline,
                      size: 16,
                      color: theme.MsecondaryText,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      sv.customerName.isNotEmpty
                          ? sv.customerName
                          : 'Site Visit',
                      style: outfitMedium(
                        fontSize: 14,
                        color: theme.MprimaryText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                // Address
                if (sv.customerAddress.isNotEmpty)
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 16,
                        color: theme.MsecondaryText,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          sv.customerAddress,
                          style: outfitRegular(
                            fontSize: 12,
                            color: theme.MsecondaryText,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.access_time,
                      size: 16,
                      color: theme.MsecondaryText,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      timeStr,
                      style: outfitRegular(
                        fontSize: 12,
                        color: theme.MsecondaryText,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Left accent bar
          Positioned(
            left: 0,
            top: 0,
            bottom: 12,
            child: Container(
              width: 4,
              decoration: BoxDecoration(
                color: const Color(0xFF7C3AED),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(12),
                  bottomLeft: Radius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dailyJobCard(HomeJobModel job, BuildContext context) {
    final theme = ThemeConfig(context);
    final assignedEmps = controller.getAssignedEmployeesForJob(job);
    final progress = controller.getJobProgress(job);
    final totalTasks = progress['total'] as int;
    final completedTasks = progress['completed'] as int;
    final timeStr = controller.formatTime(
      job.scheduledAt,
      noTime: job.noTimeRequired,
      scheduledTime: job.scheduledTime,
    );
    final borderColor = controller.getPaymentBorderColor(job);
    final statusColor = controller.getStatusColor(job.status);
    final statusBgColor = controller.getStatusBgColor(job.status);
    final statusLabel = controller.getStatusLabel(job.status);

    return Pressable(
      onTap: () => Get.toNamed(Routes.jobDetails, arguments: job.id),
      child: Stack(
        children: [
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: EdgeInsets.fromLTRB(
              borderColor == Colors.transparent ? 14 : 18,
              14,
              14,
              14,
            ),
            decoration: BoxDecoration(
              color: theme.McardBackground,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.MstrokeColor),
              boxShadow: [
                if (!theme.isDarkMode)
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title + Status
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        job.title,
                        style: outfitBold(
                          fontSize: 16,
                          color: theme.MprimaryText,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    // Yellow sync icon for recurring jobs with no series generated
                    if (job.isRecurring &&
                        job.status.toLowerCase() != 'scheduled') ...[
                      Icon(Icons.sync, size: 16, color: Colors.yellow.shade700),
                      const SizedBox(width: 6),
                    ],
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusBgColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        statusLabel,
                        style: outfitMedium(fontSize: 11, color: statusColor),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Customer
                Row(
                  children: [
                    Icon(
                      Icons.person_outline,
                      size: 14,
                      color: theme.MsecondaryText,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      job.customerName,
                      style: outfitRegular(
                        fontSize: 12,
                        color: theme.MsecondaryText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                // Address
                if (job.customerAddress.isNotEmpty)
                  Row(
                    children: [
                      Icon(
                        Icons.business_center_outlined,
                        size: 14,
                        color: theme.MsecondaryText,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          job.customerAddress,
                          style: outfitRegular(
                            fontSize: 12,
                            color: theme.MsecondaryText,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: 4),
                // Time
                Row(
                  children: [
                    Icon(
                      Icons.access_time,
                      size: 14,
                      color: theme.MsecondaryText,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      timeStr,
                      style: outfitRegular(
                        fontSize: 12,
                        color: theme.MsecondaryText,
                      ),
                    ),
                  ],
                ),
                // Task progress
                if (totalTasks > 0) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(Icons.task_alt, size: 14, color: primary),
                      const SizedBox(width: 5),
                      Text(
                        '$completedTasks of $totalTasks tasks completed',
                        style: outfitMedium(fontSize: 12, color: primary),
                      ),
                    ],
                  ),
                ],
                // Amount
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Assigned employees avatars
                    Row(
                      children: assignedEmps.take(3).map((emp) {
                        final name = emp['fullName'] ?? emp['name'] ?? '?';
                        final pic = emp['profilePictureUrl'];
                        return Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: CircleAvatar(
                            radius: 14,
                            backgroundColor: primary.withOpacity(0.1),
                            backgroundImage: pic != null
                                ? NetworkImage(pic)
                                : null,
                            child: pic == null
                                ? Text(
                                    name.isNotEmpty
                                        ? name[0].toUpperCase()
                                        : '?',
                                    style: outfitBold(
                                      fontSize: 11,
                                      color: primary,
                                    ),
                                  )
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                    Text(
                      '£${job.calculateQuoteTotal().toStringAsFixed(2)}',
                      style: outfitBold(
                        fontSize: 16,
                        color: theme.MprimaryText,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════
  // WEEKLY VIEW
  // ═══════════════════════════════════════════════════════
  Widget _buildWeeklyView(BuildContext context, ThemeConfig theme) {
    return Obx(() {
      final current = controller.selectedDate.value;
      final startOfWeek = current.subtract(Duration(days: current.weekday % 7));

      return ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 7,
        itemBuilder: (context, index) {
          final date = startOfWeek.add(Duration(days: index));
          final dayJobs = controller.getJobsForDate(date);
          final daySiteVisits = controller.getSiteVisitsForDate(date);
          final dayHolidays = controller.getHolidaysForDate(date);
          final dayEvents = controller.getPrivateEventsForDate(date);
          final isToday = isSameDay(date, DateTime.now());
          final totalAmount = dayJobs.fold<double>(
            0,
            (s, j) => s + j.totalAmount,
          );
          final hasItems =
              dayJobs.isNotEmpty ||
              daySiteVisits.isNotEmpty ||
              dayHolidays.isNotEmpty ||
              dayEvents.isNotEmpty;

          return _weeklyDayCard(
            date: date,
            dayJobs: dayJobs,
            daySiteVisits: daySiteVisits,
            dayHolidays: dayHolidays,
            dayEvents: dayEvents,
            totalAmount: totalAmount,
            isToday: isToday,
            hasItems: hasItems,
            context: context,
            theme: theme,
          );
        },
      );
    });
  }

  Widget _weeklyDayCard({
    required DateTime date,
    required List<HomeJobModel> dayJobs,
    required List<SiteVisit> daySiteVisits,
    required List<HolidayRequest> dayHolidays,
    required List<PrivateEvent> dayEvents,
    required double totalAmount,
    required bool isToday,
    required bool hasItems,
    required BuildContext context,
    required ThemeConfig theme,
  }) {
    final theme = ThemeConfig(context);
    final dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final dayName = dayNames[date.weekday - 1];

    return GestureDetector(
      onTap: () {
        controller.selectedDate.value = date;
        controller.setViewType('Daily');
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isToday ? primary : theme.MstrokeColor,
            width: isToday ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            // Day header
            Row(
              children: [
                Container(
                  width: 50,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isToday ? primary : theme.MsecondaryBackground,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    children: [
                      Text(
                        date.day.toString(),
                        style: outfitBold(
                          fontSize: 18,
                          color: isToday ? white : theme.MprimaryText,
                        ),
                      ),
                      Text(
                        dayName,
                        style: outfitRegular(
                          fontSize: 11,
                          color: isToday ? white : theme.MsecondaryText,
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
                      Builder(
                        builder: (_) {
                          final parts = <String>[];
                          if (dayJobs.isNotEmpty) {
                            parts.add(
                              '${dayJobs.length} job${dayJobs.length != 1 ? 's' : ''}',
                            );
                          }
                          if (daySiteVisits.isNotEmpty) {
                            parts.add(
                              '${daySiteVisits.length} site visit${daySiteVisits.length != 1 ? 's' : ''}',
                            );
                          }
                          if (dayHolidays.isNotEmpty) {
                            parts.add('${dayHolidays.length} on holiday');
                          }
                          if (dayEvents.isNotEmpty) {
                            parts.add(
                              '${dayEvents.length} private event${dayEvents.length != 1 ? 's' : ''}',
                            );
                          }
                          final summaryText = parts.isNotEmpty
                              ? parts.join(', ')
                              : 'Nothing scheduled';

                          return Text(
                            summaryText,
                            style: outfitMedium(
                              fontSize: 14,
                              color: theme.MprimaryText,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                if (dayJobs.isNotEmpty)
                  Text(
                    '£${totalAmount.toStringAsFixed(2)}',
                    style: outfitBold(fontSize: 15, color: theme.MprimaryText),
                  ),
              ],
            ),

            // Items list
            if (hasItems) ...[
              const SizedBox(height: 10),
              // Holidays
              ...dayHolidays.map((h) => _weeklyHolidayItem(h, context)),
              ...dayEvents.map((e) => PrivateEventCard(event: e, date: date)),
              // Site visits
              ...daySiteVisits.map((sv) {
                final timeStr = sv.noTimeRequired
                    ? 'No time specified'
                    : controller.formatTime(sv.scheduledAt);
                return GestureDetector(
                  onTap: () => _showSiteVisitDetailsDialog(context, sv),
                  child: Stack(
                    children: [
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.fromLTRB(13, 6, 10, 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF7C3AED).withOpacity(0.06),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: const Color(0xFF7C3AED).withOpacity(0.25),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.content_paste_go,
                              size: 14,
                              color: Color(0xFF7C3AED),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                sv.customerName.isNotEmpty
                                    ? sv.customerName
                                    : 'Site Visit',
                                style: outfitMedium(
                                  fontSize: 12,
                                  color: const Color(0xFF7C3AED),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text(
                              timeStr,
                              style: outfitRegular(
                                fontSize: 11,
                                color: const Color(0xFF7C3AED),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
              // Jobs
              ...dayJobs.map((job) {
                final timeStr = controller.formatTime(
                  job.scheduledAt,
                  noTime: job.noTimeRequired,
                  scheduledTime: job.scheduledTime,
                );
                final statusColor = controller.getStatusColor(job.status);
                final statusBgColor = controller.getStatusBgColor(job.status);
                final statusLabel = controller.getStatusLabel(job.status);
                final borderColor = controller.getPaymentBorderColor(job);

                return GestureDetector(
                  onTap: () =>
                      Get.toNamed(Routes.jobDetails, arguments: job.id),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: primary.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(8),
                      border: Border(
                        left: borderColor == Colors.transparent
                            ? const BorderSide(color: colorPrimary, width: 3)
                            : BorderSide(color: borderColor, width: 3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                formatCalendarJobIdentity(
                                  title: job.title,
                                  jobReference: job.jobReference,
                                  customerName: job.customerName,
                                ),
                                style: outfitMedium(
                                  fontSize: 13,
                                  color: theme.MprimaryText,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                timeStr,
                                style: outfitRegular(
                                  fontSize: 11,
                                  color: colorPrimary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Yellow sync icon for recurring jobs without generated series
                        if (job.isRecurring &&
                            job.status.toLowerCase() != 'scheduled') ...[
                          Icon(
                            Icons.sync,
                            size: 14,
                            color: Colors.yellow.shade700,
                          ),
                          const SizedBox(width: 6),
                        ],
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: statusBgColor,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            statusLabel,
                            style: outfitMedium(
                              fontSize: 10,
                              color: statusColor,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════
  // MONTHLY VIEW
  // ═══════════════════════════════════════════════════════
  Widget _buildMonthlyView(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.MstrokeColor.withOpacity(0.5)),
      ),
      child: TableCalendar(
        firstDay: DateTime.utc(2020, 1, 1),
        lastDay: DateTime.utc(2030, 12, 31),
        focusedDay: controller.focusedDay.value,
        selectedDayPredicate: (day) =>
            isSameDay(controller.selectedDate.value, day),
        headerVisible: false,
        calendarFormat: CalendarFormat.month,
        daysOfWeekHeight: 43,
        onDaySelected: (selectedDay, focusedDay) {
          controller.selectedDate.value = selectedDay;
          controller.focusedDay.value = focusedDay;
          controller.setViewType('Daily');
        },
        onPageChanged: (focusedDay) {
          controller.focusedDay.value = focusedDay;
        },
        daysOfWeekStyle: DaysOfWeekStyle(
          weekdayStyle: outfitMedium(fontSize: 14, color: theme.MprimaryText),
          weekendStyle: outfitMedium(fontSize: 14, color: theme.MprimaryText),
        ),
        calendarStyle: const CalendarStyle(
          outsideDaysVisible: false,
          defaultDecoration: BoxDecoration(),
          todayDecoration: BoxDecoration(),
          selectedDecoration: BoxDecoration(),
        ),
        calendarBuilders: CalendarBuilders(
          defaultBuilder: (context, day, focusedDay) => _buildMonthCell(
            day,
            isSelected: false,
            isToday: false,
            context: context,
          ),
          selectedBuilder: (context, day, focusedDay) => _buildMonthCell(
            day,
            isSelected: true,
            isToday: false,
            context: context,
          ),
          todayBuilder: (context, day, focusedDay) {
            final isSelected = isSameDay(controller.selectedDate.value, day);
            return _buildMonthCell(
              day,
              isSelected: isSelected,
              isToday: true,
              context: context,
            );
          },
        ),
      ),
    );
  }

  Widget _weeklyHolidayItem(HolidayRequest h, BuildContext context) {
    final theme = ThemeConfig(context);
    final isOwner = controller.isOwnerEmployee(h.employeeId);
    final isApproved = h.status.toLowerCase() == 'approved';

    return GestureDetector(
      onTap: () => _showHolidayDetailsSheet(h, context),
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: isApproved
              ? const Color(0xFF10B981).withValues(alpha: 0.08)
              : const Color(0xFFF59E0B).withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isApproved
                ? const Color(0xFF10B981).withValues(alpha: 0.3)
                : const Color(0xFFF59E0B).withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.beach_access_rounded,
              size: 15,
              color: isApproved
                  ? const Color(0xFF10B981)
                  : const Color(0xFFF59E0B),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${h.employeeName}${isOwner ? ' (Owner)' : ''} • ${isApproved ? 'On Holiday' : 'Holiday (Pending)'}',
                style: outfitMedium(
                  fontSize: 12,
                  color: isApproved
                      ? (theme.isDarkMode
                            ? Colors.green.shade200
                            : const Color(0xFF059669))
                      : (theme.isDarkMode
                            ? Colors.amber.shade200
                            : const Color(0xFFB45309)),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text(
              '${h.duration}d',
              style: outfitBold(
                fontSize: 11,
                color: isApproved
                    ? const Color(0xFF10B981)
                    : const Color(0xFFF59E0B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMonthCell(
    DateTime day, {
    required bool isSelected,
    required bool isToday,
    required BuildContext context,
  }) {
    final theme = ThemeConfig(context);
    final cellData = controller.getDayCellData(day);
    final jobCount = cellData.jobCount;
    final svCount = cellData.siteVisitCount;
    final holidayCount = cellData.holidayCount;
    final remainingTasks = cellData.remainingTasks;
    final hasRecurring = cellData.hasUnscheduledRecurring;
    final hasPrivate = controller.getPrivateEventsForDate(day).isNotEmpty;

    return Stack(
      children: [
        Container(
          height: 52,
          width: double.infinity,
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: isSelected ? primary : theme.MprimaryBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? primary
                  : isToday
                  ? primary.withOpacity(0.5)
                  : theme.MstrokeColor,
              width: isToday && !isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                day.day.toString(),
                style: outfitMedium(
                  fontSize: 16,
                  color: isSelected ? white : theme.MprimaryText,
                ),
              ),
              const SizedBox(height: 2),
              SizedBox(
                height: 6,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (jobCount > 0)
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: isSelected ? white : colorPrimary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    if (jobCount > 0 && svCount > 0) const SizedBox(width: 2),
                    if (svCount > 0)
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFFD8B4FE)
                              : const Color(0xFF7C3AED),
                          shape: BoxShape.circle,
                        ),
                      ),
                    if ((jobCount > 0 || svCount > 0) && holidayCount > 0)
                      const SizedBox(width: 2),
                    if (holidayCount > 0)
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: isSelected
                              ? const Color(0xFF6EE7B7)
                              : const Color(0xFF10B981),
                          shape: BoxShape.circle,
                        ),
                      ),
                    if (hasPrivate) ...[
                      const SizedBox(width: 2),
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: isSelected ? white : kPrivateEventColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                    // Yellow dot: at least one recurring job with no series generated
                    if (hasRecurring) ...[
                      if (jobCount > 0 || svCount > 0 || holidayCount > 0)
                        const SizedBox(width: 2),
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: isSelected ? white : Colors.yellow.shade700,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        if (remainingTasks > 0)
          Positioned(
            top: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: const BoxDecoration(
                color: Colors.orange,
                shape: BoxShape.circle,
              ),
              constraints: const BoxConstraints(minWidth: 14, minHeight: 14),
              child: Text(
                '$remainingTasks',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 8,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════
  // HELPERS / SHARED WIDGETS
  // ═══════════════════════════════════════════════════════
  Widget _viewToggleButton(String title, BuildContext context) {
    final theme = ThemeConfig(context);
    return Obx(() {
      bool isActive = controller.selectedView.value == title;
      return Expanded(
        child: GestureDetector(
          onTap: () => controller.setViewType(title),
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: isActive ? primary : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Center(
              child: Text(
                title,
                style: outfitMedium(
                  fontSize: 13,
                  color: isActive
                      ? Colors.white
                      : (theme.isDarkMode
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF475569)),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }

  Future<void> _showSiteVisitDetailsDialog(BuildContext context, SiteVisit sv) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => _SiteVisitDetailsDialog(
        sv: sv,
        controller: controller,
        onDelete: () => _confirmDeleteSiteVisit(context, sv),
      ),
    );
  }

  void _confirmDeleteSiteVisit(BuildContext context, SiteVisit sv) {
    Get.dialog(
      AlertDialog(
        title: const Text('Delete Site Visit'),
        content: Text(
          'Are you sure you want to delete the site visit for ${sv.customerName}?',
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              Get.back();
              await controller.deleteSiteVisit(sv);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _SiteVisitDetailsDialog extends StatefulWidget {
  final SiteVisit sv;
  final CalendarController controller;
  final VoidCallback onDelete;

  const _SiteVisitDetailsDialog({
    required this.sv,
    required this.controller,
    required this.onDelete,
  });

  @override
  State<_SiteVisitDetailsDialog> createState() =>
      _SiteVisitDetailsDialogState();
}

class _SiteVisitDetailsDialogState extends State<_SiteVisitDetailsDialog> {
  late final TextEditingController _siteVisitNotesController;
  late String _siteVisitNotes;
  bool _isEditingNotes = false;
  bool _isSavingNotes = false;

  @override
  void initState() {
    super.initState();
    _siteVisitNotesController = TextEditingController(
      text: widget.sv.siteVisitNotes.isNotEmpty
          ? widget.sv.siteVisitNotes
          : widget.sv.notes,
    );
    _siteVisitNotes = _siteVisitNotesController.text;
  }

  @override
  void dispose() {
    _siteVisitNotesController.dispose();
    super.dispose();
  }

  Future<String?> _resolveSiteVisitJobId(SiteVisit siteVisit) async {
    var targetJobId = siteVisit.jobCardId.trim();
    final firestore = FirebaseFirestore.instance;
    if (targetJobId.isNotEmpty) return targetJobId;

    final siteVisitDoc = await firestore
        .collection('siteVisits')
        .doc(siteVisit.id)
        .get();
    if (siteVisitDoc.exists) {
      final data = siteVisitDoc.data() ?? {};
      targetJobId =
          (data['jobCardId'] ??
                  data['jobId'] ??
                  data['convertedJobId'] ??
                  data['convertedToJobId'] ??
                  data['convertedJob'])
              ?.toString()
              .trim() ??
          '';
    }
    if (targetJobId.isNotEmpty) return targetJobId;

    final bySiteVisitId = await firestore
        .collection('jobs')
        .where('siteVisitId', isEqualTo: siteVisit.id)
        .limit(1)
        .get();
    if (bySiteVisitId.docs.isNotEmpty) return bySiteVisitId.docs.first.id;

    final byOrigin = await firestore
        .collection('jobs')
        .where('origin.siteVisitId', isEqualTo: siteVisit.id)
        .limit(1)
        .get();
    if (byOrigin.docs.isNotEmpty) return byOrigin.docs.first.id;

    if (siteVisit.customerId.isEmpty) return null;
    final customerJobs = await firestore
        .collection('jobs')
        .where('customerId', isEqualTo: siteVisit.customerId)
        .limit(20)
        .get();
    for (final doc in customerJobs.docs) {
      final data = doc.data();
      final origin = data['origin'];
      if (data['siteVisitId'] == siteVisit.id ||
          (origin is Map && origin['siteVisitId'] == siteVisit.id)) {
        return doc.id;
      }
    }
    return null;
  }

  Widget _siteVisitContactLine(IconData icon, String value, ThemeConfig theme) {
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Row(
        children: [
          Icon(icon, size: 13, color: theme.MsecondaryText),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value,
              style: outfitRegular(fontSize: 11, color: theme.MsecondaryText),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _siteVisitInfoBox(String label, String value, ThemeConfig theme) {
    return Container(
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: theme.MsecondaryBackground,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: outfitRegular(fontSize: 10, color: theme.MsecondaryText),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: outfitMedium(fontSize: 11, color: theme.MprimaryText),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final sv = widget.sv;
    final visitDate = sv.scheduledAt;
    final status = sv.status.toLowerCase();
    final statusColor = status == 'completed'
        ? const Color(0xFF2563EB)
        : status == 'converted'
        ? const Color(0xFF16A34A)
        : const Color(0xFFD97706);
    final statusLabel = status == 'converted'
        ? 'Converted'
        : status == 'completed'
        ? 'Completed'
        : 'Scheduled';
    final screenSize = MediaQuery.sizeOf(context);

    return Dialog(
      backgroundColor: theme.McardBackground,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 510,
          maxHeight: screenSize.height - 48,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Row(
                children: [
                  const Icon(
                    Icons.content_paste_go_outlined,
                    color: Color(0xFF9333EA),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Site Visit Details',
                      style: outfitBold(
                        fontSize: 18,
                        color: theme.MprimaryText,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(
                      Icons.close,
                      size: 18,
                      color: theme.MsecondaryText,
                    ),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: theme.MstrokeColor),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF9333EA).withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: const Color(0xFF9333EA).withValues(alpha: 0.1),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sv.customerName.isNotEmpty
                                ? sv.customerName
                                : 'Site Visit',
                            style: outfitBold(
                              fontSize: 14,
                              color: theme.MprimaryText,
                            ),
                          ),
                          if (sv.customerEmail.isNotEmpty)
                            _siteVisitContactLine(
                              Icons.mail_outline,
                              sv.customerEmail,
                              theme,
                            ),
                          if (sv.customerPhone.isNotEmpty)
                            _siteVisitContactLine(
                              Icons.phone_outlined,
                              sv.customerPhone,
                              theme,
                            ),
                          if (sv.customerAddress.isNotEmpty)
                            _siteVisitContactLine(
                              Icons.location_on_outlined,
                              sv.customerAddress,
                              theme,
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _siteVisitInfoBox(
                            'Date',
                            visitDate == null
                                ? 'No date specified'
                                : DateFormat(
                                    'EEEE, d MMMM yyyy',
                                  ).format(visitDate),
                            theme,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _siteVisitInfoBox(
                            'Time',
                            sv.noTimeRequired
                                ? 'No time specified'
                                : widget.controller.formatTime(sv.scheduledAt),
                            theme,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        statusLabel,
                        style: outfitMedium(fontSize: 11, color: statusColor),
                      ),
                    ),
                    if (sv.customerNotes.trim().isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text(
                        'Customer Notes',
                        style: outfitRegular(
                          fontSize: 11,
                          color: theme.MsecondaryText,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.isDarkMode
                              ? theme.MsecondaryBackground
                              : const Color(0xFFEFF6FF),
                          border: Border.all(
                            color: theme.isDarkMode
                                ? theme.MstrokeColor
                                : const Color(0xFFDBEAFE),
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          sv.customerNotes,
                          style: outfitRegular(
                            fontSize: 12,
                            color: theme.isDarkMode
                                ? theme.MprimaryText
                                : const Color(0xFF334155),
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Text(
                          'Site Visit Notes',
                          style: outfitRegular(
                            fontSize: 11,
                            color: theme.MsecondaryText,
                          ),
                        ),
                        const Spacer(),
                        TextButton(
                          onPressed: _isSavingNotes
                              ? null
                              : () {
                                  setState(() {
                                    _isEditingNotes = !_isEditingNotes;
                                    if (_isEditingNotes) {
                                      _siteVisitNotesController.text =
                                          _siteVisitNotes;
                                    }
                                  });
                                },
                          style: TextButton.styleFrom(
                            minimumSize: Size.zero,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            _isEditingNotes ? 'Cancel' : 'Edit',
                            style: outfitMedium(
                              fontSize: 11,
                              color: const Color(0xFF9333EA),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (_isEditingNotes)
                      TextField(
                        controller: _siteVisitNotesController,
                        minLines: 4,
                        maxLines: 6,
                        style: outfitRegular(
                          fontSize: 12,
                          color: theme.MprimaryText,
                        ),
                        cursorColor: const Color(0xFF9333EA),
                        decoration: InputDecoration(
                          filled: true,
                          fillColor: theme.MsecondaryBackground,
                          hintText: 'Enter site visit notes...',
                          hintStyle: outfitRegular(
                            fontSize: 12,
                            color: theme.MsecondaryText,
                          ),
                          contentPadding: const EdgeInsets.all(12),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(7),
                            borderSide: BorderSide(color: theme.MstrokeColor),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(7),
                            borderSide: BorderSide(color: theme.MstrokeColor),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(7),
                            borderSide: const BorderSide(
                              color: Color(0xFF9333EA),
                              width: 1.5,
                            ),
                          ),
                        ),
                      )
                    else
                      Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(minHeight: 100),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: theme.MsecondaryBackground,
                          border: Border.all(color: theme.MstrokeColor),
                          borderRadius: BorderRadius.circular(7),
                        ),
                        child: Text(
                          _siteVisitNotes.isEmpty
                              ? 'No site visit notes'
                              : _siteVisitNotes,
                          style: outfitRegular(
                            fontSize: 12,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ),
                    if (_isEditingNotes) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: _isSavingNotes
                              ? null
                              : () async {
                                  setState(() {
                                    _isSavingNotes = true;
                                  });
                                  try {
                                    final updatedNotes =
                                        _siteVisitNotesController.text.trim();
                                    final firestore =
                                        FirebaseFirestore.instance;
                                    final linkedJobId =
                                        await _resolveSiteVisitJobId(sv);
                                    final batch = firestore.batch();
                                    batch.update(
                                      firestore
                                          .collection('siteVisits')
                                          .doc(sv.id),
                                      {
                                        'siteVisitNotes': updatedNotes,
                                        'notes': updatedNotes,
                                        'updatedAt':
                                            FieldValue.serverTimestamp(),
                                      },
                                    );
                                    if (linkedJobId != null) {
                                      batch.update(
                                        firestore
                                            .collection('jobs')
                                            .doc(linkedJobId),
                                        {
                                          'siteVisitNotes': updatedNotes,
                                          'updatedAt':
                                              FieldValue.serverTimestamp(),
                                        },
                                      );
                                    }
                                    await batch.commit();
                                    if (mounted) {
                                      setState(() {
                                        _siteVisitNotes = updatedNotes;
                                        _isEditingNotes = false;
                                        _isSavingNotes = false;
                                      });
                                    }
                                    Get.snackbar(
                                      'Saved',
                                      'Site visit notes updated.',
                                      snackPosition: SnackPosition.BOTTOM,
                                    );
                                  } catch (e) {
                                    if (mounted) {
                                      setState(() {
                                        _isSavingNotes = false;
                                      });
                                    }
                                    Get.snackbar(
                                      'Error',
                                      'Could not save site visit notes: $e',
                                      snackPosition: SnackPosition.BOTTOM,
                                    );
                                  }
                                },
                          child: _isSavingNotes
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Save Notes'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Divider(height: 1, color: theme.MstrokeColor),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
              child: Row(
                children: [
                  Expanded(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFB43DFF), Color(0xFF8B00D9)],
                        ),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          Navigator.pop(context);
                          try {
                            final targetJobId = await _resolveSiteVisitJobId(
                              sv,
                            );
                            if (targetJobId == null) {
                              Get.snackbar(
                                'Notice',
                                'No job card is linked with this site visit.',
                                snackPosition: SnackPosition.BOTTOM,
                              );
                              return;
                            }
                            Get.toNamed(
                              Routes.jobDetails,
                              arguments: targetJobId,
                            );
                          } catch (e) {
                            Get.snackbar(
                              'Error',
                              'Could not open the site visit card: $e',
                              snackPosition: SnackPosition.BOTTOM,
                            );
                          }
                        },
                        icon: const Icon(Icons.arrow_forward, size: 16),
                        label: const Text('Open Site Visit Card'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.transparent,
                          shadowColor: Colors.transparent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(24),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton(
                    onPressed: () {
                      Navigator.pop(context);
                      widget.onDelete();
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFDC2626),
                      side: const BorderSide(color: Color(0xFFFCA5A5)),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    child: const Text('Delete'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
