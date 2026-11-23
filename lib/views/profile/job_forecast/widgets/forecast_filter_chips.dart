import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/job_forecast_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ForecastFilterChips extends GetView<JobForecastController> {
  const ForecastFilterChips({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    final filters = [
      {'label': 'All', 'value': JobViewFilter.all},
      {'label': 'Scheduled', 'value': JobViewFilter.scheduled},
      {'label': 'Completed', 'value': JobViewFilter.completed},
      {'label': 'Waiting', 'value': JobViewFilter.waiting},
    ];

    return Obx(
      () => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: filters.map((f) {
            final filterValue = f['value'] as JobViewFilter;
            final selected = controller.viewFilter.value == filterValue;

            return GestureDetector(
              onTap: () => controller.changeFilter(filterValue),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.only(right: 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: selected ? primary : theme.McardBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: selected ? primary : theme.MstrokeColor,
                    width: 1.2,
                  ),
                ),
                child: Text(
                  f['label'] as String,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? inverseText : theme.MsecondaryText,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
