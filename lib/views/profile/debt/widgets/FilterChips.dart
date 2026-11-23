import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/settings/DebtController.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class FilterChips extends GetView<DebtController> {
  const FilterChips({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final filters = ["All", "Overdue", "Due Soon", "Paid"];

    return Obx(
      () => Row(
        mainAxisAlignment: MainAxisAlignment.start,
        spacing: 12,
        children: filters.map((f) {
          final selected = controller.selectedFilter.value == f;
          return GestureDetector(
            onTap: () => controller.changeFilter(f),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: selected ? primary : theme.McardBackground,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected ? primary : theme.MsecondaryText,
                ),
              ),
              child: Text(
                f,
                style: TextStyle(
                  color: selected ? inverseText : theme.MsecondaryText,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
