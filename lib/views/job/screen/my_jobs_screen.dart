import 'package:day_done/widgets/motion.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/myjobs_controller.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/routes/routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class MyJobsScreen extends StatelessWidget {
  const MyJobsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<MyJobsController>()) {
      Get.put(MyJobsController());
    }
    final theme = ThemeConfig(context);

    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      appBar: AppBar(
        backgroundColor: theme.MprimaryBackground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.MprimaryText),
          onPressed: () => Get.back(),
        ),
        title: Text(
          "My Jobs",
          style: outfitBold(fontSize: 20, color: theme.MprimaryText),
        ),
      ),
      body: const MyJobsView(),
    );
  }
}

class MyJobsView extends GetView<MyJobsController> {
  const MyJobsView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Obx(() {
      if (controller.isLoading.value) {
        return const Center(child: CircularProgressIndicator());
      }

      return RefreshIndicator(
        onRefresh: () async {
          await Future.delayed(const Duration(milliseconds: 500));
        },
        child: ListView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          physics: const AlwaysScrollableScrollPhysics(),
          children: revealAll([
            // ── Header & Range Subtitle ─────────────────────────────────────
            _buildHeader(theme),
            const SizedBox(height: 16),

            // ── Today's Progress Card ───────────────────────────────────────
            _buildSummaryCard(theme),
            const SizedBox(height: 20),

            // ── Date Navigator (Prev / Today / Next) ──────────────────────
            _buildDateNavigator(context, theme),
            const SizedBox(height: 12),

            // ── Preset Pills (By Week / By Month / Custom) ─────────────────
            _buildRangeSelectorPills(context, theme),
            const SizedBox(height: 20),

            // ── Jobs List ────────────────────────────────────────────────────
            if (controller.displayJobs.isEmpty)
              _buildEmptyState(theme)
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: controller.displayJobs.length,
                itemBuilder: (context, index) {
                  final job = controller.displayJobs[index];
                  return _JobExpansionItem(job: job);
                },
              ),

            const SizedBox(height: 20),
          ]),
        ),
      );
    });
  }

  // ── Header ──────────────────────────────────────────────────────────────
  Widget _buildHeader(ThemeConfig theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "My Jobs",
          style: outfitBold(fontSize: 24, color: theme.MprimaryText),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            const Icon(Icons.calendar_today_outlined, size: 14, color: primary),
            const SizedBox(width: 6),
            Text(
              controller.rangeLabel,
              style: outfitMedium(fontSize: 13, color: theme.MsecondaryText),
            ),
          ],
        ),
      ],
    );
  }

  // ── Summary Card ────────────────────────────────────────────────────────
  Widget _buildSummaryCard(ThemeConfig theme) {
    final stats = controller.todayStats;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF2563EB), Color(0xFF1E3A8A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF2563EB).withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            controller.isTodayRange ? "Today's Tasks" : "Total Tasks",
            style: outfitBold(fontSize: 16, color: Colors.white),
          ),
          Row(
            children: [
              _summaryStat(stats['completed'].toString(), "Completed"),
              const SizedBox(width: 20),
              _summaryStat(stats['remaining'].toString(), "Remaining"),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryStat(String value, String label) {
    return Column(
      children: [
        Text(value, style: outfitBold(fontSize: 24, color: Colors.white)),
        Text(
          label,
          style: outfitRegular(
            fontSize: 11,
            color: Colors.white.withOpacity(0.7),
          ),
        ),
      ],
    );
  }

  // ── Date Navigator (Prev / Today / Next) ────────────────────────────────
  Widget _buildDateNavigator(BuildContext context, ThemeConfig theme) {
    final isToday = controller.isTodayRange;

    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: theme.MstrokeColor),
          boxShadow: [
            BoxShadow(
              color: Colors.blue.withOpacity(0.05),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Prev Button
            InkWell(
              onTap: () => controller.goToPrevious(),
              borderRadius: BorderRadius.circular(30),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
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
                        fontSize: 14,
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
            InkWell(
              onTap: () => controller.goToToday(),
              borderRadius: BorderRadius.circular(30),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: isToday ? primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: isToday
                      ? [
                          BoxShadow(
                            color: primary.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 15,
                      color: isToday ? Colors.white : primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "Today's Jobs",
                      style: outfitBold(
                        fontSize: 13,
                        color: isToday ? Colors.white : theme.MsecondaryText,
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

            // Next Button
            InkWell(
              onTap: () => controller.goToNext(),
              borderRadius: BorderRadius.circular(30),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    Text(
                      "Next",
                      style: outfitMedium(
                        fontSize: 14,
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
    );
  }

  // ── Range Selector Pills ───────────────────────────────────────────────
  Widget _buildRangeSelectorPills(BuildContext context, ThemeConfig theme) {
    final currentPreset = controller.preset.value;

    return Center(
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.center,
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
          ],
        ),
    );
  }

  Widget _presetPill({
    required String label,
    IconData? icon,
    required bool isSelected,
    required VoidCallback onTap,
    required ThemeConfig theme,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? primary : theme.McardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? primary : theme.MstrokeColor),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: primary.withOpacity(0.3),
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
                size: 14,
                color: isSelected ? Colors.white : theme.MsecondaryText,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: outfitMedium(
                fontSize: 13,
                color: isSelected ? Colors.white : theme.MsecondaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Empty State ──────────────────────────────────────────────────────────
  Widget _buildEmptyState(ThemeConfig theme) {
    return Padding(
      padding: const EdgeInsets.all(48.0),
      child: Column(
        children: [
          Icon(Icons.assignment_outlined, size: 64, color: theme.MstrokeColor),
          const SizedBox(height: 16),
          Text(
            "No jobs found",
            style: outfitBold(fontSize: 18, color: theme.MdisabledText),
          ),
          const SizedBox(height: 8),
          Text(
            "There are no jobs allocated to you for this date range.",
            textAlign: TextAlign.center,
            style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
          ),
        ],
      ),
    );
  }
}

// ── Job Card Item ────────────────────────────────────────────────────────────
class _JobExpansionItem extends GetView<MyJobsController> {
  final HomeJobModel job;
  const _JobExpansionItem({required this.job});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    final isToday = controller.isJobToday(job);
    final isOverdue = controller.isJobOverdue(job);
    final isCompleted = job.status.toLowerCase() == 'completed';

    final scheduledAtDate = job.scheduledAt;
    final jobProgress = controller.getJobProgress(job);
    final int completedCount = jobProgress['completed'] ?? 0;
    final int totalCount = jobProgress['total'] ?? 0;
    final double progress = (jobProgress['percentage'] ?? 0.0) / 100.0;

    final Color? accentColor = (isOverdue && !isCompleted)
        ? const Color(0xFFEF4444)
        : isToday
        ? primary
        : null;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: isCompleted
            ? theme.McardBackground.withOpacity(0.6)
            : theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: (isOverdue && !isCompleted)
              ? const Color(0xFFEF4444).withOpacity(0.3)
              : isToday
              ? primary.withOpacity(0.3)
              : theme.MstrokeColor,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (accentColor != null) Container(width: 4, color: accentColor),
              Expanded(
                child: InkWell(
                  onTap: () =>
                      Get.toNamed(Routes.jobDetails, arguments: job.id),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header: Title / Reference & Expansion Toggle
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                (job.jobReference.isNotEmpty)
                                    ? job.jobReference
                                    : (job.title.isNotEmpty
                                          ? job.title
                                          : "Untitled Job"),
                                style: TextStyle(
                                  fontSize: 16,
                                  color: isCompleted
                                      ? theme.MdisabledText
                                      : theme.MprimaryText,
                                  fontWeight: FontWeight.w700,
                                  decoration: isCompleted
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            // Obx(() {
                            //   final isExpanded = controller.expandedJobs
                            //       .contains(job.id);
                            //   return InkWell(
                            //     onTap: () =>
                            //         controller.toggleJobExpansion(job.id),
                            //     borderRadius: BorderRadius.circular(20),
                            //     child: Padding(
                            //       padding: const EdgeInsets.all(4.0),
                            //       child: Icon(
                            //         isExpanded
                            //             ? Icons.keyboard_arrow_up
                            //             : Icons.keyboard_arrow_down,
                            //         color: theme.MsecondaryText,
                            //         size: 24,
                            //       ),
                            //     ),
                            //   );
                            // }),
                          ],
                        ),

                        if (isOverdue && !isCompleted) ...[
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(
                                Icons.error_outline,
                                size: 14,
                                color: Color(0xFFEF4444),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                "Overdue",
                                style: outfitMedium(
                                  fontSize: 12,
                                  color: const Color(0xFFEF4444),
                                ),
                              ),
                            ],
                          ),
                        ],

                        const SizedBox(height: 12),

                        // Scheduled Date & Time
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 14,
                              color: theme.MsecondaryText,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              scheduledAtDate != null
                                  ? DateFormat(
                                      'dd/MM/yyyy',
                                    ).format(scheduledAtDate)
                                  : 'No date',
                              style: outfitRegular(
                                fontSize: 13,
                                color: theme.MsecondaryText,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(
                              Icons.access_time_outlined,
                              size: 14,
                              color: theme.MsecondaryText,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              job.noTimeRequired
                                  ? 'Any time'
                                  : (scheduledAtDate != null
                                        ? DateFormat(
                                            'HH:mm',
                                          ).format(scheduledAtDate)
                                        : 'No time'),
                              style: outfitRegular(
                                fontSize: 13,
                                color: theme.MsecondaryText,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 12),

                        // Customer & Address Box
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: theme.MsecondaryBackground.withOpacity(0.4),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (job.customerName.isNotEmpty)
                                Row(
                                  children: [
                                    Icon(
                                      Icons.business_center_outlined,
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
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              if (job.customerAddress.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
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

                        const SizedBox(height: 14),

                        // Progress Bar (matches website display)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "Progress",
                                  style: outfitRegular(
                                    fontSize: 12,
                                    color: theme.MsecondaryText,
                                  ),
                                ),
                                Text(
                                  "$completedCount/$totalCount",
                                  style: outfitMedium(
                                    fontSize: 12,
                                    color: theme.MprimaryText,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: totalCount > 0 ? progress : 0.0,
                                backgroundColor: theme.MstrokeColor,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  (progress == 1.0 && totalCount > 0)
                                      ? Colors.green
                                      : primary,
                                ),
                                minHeight: 8,
                              ),
                            ),
                          ],
                        ),

                        // // Expandable Tasks & To-Dos List
                        // Obx(() {
                        //   final isExpanded = controller.expandedJobs.contains(job.id);
                        //   if (!isExpanded) return const SizedBox.shrink();

                        //   final tasks = controller.getJobTasks(job);

                        //   return Column(
                        //     crossAxisAlignment: CrossAxisAlignment.start,
                        //     children: [
                        //       const SizedBox(height: 14),
                        //       const Divider(height: 1),
                        //       const SizedBox(height: 12),
                        //       Text(
                        //         "Tasks & To-Dos",
                        //         style: outfitBold(fontSize: 14, color: theme.MprimaryText),
                        //       ),
                        //       const SizedBox(height: 8),
                        //       if (tasks.isEmpty)
                        //         Text(
                        //           "No tasks or to-dos assigned",
                        //           style: outfitRegular(fontSize: 13, color: theme.MsecondaryText),
                        //         )
                        //       else
                        //         Column(
                        //           children: tasks
                        //               .map((task) => _buildTaskCheckTile(job.id, task, context))
                        //               .toList(),
                        //         ),
                        //     ],
                        //   );
                        // }),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTaskCheckTile(
    String jobId,
    Map<String, dynamic> task,
    BuildContext context,
  ) {
    final theme = ThemeConfig(context);
    final taskId = task['id']?.toString() ?? task['name']?.toString() ?? '';
    final title =
        task['name']?.toString() ??
        task['title']?.toString() ??
        'Untitled Task';
    final val = task['completed'];
    final isComp = task['isCompleted'];
    final done = task['done'];
    final completedAt = task['completedAt'];
    final status = (task['status'] ?? '').toString().toLowerCase();

    final bool isDone =
        val == true ||
        val == 1 ||
        val.toString().toLowerCase() == 'true' ||
        isComp == true ||
        done == true ||
        completedAt != null ||
        status == 'completed';

    final key = "$taskId-$jobId";
    final isUpdating = controller.updatingTasks.contains(key);

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: isDone
            ? Colors.green.withOpacity(0.06)
            : theme.MsecondaryBackground.withOpacity(0.3),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isDone ? Colors.green.withOpacity(0.3) : theme.MstrokeColor,
        ),
      ),
      child: Row(
        children: [
          isUpdating
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Checkbox(
                  value: isDone,
                  activeColor: Colors.green,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  onChanged: (checked) {
                    if (checked != null && taskId.isNotEmpty) {
                      controller.updateTaskStatus(jobId, taskId, checked);
                    }
                  },
                ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
              style:
                  outfitMedium(
                    fontSize: 13,
                    color: isDone ? theme.MdisabledText : theme.MprimaryText,
                  ).copyWith(
                    decoration: isDone ? TextDecoration.lineThrough : null,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
