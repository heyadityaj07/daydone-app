import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/employees_side/Employe_home_controller.dart';
import 'package:day_done/controller/employees_side/employee_notification_controller.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/views/employes_Side/bottemsheets/job_photos_notes_sheet.dart';
import 'package:day_done/views/employes_Side/bottemsheets/skip_job_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class EmployeHome extends GetView<EmployeHomeController> {
  const EmployeHome({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<EmployeeNotificationController>()) {
      Get.put(EmployeeNotificationController());
    }
    final theme = ThemeConfig(context);
    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value && controller.allJobs.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          final displayJobs = controller.displayJobs;

          return RefreshIndicator(
            onRefresh: () async => controller.refreshData(),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  /// ---------------- HEADER ----------------
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "My Jobs",
                              style: outfitBold(
                                fontSize: 28,
                                color: theme.MprimaryText,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Obx(
                              () => Row(
                                children: [
                                  Icon(
                                    Icons.calendar_today_outlined,
                                    size: 14,
                                    color: theme.activeColor,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    controller.rangeLabel,
                                    style: outfitMedium(
                                      fontSize: 14,
                                      color: theme.MsecondaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => Get.toNamed(Routes.employeeNotification),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.McardBackground,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: theme.MstrokeColor),
                          ),
                          child: Obx(() {
                            final unreadCount =
                                Get.find<EmployeeNotificationController>()
                                    .unreadCount;
                            return SizedBox(
                              width: 24,
                              height: 24,
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Icon(
                                    Icons.notifications_none_outlined,
                                    color: theme.MprimaryText,
                                    size: 24,
                                  ),
                                  if (unreadCount > 0)
                                    Positioned(
                                      right: -4,
                                      top: -4,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 4,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.red,
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        constraints: const BoxConstraints(
                                          minWidth: 16,
                                          minHeight: 16,
                                        ),
                                        child: Center(
                                          child: Text(
                                            unreadCount > 99
                                                ? '99+'
                                                : '$unreadCount',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 9,
                                              fontWeight: FontWeight.bold,
                                            ),
                                            textAlign: TextAlign.center,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            );
                          }),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  /// ---------------- TODAY'S TASKS BANNER ----------------
                  _buildStatsBanner(context),

                  const SizedBox(height: 32),

                  /// ---------------- DATE PICKER NAVIGATION BAR ----------------
                  Center(
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: theme.McardBackground,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: theme.MstrokeColor),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Prev Button
                          GestureDetector(
                            onTap: () => controller.goToPrevious(),
                            behavior: HitTestBehavior.opaque,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.chevron_left,
                                    size: 18,
                                    color: theme.MsecondaryText,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    "Prev",
                                    style: outfitMedium(
                                      fontSize: 13,
                                      color: theme.MsecondaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          Container(
                            width: 1,
                            height: 20,
                            color: theme.MstrokeColor,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                          ),
                          // Today's Jobs Button
                          Obx(() {
                            final isTodaySelected = controller.isTodayRange;
                            return GestureDetector(
                              onTap: () => controller.goToToday(),
                              behavior: HitTestBehavior.opaque,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: isTodaySelected
                                      ? primary
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(999),
                                  boxShadow: isTodaySelected
                                      ? [
                                          BoxShadow(
                                            color: primary.withValues(
                                              alpha: 0.3,
                                            ),
                                            blurRadius: 8,
                                            offset: const Offset(0, 3),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.calendar_today_outlined,
                                      size: 14,
                                      color: isTodaySelected
                                          ? Colors.white
                                          : theme.activeColor,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      "Today's Jobs",
                                      style: outfitBold(
                                        fontSize: 13,
                                        color: isTodaySelected
                                            ? Colors.white
                                            : theme.MsecondaryText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                          Container(
                            width: 1,
                            height: 20,
                            color: theme.MstrokeColor,
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                          ),
                          // Next Button
                          GestureDetector(
                            onTap: () => controller.goToNext(),
                            behavior: HitTestBehavior.opaque,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 8,
                              ),
                              child: Row(
                                children: [
                                  Text(
                                    "Next",
                                    style: outfitMedium(
                                      fontSize: 13,
                                      color: theme.MsecondaryText,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(
                                    Icons.chevron_right,
                                    size: 18,
                                    color: theme.MsecondaryText,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),

                  /// ---------------- DATE RANGE PRESET PILLS ----------------
                  _buildRangeSelectorPills(context, theme),

                  Obx(
                    () => controller.showSiteVisitsOnly.value
                        ? _buildSiteVisitFilterBanner()
                        : const SizedBox.shrink(),
                  ),
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 24),

                  /// ---------------- DYNAMIC JOBS LIST ----------------
                  if (displayJobs.isEmpty)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        vertical: 60,
                        horizontal: 24,
                      ),
                      decoration: BoxDecoration(
                        color: theme.McardBackground,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: theme.MstrokeColor),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: controller.showSiteVisitsOnly.value
                                  ? const Color(0xFFEFF6FF)
                                  : theme.isDarkMode
                                  ? theme.MsecondaryBackground
                                  : Colors.blue.shade50,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.work_outline,
                              size: 32,
                              color: controller.showSiteVisitsOnly.value
                                  ? const Color(0xFF60A5FA)
                                  : theme.activeColor,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            controller.showSiteVisitsOnly.value
                                ? "No site visits"
                                : "No jobs scheduled",
                            style: outfitBold(
                              fontSize: 18,
                              color: theme.MprimaryText,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            controller.showSiteVisitsOnly.value
                                ? "No site visits scheduled for this date."
                                : "You're all clear! There are no jobs scheduled for this date.",
                            textAlign: TextAlign.center,
                            style: outfitRegular(
                              fontSize: 14,
                              color: theme.MsecondaryText,
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final isDesktop = constraints.maxWidth > 900;
                        final isTablet =
                            constraints.maxWidth > 600 &&
                            constraints.maxWidth <= 900;
                        int crossAxisCount = isDesktop ? 3 : (isTablet ? 2 : 1);
                        double spacing = 20.0;
                        double width =
                            (constraints.maxWidth -
                                (spacing * (crossAxisCount - 1))) /
                            crossAxisCount;

                        return Wrap(
                          spacing: spacing,
                          runSpacing: spacing,
                          children: displayJobs.map((job) {
                            return SizedBox(
                              key: ValueKey(job.id),
                              width: width,
                              child: _jobCardItem(job, context),
                            );
                          }).toList(),
                        );
                      },
                    ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildStatsBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF2563EB),
            Color(0xFF1E3A8A),
          ], // from blue-600 to blue-900
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withValues(alpha: 0.2),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Obx(() {
            final title = controller.isTodayRange
                ? "Today's Tasks"
                : "Total Tasks";
            return Text(
              "$title (${controller.todayTotal.value})",
              style: outfitBold(fontSize: 18, color: Colors.white),
            );
          }),
          Row(
            children: [
              _statBannerItem(
                "Completed",
                controller.todayCompleted.value.toString(),
              ),
              const SizedBox(width: 24),
              _statBannerItem(
                "Remaining",
                controller.todayRemaining.value.toString(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statBannerItem(String label, String value) {
    return Column(
      children: [
        Text(value, style: outfitBold(fontSize: 22, color: Colors.white)),
        const SizedBox(height: 4),
        Text(
          label,
          style: outfitRegular(
            fontSize: 12,
            color: Colors.white.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }

  Widget _buildSiteVisitFilter(ThemeConfig theme) {
    return Obx(() {
      final isSelected = controller.showSiteVisitsOnly.value;
      return GestureDetector(
        onTap: () {
          controller.showSiteVisitsOnly.value = !isSelected;
          controller.refreshData();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF9333EA) : theme.McardBackground,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isSelected ? const Color(0xFF9333EA) : theme.MstrokeColor,
            ),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: const Color(0xFF9333EA).withValues(alpha: 0.2),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.content_paste_go_outlined,
                size: 13,
                color: isSelected ? Colors.white : theme.MsecondaryText,
              ),
              const SizedBox(width: 5),
              Text(
                'Site Visits',
                style: outfitMedium(
                  fontSize: 12,
                  color: isSelected ? Colors.white : theme.MsecondaryText,
                ),
              ),
              if (isSelected) ...[
                const SizedBox(width: 5),
                const Icon(Icons.close, size: 13, color: Colors.white),
              ],
            ],
          ),
        ),
      );
    });
  }

  Widget _buildSiteVisitFilterBanner() {
    return Center(
      child: Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0xFFFAF5FF),
          border: Border.all(color: const Color(0xFFE9D5FF)),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Showing Site Visits only',
              style: TextStyle(color: Color(0xFF7E22CE), fontSize: 12),
            ),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: () {
                controller.showSiteVisitsOnly.value = false;
                controller.refreshData();
              },
              child: const Text(
                'Show all jobs',
                style: TextStyle(
                  color: Color(0xFF7E22CE),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _jobCardItem(HomeJobModel job, BuildContext context) {
    final theme = ThemeConfig(context);
    final status = job.status.toLowerCase();
    final bool isCompleted = status == 'completed';
    final scheduleDate = job.effectiveScheduledDate;

    final today = DateTime(
      DateTime.now().year,
      DateTime.now().month,
      DateTime.now().day,
    );

    bool isToday = false;
    bool isOverdue = false;

    if (scheduleDate != null) {
      final start = DateTime(
        scheduleDate.year,
        scheduleDate.month,
        scheduleDate.day,
      );
      final end = job.endDate != null
          ? DateTime(job.endDate!.year, job.endDate!.month, job.endDate!.day)
          : start;

      isToday = !start.isAfter(today) && !end.isBefore(today);
      isOverdue = !isCompleted && end.isBefore(today);
    }

    final progressResult = controller.getJobProgress(job);
    final completedTasksCount = progressResult['completed'] as int;
    final totalTasks = progressResult['total'] as int;
    final progressPercentage = progressResult['percentage'] as double;

    final isExpanded = controller.expandedJobs.contains(job.id);
    final tasks = controller.getTodosForUser(job);

    return GestureDetector(
      onTap: () => Get.toNamed(Routes.employeeJobDetail, arguments: job.id),
      child: Container(
        decoration: BoxDecoration(
          color: isCompleted
              ? (theme.isDarkMode
                    ? theme.MsecondaryBackground
                    : Colors.grey.shade50)
              : theme.McardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: job.isSiteVisit
                ? const Color(0xFFD8B4FE)
                : theme.MstrokeColor,
            width: job.isSiteVisit ? 1.3 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            if (job.isSiteVisit || isToday || isOverdue)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 4,
                child: Container(
                  color: job.isSiteVisit
                      ? const Color(0xFF9333EA)
                      : (isToday ? Colors.blue : Colors.red),
                ),
              ),
            Column(
              children: [
                Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(
                        left: 24,
                        right: 20,
                        top: 20,
                        bottom: 20,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  job.jobReference.isNotEmpty
                                      ? job.jobReference
                                      : (job.title.isNotEmpty
                                            ? job.title
                                            : 'Untitled Job'),
                                  style:
                                      outfitBold(
                                        fontSize: 18,
                                        color: isCompleted
                                            ? theme.MsecondaryText
                                            : theme.MprimaryText,
                                      ).copyWith(
                                        decoration: isCompleted
                                            ? TextDecoration.lineThrough
                                            : null,
                                      ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (job.isSiteVisit)
                                Container(
                                  margin: const EdgeInsets.only(left: 8),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF3E8FF),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Text(
                                    'Site Visit',
                                    style: TextStyle(
                                      color: Color(0xFF9333EA),
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          if (isOverdue) ...[
                            const SizedBox(height: 6),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.error_outline_rounded,
                                  color: Colors.red.shade600,
                                  size: 14,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Overdue',
                                  style: outfitMedium(
                                    fontSize: 12,
                                    color: Colors.red.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 16),

                          Row(
                            children: [
                              Icon(
                                Icons.calendar_today_outlined,
                                size: 16,
                                color: theme.MsecondaryText,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                scheduleDate != null
                                    ? DateFormat(
                                        'dd/MM/yyyy',
                                      ).format(scheduleDate)
                                    : 'No date',
                                style: outfitRegular(
                                  fontSize: 14,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                Icons.access_time,
                                size: 16,
                                color: theme.MsecondaryText,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                (job.noTimeRequired || scheduleDate == null)
                                    ? (job.isSiteVisit ? 'Any time' : 'No time')
                                    : DateFormat('HH:mm').format(scheduleDate),
                                style: outfitRegular(
                                  fontSize: 14,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: theme.isDarkMode
                                  ? theme.MsecondaryBackground
                                  : Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.business_outlined,
                                      size: 14,
                                      color: theme.MprimaryText,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        job.customerName,
                                        style: outfitMedium(
                                          fontSize: 13,
                                          color: theme.MprimaryText,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                                if (job.customerAddress.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Icon(
                                        Icons.location_on_outlined,
                                        size: 14,
                                        color: theme.MsecondaryText,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          job.customerAddress,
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
                                ],
                              ],
                            ),
                          ),

                          if (job.tags != null && job.tags!.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: job.tags!.map((tag) {
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade50.withValues(
                                      alpha: 0.8,
                                    ),
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.local_offer_outlined,
                                        size: 10,
                                        color: Colors.blue.shade700,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        tag,
                                        style: outfitMedium(
                                          fontSize: 11,
                                          color: Colors.blue.shade700,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ],

                          const SizedBox(height: 20),

                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Progress',
                                    style: outfitRegular(
                                      fontSize: 12,
                                      color: theme.MsecondaryText,
                                    ),
                                  ),
                                  Text(
                                    '$completedTasksCount/$totalTasks',
                                    style: outfitMedium(
                                      fontSize: 12,
                                      color: theme.MsecondaryText,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(10),
                                child: LinearProgressIndicator(
                                  value: totalTasks > 0
                                      ? (completedTasksCount / totalTasks)
                                      : 0.0,
                                  backgroundColor: theme.isDarkMode
                                      ? Colors.grey.shade800
                                      : Colors.grey.shade200,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    progressPercentage == 100.0
                                        ? Colors.green.shade600
                                        : Colors.blue.shade600,
                                  ),
                                  minHeight: 6,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      child: Container(
                        width: 4,
                        decoration: BoxDecoration(
                          color: isCompleted
                              ? Colors.transparent
                              : (isToday
                                    ? Colors.blue.shade500
                                    : (isOverdue
                                          ? Colors.red.shade500
                                          : Colors.transparent)),
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(20),
                            bottomLeft: Radius.circular(20),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                if (isExpanded) ...[
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Tasks",
                              style: outfitBold(
                                fontSize: 16,
                                color: theme.MprimaryText,
                              ),
                            ),
                            Row(
                              children: [
                                IconButton(
                                  onPressed: () {
                                    Get.bottomSheet(
                                      JobPhotosNotesSheet(job: job),
                                      isScrollControlled: true,
                                      backgroundColor: Colors.transparent,
                                    );
                                  },
                                  icon: const Icon(
                                    Icons.camera_alt_outlined,
                                    color: primaryTheme,
                                    size: 20,
                                  ),
                                  tooltip: "Photos & Notes",
                                ),
                                if (!isCompleted)
                                  IconButton(
                                    onPressed: () {
                                      Get.bottomSheet(
                                        SkipJobBottomSheet(
                                          jobId: job.id,
                                          onSkip: (reason, photo) =>
                                              controller.skipJob(
                                                jobId: job.id,
                                                reason: reason,
                                                photo: photo,
                                              ),
                                        ),
                                        isScrollControlled: true,
                                        backgroundColor: Colors.transparent,
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.skip_next_outlined,
                                      color: Colors.red,
                                      size: 20,
                                    ),
                                    tooltip: "Skip Job",
                                  ),
                                if (controller.certificatesEnabled.value ||
                                    controller.wasteManagementEnabled.value)
                                  IconButton(
                                    onPressed: () {
                                      Get.toNamed(
                                        Routes.employeeCertificates,
                                        arguments: job.id,
                                      );
                                    },
                                    icon: const Icon(
                                      Icons.assignment_outlined,
                                      color: Colors.green,
                                      size: 20,
                                    ),
                                    tooltip: "Create Certificate",
                                  ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (tasks.isEmpty)
                          Text(
                            "No tasks assigned",
                            style: outfitRegular(
                              fontSize: 14,
                              color: theme.MsecondaryText,
                            ),
                          )
                        else
                          ...tasks.map(
                            (task) => _buildTaskItem(job.id, task, context),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ), // closes inner Column
          ],
        ), // closes outer Stack
      ), // closes GestureDetector child Container
    ); // closes GestureDetector
  }

  Widget _buildTaskItem(String jobId, dynamic task, BuildContext context) {
    final theme = ThemeConfig(context);

    // Safely extract task properties
    bool isDone = false;
    String taskName = 'Task';
    String taskId = '';

    if (task is Map) {
      isDone = task['completedAt'] != null || task['completed'] == true;
      taskName =
          task['title']?.toString() ?? task['name']?.toString() ?? 'Task';
      taskId = task['id']?.toString() ?? taskName;
    } else if (task is String) {
      taskName = task;
      taskId = task;
    }

    final isSelectionMode = controller.isSelectionMode.value;
    final isSelected = controller.selectedTasks.contains("$jobId|$taskId");

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDone
            ? theme.MprimaryBackground.withOpacity(0.3)
            : primaryTheme.withOpacity(0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isSelected
              ? primaryTheme
              : (isDone ? Colors.transparent : primaryTheme.withOpacity(0.1)),
        ),
      ),
      child: Row(
        children: [
          if (isSelectionMode && !isDone)
            Checkbox(
              value: isSelected,
              onChanged: (_) => controller.toggleTaskSelection(jobId, taskId),
              activeColor: primaryTheme,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  taskName,
                  style: isDone
                      ? outfitMedium(
                          fontSize: 14,
                          color: theme.MsecondaryText,
                        ).copyWith(decoration: TextDecoration.lineThrough)
                      : outfitMedium(fontSize: 14, color: theme.MprimaryText),
                ),
              ],
            ),
          ),
          if (!isSelectionMode)
            Icon(
              isDone ? Icons.check_circle : Icons.radio_button_unchecked,
              color: isDone ? Colors.green : theme.MsecondaryText,
              size: 20,
            ),
        ],
      ),
    );
  }

  Widget _buildRangeSelectorPills(BuildContext context, ThemeConfig theme) {
    return Obx(() {
      final currentPreset = controller.preset.value;

      return Center(
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _presetPill(
                label: "By Week",
                isSelected: currentPreset == 'week',
                onTap: () => controller.setPreset('week'),
                theme: theme,
              ),
              _presetPill(
                label: "By Month",
                isSelected: currentPreset == 'month',
                onTap: () => controller.setPreset('month'),
                theme: theme,
              ),
              _presetPill(
                label: "Custom",
                icon: Icons.calendar_month_outlined,
                isSelected: currentPreset == 'custom',
                onTap: () async {
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2030),
                    initialDateRange:
                        controller.customStart.value != null &&
                            controller.customEnd.value != null
                        ? DateTimeRange(
                            start: controller.customStart.value!,
                            end: controller.customEnd.value!,
                          )
                        : null,
                    builder: (context, child) {
                      final isDark = theme.isDarkMode;
                      return Theme(
                        data: Theme.of(context).copyWith(
                          scaffoldBackgroundColor: theme.MprimaryBackground,
                          colorScheme: isDark
                              ? ColorScheme.dark(
                                  primary: primary,
                                  onPrimary: Colors.white,
                                  surface: theme.McardBackground,
                                  onSurface: theme.MprimaryText,
                                  secondary: primary,
                                  onSecondary: Colors.white,
                                )
                              : ColorScheme.light(
                                  primary: primary,
                                  onPrimary: Colors.white,
                                  surface: theme.McardBackground,
                                  onSurface: theme.MprimaryText,
                                  secondary: primary,
                                  onSecondary: Colors.white,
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
                    controller.setCustomRange(picked.start, picked.end);
                  }
                },
                theme: theme,
              ),
              const SizedBox(width: 8),
              _buildSiteVisitFilter(theme),
            ],
          ),
        ),
      );
    });
  }

  Widget _presetPill({
    required String label,
    IconData? icon,
    required bool isSelected,
    required VoidCallback onTap,
    required ThemeConfig theme,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? primary : theme.McardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? primary : theme.MstrokeColor),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: primary.withValues(alpha: 0.25),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 13,
                color: isSelected ? Colors.white : theme.MsecondaryText,
              ),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style: outfitMedium(
                fontSize: 12,
                color: isSelected ? Colors.white : theme.MsecondaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
