import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/job_forecast_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class ForecastSummary extends GetView<JobForecastController> {
  const ForecastSummary({super.key});

  String _formatCurrency(double value) {
    return NumberFormat.currency(symbol: '£', decimalDigits: 2).format(value);
  }

  Widget _card(String title, String value, BuildContext context) {
    final theme = ThemeConfig(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: theme.MstrokeColor.withOpacity(0.5),
            width: 1.2,
          ),
        ),
        child: Column(
          children: [
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: theme.MsecondaryText,
              ),
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: theme.MprimaryText,
                  letterSpacing: -0.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final String revenueTitle =
          controller.viewFilter.value == JobViewFilter.all
          ? "Total Forecast"
          : controller.viewFilter.value == JobViewFilter.scheduled
          ? "Scheduled Rev"
          : controller.viewFilter.value == JobViewFilter.completed
          ? "Completed Rev"
          : "Potential Rev";

      return Row(
        children: [
          _card(
            revenueTitle,
            _formatCurrency(controller.yearTotalRevenue),
            context,
          ),
          const SizedBox(width: 8),
          _card("Total Jobs", controller.yearJobCount.toString(), context),
          const SizedBox(width: 8),
          _card(
            "Avg Value",
            _formatCurrency(controller.averageJobValue),
            context,
          ),
        ],
      );
    });
  }
}
