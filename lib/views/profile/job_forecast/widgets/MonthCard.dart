import 'package:day_done/model/MonthForecastModel.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:day_done/controller/owner/job/job_forecast_controller.dart';
import 'job_tile.dart';
class MonthCard extends StatelessWidget {
  final MonthForecastModel month;

  const MonthCard({super.key, required this.month});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final bool hasRevenue = month.revenue > 0;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 24),
          padding: const EdgeInsets.only(
            top: 20,
            bottom: 16,
          ), // Fixed: Removed horizontal padding from container
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: month.isCurrent
                  ? primary
                  : theme.MstrokeColor.withOpacity(0.5),
              width: month.isCurrent ? 2.0 : 1.2,
            ),
          ),
          child: Obx(() {
            final controller = Get.find<JobForecastController>();
            final isExpanded = controller.expandedMonths.contains(month.month);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header section with horizontal padding
                GestureDetector(
                  onTap: () => controller.toggleMonthExpansion(month.month),
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Text(
                              month.month,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: theme.MprimaryText,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(
                              isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                              color: theme.MsecondaryText,
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              "Revenue",
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                                color: theme.MsecondaryText,
                              ),
                            ),
                            Text(
                              "£${month.revenue.toStringAsFixed(2)}",
                              style: TextStyle(
                                color: hasRevenue
                                    ? successColor
                                    : theme.MdisabledText,
                                fontWeight: FontWeight.w800,
                                fontSize: 18,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Jobs count section with horizontal padding
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Jobs",
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.MsecondaryText,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        "${month.jobs.length}",
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ],
                  ),
                ),

                if (isExpanded) ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Divider(
                      color: theme.MstrokeColor.withOpacity(0.5),
                      thickness: 1,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Filters Area
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Filters",
                              style: TextStyle(
                                color: theme.MprimaryText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (controller.selectedDayFilter.value != null || controller.selectedPaymentMethods.isNotEmpty)
                              GestureDetector(
                                onTap: controller.clearFilters,
                                child: Text(
                                  "Clear",
                                  style: TextStyle(
                                    color: primary,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),

                        // Date Filter
                        GestureDetector(
                          onTap: () async {
                            final int monthIndex = controller.monthNames.indexOf(month.month) + 1;
                            final DateTime initialDate = DateTime(controller.selectedYear.value, monthIndex, 1);
                            
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: controller.selectedDayFilter.value ?? initialDate,
                              firstDate: DateTime(controller.selectedYear.value, monthIndex, 1),
                              lastDate: DateTime(controller.selectedYear.value, monthIndex + 1, 0),
                            );
                            if (picked != null) {
                              controller.selectedDayFilter.value = picked;
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              border: Border.all(color: theme.MstrokeColor),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.calendar_today, size: 14, color: theme.MsecondaryText),
                                const SizedBox(width: 8),
                                Text(
                                  controller.selectedDayFilter.value != null
                                      ? "${controller.selectedDayFilter.value!.day}/${controller.selectedDayFilter.value!.month}/${controller.selectedDayFilter.value!.year}"
                                      : "Select Date",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: controller.selectedDayFilter.value != null
                                        ? theme.MprimaryText
                                        : theme.MsecondaryText,
                                  ),
                                ),
                                if (controller.selectedDayFilter.value != null) ...[
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () => controller.selectedDayFilter.value = null,
                                    child: Icon(Icons.close, size: 14, color: theme.MsecondaryText),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        
                        // Payment Methods
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: controller.availablePaymentMethods.map((method) {
                            final isSelected = controller.selectedPaymentMethods.contains(method);
                            return GestureDetector(
                              onTap: () => controller.togglePaymentMethod(method),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: isSelected ? primary : theme.MsecondaryBackground,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: isSelected ? primary : theme.MstrokeColor,
                                  ),
                                ),
                                child: Text(
                                  method,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: isSelected ? Colors.white : theme.MsecondaryText,
                                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                if (month.jobs.isNotEmpty) ...[
                  if (!isExpanded) ...[
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Divider(
                        color: theme.MstrokeColor.withOpacity(0.5),
                        thickness: 1,
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 130, // Keep height consistent
                      child: Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ListView.builder(
                          scrollDirection: Axis.horizontal,
                          itemCount: month.jobs.length,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                          ),
                          physics: const BouncingScrollPhysics(),
                          itemBuilder: (_, i) => Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: JobTile(width: 180, job: month.jobs[i]),
                          ),
                        ),
                      ),
                    ),
                  ] else ...[
                    // Vertical List when expanded
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: month.jobs.map((job) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: JobTile(width: double.infinity, job: job),
                          );
                        }).toList(),
                      ),
                    ),
                  ]
                ] else ...[
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Divider(
                      color: theme.MstrokeColor.withOpacity(0.5),
                      thickness: 1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      "No jobs scheduled",
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.MdisabledText,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ),
                ],
              ],
            );
          }),
        ),

        if (month.isCurrent)
          Positioned(
            top: -10,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: primary,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  "Current",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
