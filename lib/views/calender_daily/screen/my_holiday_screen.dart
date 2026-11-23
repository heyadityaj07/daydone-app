import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/views/calender_daily/bottomsheet/delete_holiday.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../configure/color.dart';
import '../../../configure/frontfamily.dart';
import '../../../controller/owner/settings/my_holidays_controller.dart';
import '../../../model/holiday_request_model.dart';
import '../bottomsheet/add_holiday.dart';
import '../bottomsheet/edit_calender.dart';

class MyHolidaysScreen extends StatelessWidget {
  MyHolidaysScreen({super.key});

  final MyHolidaysController controller = Get.put(MyHolidaysController());

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _circleButton(
                    context: context,
                    icon: Icons.arrow_back,
                    onTap: () => Get.back(),
                  ),
                  Text(
                    'My Holidays',
                    style: outfitMedium(
                      fontSize: 18,
                      color: theme.MprimaryText,
                    ),
                  ),
                  _circleButton(
                    context: context,
                    icon: Icons.add,
                    onTap: () {
                      Get.bottomSheet(
                        const AddHolidayScreen(),
                        isScrollControlled: true,
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Stats Row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Obx(
                          () => _statCard(
                            count: controller.allowance.value.toString(),
                            label: 'Allowance',
                            isSelected: true,
                            context: context,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Obx(
                          () => _statCard(
                            count: controller.usedHolidays.toString(),
                            label: 'Used',
                            isSelected: false,
                            context: context,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Obx(
                          () => _statCard(
                            count: controller.pendingHolidays.toString(),
                            label: 'Pending',
                            isSelected: false,
                            context: context,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Obx(
                          () => _statCard(
                            count: controller.remainingHolidays.toString(),
                            label: 'Remaining',
                            isSelected: false,
                            showDottedBorder: true,
                            context: context,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Holidays List
            Expanded(
              child: Obx(
                () => controller.holidayRequests.isEmpty
                    ? Center(
                        child: Text(
                          "No holiday requests found",
                          style: outfitRegular(
                            color: theme.MsecondaryText,
                            fontSize: 22,
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: controller.holidayRequests.length,
                        itemBuilder: (context, index) {
                          final holiday = controller.holidayRequests[index];
                          return _holidayCard(holiday, context);
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circleButton({
    required BuildContext context,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final theme = ThemeConfig(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: theme.MstrokeColor),
          color: theme.MprimaryBackground,
        ),
        child: Icon(icon, size: 20, color: theme.MprimaryText),
      ),
    );
  }

  Widget _statCard({
    required String count,
    required String label,
    bool isSelected = false,
    bool showDottedBorder = false,
    required BuildContext context,
  }) {
    final theme = ThemeConfig(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: theme.isDarkMode
              ? [const Color(0xFF162A4D), const Color(0xFF0A111F)]
              : [const Color(0xFFECF6FF), Colors.white],
          stops: const [0.1, 1.0],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: (isSelected || showDottedBorder)
            ? []
            : [
                BoxShadow(
                  color: black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            count,
            style: outfitMedium(fontSize: 20, color: theme.MprimaryText),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: outfitRegular(fontSize: 10, color: theme.MsecondaryText),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _holidayCard(HolidayRequest holiday, BuildContext context) {
    final theme = ThemeConfig(context);
    final String startDateStr = DateFormat(
      'dd/MM/yyyy',
    ).format(holiday.startDate);
    final String endDateStr = DateFormat('dd/MM/yyyy').format(holiday.endDate);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
        boxShadow: [
          BoxShadow(
            color: theme.MstrokeColor.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Row 1: Status and Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _statusBadge(holiday.status),
              Text(
                DateFormat('MMM dd, yyyy').format(holiday.requestedAt),
                style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Row 2: Dates and Duration
          Row(
            children: [
              _labeledValue('Start Date', startDateStr, context),
              const SizedBox(width: 24),
              _labeledValue('End Date', endDateStr, context),
              const SizedBox(width: 24),
              _labeledValue('Duration', "${holiday.duration} Days", context),
            ],
          ),
          const SizedBox(height: 16),
          // Row 3: Note
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Note',
                style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
              ),
              const SizedBox(height: 4),
              Text(
                holiday.note,
                style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Row 4: Actions
          Row(
            children: [
              if (holiday.status == 'pending') ...[
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Get.bottomSheet(
                        EditHolidayScreen(holiday: holiday),
                        isScrollControlled: true,
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: theme.isDarkMode
                            ? darkSecondaryBackground
                            : accent4,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: Text(
                          'Edit',
                          style: outfitMedium(
                            fontSize: 14,
                            color: primaryTheme,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
              ],
              GestureDetector(
                onTap: () {
                  Get.bottomSheet(
                    DeleteHoliday(
                      onConfirm: () => controller.deleteHoliday(holiday.id),
                    ),
                    isScrollControlled: true,
                  );
                },
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.isDarkMode ? darkSecondaryBackground : accent4,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.delete_outline, color: errorRed, size: 20),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusBadge(String status) {
    Color bgColor;
    Color textColor;
    String label = status.capitalizeFirst ?? status;

    switch (status.toLowerCase()) {
      case 'approved':
        bgColor = const Color(0xFFE8F5E9);
        textColor = const Color(0xFF2E7D32);
        break;
      case 'rejected':
        bgColor = const Color(0xFFFFEBEE);
        textColor = const Color(0xFFC62828);
        break;
      default:
        bgColor = const Color(0xFFFFF3E0);
        textColor = const Color(0xFFEF6C00);
        label = "Pending";
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(label, style: outfitMedium(fontSize: 12, color: textColor)),
    );
  }

  Widget _labeledValue(String label, String value, BuildContext context) {
    final theme = ThemeConfig(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
        ),
      ],
    );
  }
}
