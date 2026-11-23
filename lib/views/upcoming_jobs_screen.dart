import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/HomeController.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/routes/routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class UpcomingJobsScreen extends GetView<HomeController> {
  const UpcomingJobsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Scaffold(
      backgroundColor: theme.isDarkMode ? Colors.black : Colors.white,
      appBar: AppBar(
        backgroundColor: theme.isDarkMode ? Colors.black : Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: theme.MprimaryText,
            size: 20,
          ),
          onPressed: () => Get.back(),
        ),
        title: Text(
          "Upcoming Jobs",
          style: TextStyle(
            color: theme.MprimaryText,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: false,
        actions: [
          Obx(
            () => Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: primary.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    "${controller.allUpcomingJobs.length} Jobs",
                    style: const TextStyle(
                      color: primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        if (controller.allUpcomingJobs.isEmpty) {
          return _buildEmptyState(theme);
        }

        // Group jobs by date
        final grouped = _groupJobsByDate(controller.allUpcomingJobs);

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          itemCount: grouped.keys.length,
          itemBuilder: (context, index) {
            final dateKey = grouped.keys.elementAt(index);
            final jobs = grouped[dateKey]!;
            return _buildDateGroup(dateKey, jobs, theme, context);
          },
        );
      }),
    );
  }

  Map<String, List<HomeJobModel>> _groupJobsByDate(List<HomeJobModel> jobs) {
    final Map<String, List<HomeJobModel>> grouped = {};
    for (final job in jobs) {
      final key = _dateGroupKey(job.scheduledAt);
      grouped.putIfAbsent(key, () => []).add(job);
    }
    return grouped;
  }

  String _dateGroupKey(DateTime? date) {
    if (date == null) return "No Date";
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final jobDay = DateTime(date.year, date.month, date.day);

    if (jobDay == today) return "Today";
    if (jobDay == tomorrow) return "Tomorrow";

    const months = [
      '',
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return "${date.day} ${months[date.month]} ${date.year}";
  }

  Widget _buildDateGroup(
    String dateLabel,
    List<HomeJobModel> jobs,
    ThemeConfig theme,
    BuildContext context,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10, top: 6),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 16,
                decoration: BoxDecoration(
                  color: primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                dateLabel,
                style: TextStyle(
                  color: theme.MsecondaryText,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
        ),
        ...jobs.map((job) => _buildJobCard(job, theme, context)),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildJobCard(
    HomeJobModel job,
    ThemeConfig theme,
    BuildContext context,
  ) {
    final status = job.status;
    Color statusColor;
    IconData statusIcon;

    switch (status.toLowerCase()) {
      case 'in progress':
        statusColor = warningColor;
        statusIcon = Icons.timelapse_rounded;
        break;
      case 'completed':
        statusColor = successColor;
        statusIcon = Icons.check_circle_outline_rounded;
        break;
      case 'cancelled':
        statusColor = errorColor;
        statusIcon = Icons.cancel_outlined;
        break;
      default:
        statusColor = primary;
        statusIcon = Icons.radio_button_unchecked_rounded;
    }

    String timeStr = "No time";
    if (job.scheduledAt != null) {
      if (job.scheduledAt!.hour != 0 || job.scheduledAt!.minute != 0) {
        timeStr =
            "${job.scheduledAt!.hour.toString().padLeft(2, '0')}:${job.scheduledAt!.minute.toString().padLeft(2, '0')}";
      }
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          splashColor: primary.withOpacity(0.06),
          onTap: () {
            // navigate to job details
            Get.toNamed(Routes.jobDetails, arguments: job.id);
          },
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Time column
                Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 6,
                        horizontal: 8,
                      ),
                      decoration: BoxDecoration(
                        color: primary.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        timeStr,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 12),

                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        job.title,
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: theme.MprimaryText,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            Icons.person_outline_rounded,
                            size: 13,
                            color: theme.MsecondaryText,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              job.customerName,
                              style: TextStyle(
                                color: theme.MsecondaryText,
                                fontSize: 12,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      if (job.customerAddress.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(
                              Icons.location_on_outlined,
                              size: 13,
                              color: theme.MsecondaryText,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                job.customerAddress,
                                style: TextStyle(
                                  color: theme.MsecondaryText,
                                  fontSize: 12,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (job.calculateQuoteTotal() > 0) ...[
                        const SizedBox(height: 4),
                        Text(
                          "£${job.calculateQuoteTotal().toStringAsFixed(2)}",
                          style: const TextStyle(
                            color: primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),

                // Status badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 12, color: statusColor),
                      const SizedBox(width: 4),
                      Text(
                        status.capitalizeFirst ?? status,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(ThemeConfig theme) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: primary.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.event_available_rounded,
              size: 52,
              color: primary,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            "No Upcoming Jobs",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: theme.MprimaryText,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "All jobs scheduled for today\nor later will appear here.",
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.MsecondaryText, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
