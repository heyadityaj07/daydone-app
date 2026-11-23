import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/settings/DebtController.dart';
import 'package:day_done/views/profile/debt/bottemsheets/ExportBottomSheet.dart';
import 'package:day_done/views/profile/debt/widgets/CustomerCard.dart'
    show CustomerCard;
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'widgets/summary_card.dart';

class DebtListScreen extends GetView<DebtController> {
  DebtListScreen({super.key});

  // ✅ bind controller here
  @override
  final DebtController controller = Get.put(DebtController());
  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      appBar: AppBar(
        backgroundColor: theme.MprimaryBackground,
        elevation: 0,
        leading: IconButton(
          onPressed: () => Get.back(),
          icon: Icon(Icons.arrow_back, color: theme.MprimaryText),
        ),
        centerTitle: true,
        title: Text(
          "Debt List",
          style: TextStyle(
            color: theme.MprimaryText,
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.open_in_new, color: theme.MprimaryText, size: 22),
            onPressed: () {
              Get.bottomSheet(
                const ExportBottomSheet(),
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(
            child: CircularProgressIndicator(color: Color(0xFF2E6FE4)),
          );
        }

        return RefreshIndicator(
          onRefresh: () async => controller.onInit(),
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            children: [
              Row(
                children: [
                  Obx(() {
                    final date = controller.selectedDateFilter.value;
                    final display = date != null
                        ? "${date.day}/${date.month}/${date.year}"
                        : "Filter by day";
                    return InkWell(
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: date ?? DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime(2100),
                          builder: (context, child) {
                            return Theme(
                              data: Theme.of(context).copyWith(
                                colorScheme: ColorScheme.light(
                                  primary: const Color(0xFF2E6FE4),
                                  onPrimary: Colors.white,
                                  onSurface: theme.MprimaryText,
                                ),
                              ),
                              child: child!,
                            );
                          },
                        );
                        if (picked != null) {
                          controller.setDateFilter(picked);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: theme.MstrokeColor),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_today,
                              size: 16,
                              color: theme.MsecondaryText,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              display,
                              style: TextStyle(
                                fontSize: 13,
                                color: date != null
                                    ? theme.MprimaryText
                                    : theme.MsecondaryText,
                              ),
                            ),
                            if (date != null) ...[
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => controller.setDateFilter(null),
                                child: Icon(
                                  Icons.close,
                                  size: 16,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                            ] else ...[
                              const SizedBox(width: 8),
                              Icon(
                                Icons.keyboard_arrow_down,
                                size: 16,
                                color: theme.MsecondaryText,
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
              const SizedBox(height: 16),
              const SummaryCard(),
              // const FilterChips(),
              const SizedBox(height: 20),
              if (controller.allDebts.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 100),
                    child: Column(
                      children: [
                        Icon(
                          Icons.check_circle_outline,
                          size: 64,
                          color: theme.MstrokeColor,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "No Outstanding Payments",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Obx(() {
                  final list = controller.filteredDebts;
                  return Column(
                    children: list
                        .asMap()
                        .entries
                        .map(
                          (entry) =>
                              CustomerCard(debt: entry.value, index: entry.key),
                        )
                        .toList(),
                  );
                }),
              const SizedBox(height: 40),
            ],
          ),
        );
      }),
    );
  }
}
