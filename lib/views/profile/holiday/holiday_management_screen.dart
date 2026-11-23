import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/calendar/holiday_controller.dart';
import 'package:day_done/model/holiday_request_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class HolidayManagementScreen extends GetView<HolidayController> {
  const HolidayManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Scaffold(
      backgroundColor: theme.currentBgColor,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: theme.cardBg,
                        border: Border.all(color: theme.dividerColor),
                      ),
                      child: Icon(
                        Icons.arrow_back,
                        color: theme.titleColor,
                        size: 20,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Text(
                        'Holiday Management',
                        style: outfitMedium(
                          fontSize: 22,
                          color: theme.titleColor,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Column(
                  children: [
                    // Stats Cards
                    Obx(
                      () => Row(
                        children: [
                          Expanded(
                            child: _buildStatCard(
                              controller.pendingCount.toString(),
                              'Pending',
                              theme,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildStatCard(
                              controller.approvedCount.toString(),
                              'Approved',
                              theme,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildStatCard(
                              controller.rejectedCount.toString(),
                              'Rejected',
                              theme,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Filter Chips
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Obx(
                        () => Row(
                          children: [
                            _buildFilterChip(
                              'All',
                              controller.selectedFilter.value,
                              controller,
                              theme,
                            ),
                            const SizedBox(width: 8),
                            _buildFilterChip(
                              'Pending',
                              controller.selectedFilter.value,
                              controller,
                              theme,
                            ),
                            const SizedBox(width: 8),
                            _buildFilterChip(
                              'Approved',
                              controller.selectedFilter.value,
                              controller,
                              theme,
                            ),
                            const SizedBox(width: 8),
                            _buildFilterChip(
                              'Rejected',
                              controller.selectedFilter.value,
                              controller,
                              theme,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Request List
                    Obx(() {
                      if (controller.filteredHolidays.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 50.0),
                            child: Text(
                              'No requests found',
                              style: outfitRegular(
                                fontSize: 14,
                                color: theme.bodyColor,
                              ),
                            ),
                          ),
                        );
                      }
                      return ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: controller.filteredHolidays.length,
                        separatorBuilder: (context, index) =>
                            const SizedBox(height: 16),
                        itemBuilder: (context, index) {
                          final holiday = controller.filteredHolidays[index];
                          return _buildHolidayCard(
                            context,
                            holiday,
                            controller,
                            theme,
                          );
                        },
                      );
                    }),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String count, String label, ThemeConfig theme) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: black.withOpacity(theme.isDarkMode ? 0.2 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        children: [
          Text(count, style: outfitBold(fontSize: 20, color: theme.titleColor)),
          const SizedBox(height: 4),
          Text(
            label,
            style: outfitRegular(fontSize: 12, color: theme.bodyColor),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(
    String label,
    String selectedFilter,
    HolidayController controller,
    ThemeConfig theme,
  ) {
    bool isSelected = label.toLowerCase() == selectedFilter.toLowerCase();
    return GestureDetector(
      onTap: () => controller.setFilter(label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? theme.chipSelectedBg : theme.chipUnselectedBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? theme.chipSelectedBg : theme.dividerColor,
          ),
        ),
        child: Text(
          label,
          style: outfitMedium(
            fontSize: 14,
            color: isSelected
                ? theme.chipSelectedText
                : theme.chipUnselectedText,
          ),
        ),
      ),
    );
  }

  Widget _buildHolidayCard(
    BuildContext context,
    HolidayRequest holiday,
    HolidayController controller,
    ThemeConfig theme,
  ) {
    String formatDate(DateTime date) => DateFormat('dd/MM/yyyy').format(date);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: black.withOpacity(theme.isDarkMode ? 0.2 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      holiday.employeeName,
                      style: outfitBold(fontSize: 16, color: theme.titleColor),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      holiday.employeeEmail,
                      style: outfitRegular(
                        fontSize: 12,
                        color: theme.bodyColor,
                      ),
                    ),
                  ],
                ),
              ),
              _buildStatusBadge(holiday.status, theme),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildInfoColumn(
                  'Start Date',
                  formatDate(holiday.startDate),
                  theme,
                ),
              ),
              Expanded(
                child: _buildInfoColumn(
                  'End Date',
                  formatDate(holiday.endDate),
                  theme,
                ),
              ),
              Expanded(
                child: _buildInfoColumn(
                  'Duration',
                  '${holiday.duration} days',
                  theme,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: theme.cardBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.dividerColor),
            ),
            child: Row(
              children: [
                Text(
                  'Reason: ',
                  style: outfitRegular(fontSize: 12, color: theme.bodyColor),
                ),
                Text(
                  holiday.note,
                  style: outfitMedium(fontSize: 12, color: theme.titleColor),
                ),
              ],
            ),
          ),
          if (holiday.status.toLowerCase() == 'pending') ...[
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _showApproveBottomSheet(
                      context,
                      holiday.id,
                      controller,
                      theme,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.secondaryBg,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                        side: BorderSide(color: theme.dividerColor),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(
                      "Approve",
                      style: outfitMedium(
                        fontSize: 16,
                        color: theme.successText,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => _showRejectBottomSheet(
                      context,
                      holiday.id,
                      controller,
                      theme,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.secondaryBg,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                        side: BorderSide(color: theme.dividerColor),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: Text(
                      "Reject",
                      style: outfitMedium(fontSize: 16, color: theme.errorText),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status, ThemeConfig theme) {
    Color bg;
    Color text;
    switch (status.toLowerCase()) {
      case 'approved':
        bg = theme.successBg;
        text = theme.successText;
        break;
      case 'rejected':
        bg = theme.errorBg;
        text = theme.errorText;
        break;
      default:
        bg = theme.warningBg;
        text = theme.warningText;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.capitalizeFirst!,
        style: outfitMedium(fontSize: 12, color: text),
      ),
    );
  }

  Widget _buildInfoColumn(String label, String value, ThemeConfig theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: outfitRegular(fontSize: 12, color: theme.bodyColor)),
        const SizedBox(height: 4),
        Text(value, style: outfitMedium(fontSize: 14, color: theme.titleColor)),
      ],
    );
  }

  void _showApproveBottomSheet(
    BuildContext context,
    String holidayId,
    HolidayController controller,
    ThemeConfig theme,
  ) {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: theme.cardBg,
          border: Border.all(color: theme.dividerColor),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.topRight,
              child: GestureDetector(
                onTap: () => Get.back(),
                child: Container(
                  height: 20,
                  width: 20,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: theme.titleColor,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Icon(Icons.close, color: theme.cardBg, size: 12),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              "Approve Leave Request?",
              style: outfitBold(fontSize: 20, color: theme.titleColor),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              "You are about to approve this leave request.",
              style: outfitRegular(fontSize: 14, color: theme.bodyColor),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Text(
              "The selected dates will be marked as approved and the employee's leave balance will be updated accordingly.",
              style: outfitRegular(fontSize: 14, color: theme.bodyColor),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Text(
              "This action cannot be undone.",
              style: outfitRegular(fontSize: 14, color: theme.bodyColor),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  controller.approveHoliday(holidayId);
                  Get.back(); // Close bottom sheet
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.successText,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: Text(
                  "Approve Leave",
                  style: outfitBold(fontSize: 16, color: white),
                ),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Get.back(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.secondaryBg,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(30),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: Text(
                  "Cancel",
                  style: outfitBold(fontSize: 16, color: theme.activeColor),
                ),
              ),
            ),
            const SizedBox(height: 60),
          ],
        ),
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }
}

void _showRejectBottomSheet(
  BuildContext context,
  String holidayId,
  HolidayController controller,
  ThemeConfig theme,
) {
  Get.bottomSheet(
    Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.cardBg,
        border: Border.all(color: theme.dividerColor),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Align(
            alignment: Alignment.topRight,
            child: GestureDetector(
              onTap: () => Get.back(),
              child: Container(
                height: 20,
                width: 20,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(5),
                  color: theme.titleColor,
                ),
                child: Icon(Icons.close, color: theme.cardBg, size: 16),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(
            child: Text(
              "Reject Leave Request?",
              style: outfitBold(fontSize: 18, color: theme.titleColor),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 8),
          Center(
            child: Text(
              "Please provide a reason for rejecting this request.\nThe employee will be notified immediately.",
              style: outfitRegular(fontSize: 12, color: theme.bodyColor),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            "Reason for Rejection *",
            style: outfitMedium(fontSize: 14, color: theme.titleColor),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller.reasonController,
            maxLines: 3,
            style: outfitRegular(fontSize: 14, color: theme.titleColor),
            decoration: InputDecoration(
              hintText:
                  "Example: Project deadline conflict,\ninsufficient coverage, etc.",
              hintStyle: outfitRegular(fontSize: 14, color: theme.hintColor),
              fillColor: theme.inputBgColor,
              filled: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: Border.all(color: theme.inputBorderColor).bottom,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: theme.inputBorderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: theme.activeColor),
              ),
              contentPadding: const EdgeInsets.all(16),
            ),
          ),
          const SizedBox(height: 30),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                controller.rejectHoliday(
                  holidayId,
                  controller.reasonController.text,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.errorText,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(
                "Reject Request",
                style: outfitBold(fontSize: 16, color: white),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () => Get.back(),
              style: ElevatedButton.styleFrom(
                backgroundColor: theme.secondaryBg,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text(
                "Cancel",
                style: outfitBold(fontSize: 16, color: theme.activeColor),
              ),
            ),
          ),
          // Add padding for keyboard to prevent overlap
          SizedBox(height: 50),
        ],
      ),
    ),
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
  );
}
