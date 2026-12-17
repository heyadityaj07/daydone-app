import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/employees_side/employee_calendar_controller.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/model/holiday_request_model.dart';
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

class EmployeeCalendarScreen extends GetView<EmployeeCalendarController> {
  const EmployeeCalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Get.put(EmployeeCalendarController());
    final theme = ThemeConfig(context);

    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      body: SafeArea(
        child: Column(
          children: [
            // ── HEADER ──────────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Calendar',
                          style: outfitBold(
                            fontSize: 24,
                            color: theme.MprimaryText,
                          ),
                        ),
                        Text(
                          'Your Personalised schedule.',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: outfitRegular(
                            fontSize: 14,
                            color: theme.MsecondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Obx(
                    () => CalendarLayoutToggle(
                      value: controller.layout.value,
                      onChanged: (v) => controller.layout.value = v,
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => showPrivateEventSheet(
                      context,
                      date: controller.selectedDate.value,
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: theme.MsecondaryBackground,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.lock_clock_outlined,
                        size: 18,
                        color: primary,
                        semanticLabel: 'New Private Event',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () => Get.toNamed(Routes.holiday),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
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
            ),

            // ── SEARCH BAR ────────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: TextField(
                onChanged: (v) => controller.searchQuery.value = v,
                decoration: InputDecoration(
                  hintText: 'Search jobs, customers...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  filled: true,
                  fillColor: theme.McardBackground,
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: theme.MstrokeColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: theme.MstrokeColor),
                  ),
                ),
              ),
            ),

            // ── VIEW TYPE TOGGLE ──────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Container(
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: theme.MstrokeColor, width: 0.5),
                  ),
                ),
                child: Row(
                  children: [
                    _viewTab('Daily', context),
                    _viewTab('Weekly', context),
                    _viewTab('Monthly', context),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 8),

            // ── DATE NAVIGATION ───────────────────────────────────────────────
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
                              fontSize: 16,
                              color: theme.MprimaryText,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        Obx(
                          () => !controller.isToday()
                              ? GestureDetector(
                                  onTap: () => controller.goToToday(),
                                  child: Text(
                                    'Today',
                                    style: outfitMedium(
                                      fontSize: 12,
                                      color: primary,
                                    ),
                                  ),
                                )
                              : const SizedBox(height: 14),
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

            // ── CONTENT AREA ──────────────────────────────────────────────────
            Expanded(
              child: Obx(() {
                controller.privateEvents.toList();
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (controller.layout.value == CalendarLayout.schedule) {
                  return _buildScheduleView(context);
                }
                if (controller.selectedView.value == 'Daily') {
                  return _buildDailyView(context);
                } else if (controller.selectedView.value == 'Weekly') {
                  return _buildWeeklyView(context, theme);
                } else {
                  return SingleChildScrollView(
                    child: _buildMonthlyView(context),
                  );
                }
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _viewTab(String title, BuildContext context) {
    final theme = ThemeConfig(context);
    return Obx(() {
      bool isActive = controller.selectedView.value == title;
      return Expanded(
        child: GestureDetector(
          onTap: () => controller.setViewType(title),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  title,
                  style: outfitMedium(
                    fontSize: 14,
                    color: isActive ? primary : theme.MsecondaryText,
                  ),
                ),
              ),
              if (isActive)
                Container(height: 2, width: double.infinity, color: primary),
            ],
          ),
        ),
      );
    });
  }

  // ── SCHEDULE LAYOUT ────────────────────────────────────────────────────────
  Widget _buildScheduleView(BuildContext context) {
    final view = controller.selectedView.value;
    // Rebuild when tasks change (they drive assignment and progress).
    controller.tasks.length;

    void openDay(DateTime date) {
      controller.selectedDate.value = date;
      controller.focusedDay.value = date;
      controller.setViewType('Daily');
    }

    if (view == 'Monthly') {
      final month = controller.focusedDay.value;
      return ScheduleMonthView(
        month: month,
        days: [for (final date in monthGridDates(month)) _scheduleDay(date)],
        onDayTap: openDay,
        onPreviousMonth: controller.previousDay,
        onNextMonth: controller.nextDay,
      );
    }

    final date = controller.selectedDate.value;
    final dates = view == 'Weekly' ? weekOf(date) : [date];
    return TimeGridView(
      key: ValueKey('$view-${DateUtils.dateOnly(dates.first)}'),
      days: [for (final d in dates) _scheduleDay(d)],
      onDayTap: openDay,
    );
  }

  ScheduleDay _scheduleDay(DateTime date) {
    return ScheduleDay(
      date: date,
      entries: [
        for (final holiday in controller.getHolidaysForDate(date))
          CalendarEntry.holiday(holiday),
        for (final event in controller.getPrivateEventsForDate(date))
          CalendarEntry.privateEvent(
            event,
            date,
            onTap: () =>
                showPrivateEventSheet(Get.context!, event: event, date: date),
          ),
        for (final visit in controller.getSiteVisitsForDate(date))
          CalendarEntry.siteVisit(
            visit,
            timeLabel: controller.formatTime(visit.scheduledAt),
          ),
        for (final job in controller.getJobsForDate(date)) _scheduleJob(job),
      ],
    );
  }

  CalendarEntry _scheduleJob(HomeJobModel job) {
    final progress = controller.getJobProgress(job);
    final total = progress['total'] as int;
    final time = controller.formatTime(
      job.scheduledAt,
      noTime: job.noTimeRequired,
    );
    return CalendarEntry.job(
      job,
      // Midnight is how a date without a time is stored.
      timeLabel: time == '00:00' ? '' : time,
      details: [
        if (total > 0) '${progress['completed']}/$total tasks done',
        job.propertyAddress.isNotEmpty
            ? job.propertyAddress
            : job.customerAddress,
      ],
      onTap: () => Get.toNamed(Routes.employeeJobDetail, arguments: job.id),
    );
  }

  // ── DAILY VIEW ─────────────────────────────────────────────────────────────
  Widget _buildDailyView(BuildContext context) {
    final theme = ThemeConfig(context);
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
            Icon(
              Icons.calendar_today_outlined,
              size: 64,
              color: theme.MstrokeColor,
            ),
            const SizedBox(height: 16),
            Text(
              'No jobs scheduled',
              style: outfitBold(fontSize: 18, color: theme.MprimaryText),
            ),
            Text(
              'You have no jobs scheduled for this day.',
              style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
            ),
          ],
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        ...dayHolidays.map((h) => _dailyHolidayCard(h, context)),
        ...dayEvents.map((e) => PrivateEventCard(event: e, date: date)),
        ...daySiteVisits.map((sv) => _siteVisitCard(sv, context)),
        ...dayJobs.map((job) => _dailyJobCard(job, context)),
      ],
    );
  }

  Widget _dailyHolidayCard(HolidayRequest holiday, BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF10B981).withValues(alpha: 0.3),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF10B981).withValues(alpha: 0.08),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 4,
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF10B981), Color(0xFF34D399)],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981).withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.beach_access_rounded,
                            color: Color(0xFF10B981),
                            size: 24,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              holiday.employeeName.isNotEmpty
                                  ? holiday.employeeName
                                  : 'On Holiday',
                              style: outfitBold(
                                fontSize: 16,
                                color: theme.MprimaryText,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'On Holiday / Leave',
                              style: outfitRegular(
                                fontSize: 12,
                                color: const Color(0xFF10B981),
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
                          color: const Color(0xFF10B981).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFF10B981).withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.check_circle_rounded,
                              size: 13,
                              color: Color(0xFF10B981),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Approved',
                              style: outfitMedium(
                                fontSize: 11,
                                color: const Color(0xFF10B981),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (holiday.note.trim().isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: theme.MsecondaryBackground,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.notes_rounded,
                            size: 16,
                            color: theme.MsecondaryText,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              holiday.note.trim(),
                              style: outfitRegular(
                                fontSize: 13,
                                color: theme.MsecondaryText,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 14,
                            color: theme.MsecondaryText,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            DateFormat('dd MMMM yyyy').format(holiday.startDate),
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
                          color: const Color(0xFF10B981).withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '${holiday.duration} day${holiday.duration == '1' ? '' : 's'}',
                          style: outfitMedium(
                            fontSize: 11,
                            color: const Color(0xFF10B981),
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
      ),
    );
  }

  Widget _dailyJobCard(HomeJobModel job, BuildContext context) {
    final theme = ThemeConfig(context);
    final timeStr = controller.formatTime(
      job.scheduledAt,
      noTime: job.noTimeRequired,
    );
    final progress = controller.getJobProgress(job);
    final isExpanded = controller.expandedJobs.contains(job.id);
    final assignedEmployees =
        job.assignedEmployees
            ?.map(
              (id) =>
                  controller.employees.firstWhereOrNull((e) => e['id'] == id),
            )
            .whereType<Map<String, dynamic>>()
            .toList() ??
        [];

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor, width: 1),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () =>
                Get.toNamed(Routes.employeeJobDetail, arguments: job.id),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Text(
                              job.title,
                              style: outfitBold(
                                fontSize: 18,
                                color: theme.MprimaryText,
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (job.status == 'completed')
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.green.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Text(
                                  'Completed',
                                  style: TextStyle(
                                    color: Colors.green,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      // Icon(
                      //   isExpanded
                      //       ? Icons.keyboard_arrow_up
                      //       : Icons.keyboard_arrow_down,
                      //   color: theme.MsecondaryText,
                      // ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _jobInfoRow(Icons.person_outline, job.customerName, theme),
                  _jobInfoRow(
                    Icons.location_on_outlined,
                    job.customerAddress,
                    theme,
                  ),
                  _jobInfoRow(
                    Icons.access_time,
                    'Time: $timeStr',
                    theme,
                    isBold: false,
                  ),

                  // Progress Bar
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Progress',
                        style: outfitRegular(
                          fontSize: 12,
                          color: theme.MsecondaryText,
                        ),
                      ),
                      Text(
                        '${progress['completed']}/${progress['total']} tasks completed',
                        style: outfitMedium(
                          fontSize: 12,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progress['percentage'],
                      backgroundColor: theme.MstrokeColor,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        progress['percentage'] == 1.0 ? Colors.green : primary,
                      ),
                      minHeight: 8,
                    ),
                  ),

                  if (job.showDescriptionToEmployees &&
                      job.description.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        job.description,
                        style: outfitRegular(
                          fontSize: 14,
                          color: theme.MsecondaryText,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),

                  if (job.tags != null && job.tags!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: job.tags!
                            .map(
                              (tag) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: primary.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.tag,
                                      size: 10,
                                      color: primary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      tag.toString(),
                                      style: outfitMedium(
                                        fontSize: 10,
                                        color: primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ),

                  if (assignedEmployees.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Team Members:',
                            style: outfitRegular(
                              fontSize: 12,
                              color: theme.MsecondaryText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              ...assignedEmployees
                                  .take(4)
                                  .map((e) => _avatar(e, context)),
                              if (assignedEmployees.length > 4)
                                CircleAvatar(
                                  radius: 14,
                                  backgroundColor: theme.MstrokeColor,
                                  child: Text(
                                    '+${assignedEmployees.length - 4}',
                                    style: const TextStyle(fontSize: 10),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),

          // if (isExpanded)
          //   Container(
          //     width: double.infinity,
          //     padding: const EdgeInsets.all(16),
          //     color: theme.MsecondaryBackground.withOpacity(0.5),
          //     child: Column(
          //       crossAxisAlignment: CrossAxisAlignment.start,
          //       children: [
          //         Text(
          //           'TASKS',
          //           style: outfitBold(fontSize: 14, color: theme.MprimaryText),
          //         ),
          //         const SizedBox(height: 12),
          //         ...controller
          //             .getItemsForJob(job)
          //             .map((task) => _taskItem(job, task, context)),
          //         const SizedBox(height: 12),
          //         // ElevatedButton(
          //         //   onPressed: () => Get.toNamed(
          //         //     Routes.employeeJob,
          //         //     arguments: {'jobId': job.id},
          //         //   ),
          //         //   style: ElevatedButton.styleFrom(
          //         //     backgroundColor: primary,
          //         //     foregroundColor: Colors.white,
          //         //     minimumSize: const Size(double.infinity, 44),
          //         //     shape: RoundedRectangleBorder(
          //         //       borderRadius: BorderRadius.circular(8),
          //         //     ),
          //         //   ),
          //         //   child: const Text('View Full Job Details'),
          //         // ),
          //       ],
          //     ),
          //   ),
        ],
      ),
    );
  }

  Widget _avatar(Map<String, dynamic> employee, BuildContext context) {
    final name = employee['fullName'] ?? employee['name'] ?? 'U';
    final url = employee['profilePictureUrl'];
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: CircleAvatar(
        radius: 14,
        backgroundImage: url != null ? NetworkImage(url) : null,
        backgroundColor: primary.withOpacity(0.1),
        child: url == null
            ? Text(
                name[0].toUpperCase(),
                style: const TextStyle(fontSize: 10, color: primary),
              )
            : null,
      ),
    );
  }

  Widget _taskItem(
    HomeJobModel job,
    Map<String, dynamic> task,
    BuildContext context,
  ) {
    final theme = ThemeConfig(context);
    final bool completed = task['completed'] == true;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task['title'] ?? task['name'] ?? 'Untitled Task',
                  style: TextStyle(
                    fontSize: 14,
                    color: theme.MprimaryText,
                    fontWeight: FontWeight.w700,
                    decoration: completed ? TextDecoration.lineThrough : null,
                  ),
                ),
              ],
            ),
          ),
          if (!completed)
            IconButton(
              onPressed: () => _showCompletionDialog(job, task, context),
              icon: const Icon(Icons.check_circle_outline, color: Colors.green),
              visualDensity: VisualDensity.compact,
            )
          else
            const Icon(Icons.check_circle, color: Colors.green, size: 20),
        ],
      ),
    );
  }

  void _showCompletionDialog(
    HomeJobModel job,
    Map<String, dynamic> task,
    BuildContext context,
  ) {
    Get.dialog(
      AlertDialog(
        title: const Text('Mark Task as Complete?'),
        content: Text(
          'Are you sure you want to mark "${task['title'] ?? task['name']}" as completed?',
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              controller.updateTaskStatus(job, task['id'], true);
              Get.back();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
            ),
            child: const Text('Mark Complete'),
          ),
        ],
      ),
    );
  }

  Widget _jobInfoRow(
    IconData icon,
    String text,
    ThemeConfig theme, {
    bool isBold = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: theme.MsecondaryText),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: isBold
                  ? outfitBold(fontSize: 13, color: theme.MprimaryText)
                  : outfitRegular(fontSize: 13, color: theme.MsecondaryText),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _siteVisitCard(SiteVisit sv, BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF7C3AED).withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF7C3AED).withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.content_paste_go, color: Color(0xFF7C3AED), size: 18),
              SizedBox(width: 8),
              Text(
                'Site Visit',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF7C3AED),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            sv.customerName,
            style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
          ),
          Text(
            sv.customerAddress,
            style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
          ),
        ],
      ),
    );
  }

  // ── WEEKLY VIEW ────────────────────────────────────────────────────────────
  Widget _buildWeeklyView(BuildContext context, ThemeConfig theme) {
    final current = controller.selectedDate.value;
    final startOfWeek = current.subtract(Duration(days: current.weekday % 7));

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 7,
      itemBuilder: (context, index) {
        final date = startOfWeek.add(Duration(days: index));
        final dayJobs = controller.getJobsForDate(date);
        final isToday = isSameDay(date, DateTime.now());
        final remainingTasks = controller.getIncompleteTasksCountForDate(date);
        final eventCount = controller.getPrivateEventsForDate(date).length;

        return GestureDetector(
          onTap: () {
            controller.selectedDate.value = date;
            controller.setViewType('Daily');
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isToday ? primary : theme.MstrokeColor,
                width: isToday ? 2 : 1,
              ),
            ),
            child: Row(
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
                        '${date.day}',
                        style: outfitBold(
                          fontSize: 18,
                          color: isToday ? white : theme.MprimaryText,
                        ),
                      ),
                      Text(
                        DateFormat('E').format(date).toUpperCase(),
                        style: outfitRegular(
                          fontSize: 10,
                          color: isToday ? white : theme.MsecondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormat('EEEE').format(date),
                        style: outfitBold(
                          fontSize: 16,
                          color: theme.MprimaryText,
                        ),
                      ),
                      if (eventCount > 0)
                        Text(
                          '$eventCount private event${eventCount != 1 ? 's' : ''}',
                          style: outfitRegular(
                            fontSize: 13,
                            color: kPrivateEventColor,
                          ),
                        ),
                      Text(
                        dayJobs.isEmpty
                            ? 'No jobs scheduled'
                            : '${dayJobs.length} job${dayJobs.length > 1 ? 's' : ''} • $remainingTasks remaining task${remainingTasks != 1 ? 's' : ''}',
                        style: outfitRegular(
                          fontSize: 13,
                          color: theme.MsecondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right,
                  size: 20,
                  color: theme.MsecondaryText,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ── MONTHLY VIEW ───────────────────────────────────────────────────────────
  Widget _buildMonthlyView(BuildContext context) {
    final theme = ThemeConfig(context);
    return Obx(() {
      final _ = controller.jobs.length;
      final __ = controller.selectedDate.value;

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
    });
  }

  Widget _buildMonthCell(
    DateTime day, {
    required bool isSelected,
    required bool isToday,
    required BuildContext context,
  }) {
    final theme = ThemeConfig(context);
    final jobCount = controller.getJobCountForDate(day);
    final remainingTasks = controller.getIncompleteTasksCountForDate(day);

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
                    if (controller.getPrivateEventsForDate(day).isNotEmpty) ...[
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
}
