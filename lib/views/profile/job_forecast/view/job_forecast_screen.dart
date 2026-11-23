import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/job_forecast_controller.dart';
import 'package:day_done/views/profile/job_forecast/widgets/ForecastSummary.dart';
import 'package:day_done/views/profile/job_forecast/widgets/MonthCard.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../widgets/forecast_filter_chips.dart';

class JobForecastScreen extends GetView<JobForecastController> {
  const JobForecastScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      appBar: AppBar(
        title: Text(
          "Job Revenue",
          style: TextStyle(
            color: theme.MprimaryText,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: GestureDetector(
            onTap: () => Get.back(),
            child: Container(
              padding: const EdgeInsets.only(left: 6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: theme.MstrokeColor, width: 1),
              ),
              child: Icon(
                Icons.arrow_back_ios,
                color: theme.MprimaryText,
                size: 14,
              ),
            ),
          ),
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              const SizedBox(height: 10),

              // Year Selector
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: controller.previousYear,
                    color: theme.MsecondaryText,
                    iconSize: 20,
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: theme.McardBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.MstrokeColor, width: 1.2),
                    ),
                    child: Text(
                      "${controller.selectedYear.value}",
                      style: TextStyle(
                        fontSize: 14,
                        color: theme.MsecondaryText,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: controller.nextYear,
                    color: theme.MsecondaryText,
                    iconSize: 20,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),

              const SizedBox(height: 16),
              const ForecastFilterChips(),
              const SizedBox(height: 16),

              const ForecastSummary(),
              const SizedBox(height: 16),

              // Filter info banner
              _buildFilterBanner(context),

              const SizedBox(height: 10),

              controller.yearJobCount == 0
                  ? _buildEmptyState(context)
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 20),
                      itemCount: controller.filteredMonths.length,
                      itemBuilder: (_, i) =>
                          MonthCard(month: controller.filteredMonths[i]),
                    ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildFilterBanner(BuildContext context) {
    final theme = ThemeConfig(context);
    return Obx(() {
      final filter = controller.viewFilter.value;
      if (filter == JobViewFilter.all) return const SizedBox.shrink();

      String title = "";
      String desc = "";
      Color bgColor = Colors.blue.withOpacity(0.1);
      Color textColor = Colors.blue;

      switch (filter) {
        case JobViewFilter.scheduled:
          title = "Showing Scheduled Jobs Only";
          desc = "Jobs with status: Scheduled and In Progress";
          bgColor = Colors.blue.withOpacity(0.1);
          textColor = Colors.blue.shade700;
          break;
        case JobViewFilter.completed:
          title = "Showing Completed Jobs Only";
          desc = "Jobs with status: Completed";
          bgColor = Colors.green.withOpacity(0.1);
          textColor = Colors.green.shade700;
          break;
        case JobViewFilter.waiting:
          title = "Showing Pending Quotes Only";
          desc = "Jobs with status: Waiting and Cancelled";
          bgColor = Colors.purple.withOpacity(0.1);
          textColor = Colors.purple.shade700;
          break;
        default:
          break;
      }

      return Container(
        padding: const EdgeInsets.all(12),
        margin: const EdgeInsets.only(bottom: 16),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: textColor.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.info_outline, color: textColor, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      color: textColor,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                  Text(
                    desc,
                    style: TextStyle(
                      color: textColor.withOpacity(0.8),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildEmptyState(BuildContext context) {
    final theme = ThemeConfig(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.calendar_today_outlined,
            size: 64,
            color: theme.MdisabledText,
          ),
          const SizedBox(height: 16),
          Text(
            "No jobs for ${controller.selectedYear.value}",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: theme.MprimaryText,
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Text(
              "Jobs scheduled for this year will appear here with revenue forecasts.",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: theme.MsecondaryText),
            ),
          ),
        ],
      ),
    );
  }
}
