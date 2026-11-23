// lib/views/profile/widget/site_visit_calendar_widget.dart

import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/settings/site_visit_calendar_controller.dart';
import 'package:day_done/routes/routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class SiteVisitCalendarWidget extends StatelessWidget {
  final SiteVisitCalendarController controller = Get.put(
    SiteVisitCalendarController(),
  );
  SiteVisitCalendarWidget({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Padding(
      padding: const EdgeInsets.all(15.0),
      child: Container(
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.MstrokeColor),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.calendar_month, color: primary),
                            const SizedBox(width: 8),
                            Text(
                              'Site Visit Calendar',
                              style: outfitBold(
                                fontSize: 16,
                                color: theme.MprimaryText,
                              ),
                            ),
                          ],
                        ),
                        Obx(
                          () => Switch(
                            value: controller.isFeatureEnabled.value,
                            onChanged: (val) => controller.toggleFeature(),
                            activeThumbColor: primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildReminderHeader(context, theme),
                  ],
                ),
              ),
              Obx(() {
                if (!controller.isFeatureEnabled.value) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 40,
                      horizontal: 16,
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.info_outline,
                          size: 48,
                          color: textGray,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Site Visits Disabled',
                          style: outfitBold(
                            fontSize: 18,
                            color: theme.MprimaryText,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Enable site visits to allow customers to book appointments directly from your enquiry form.',
                          textAlign: TextAlign.center,
                          style: outfitRegular(
                            fontSize: 14,
                            color: theme.MsecondaryText,
                          ),
                        ),
                      ],
                    ),
                  );
                }
                if (controller.isLoading.value) {
                  return const Padding(
                    padding: EdgeInsets.all(40.0),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                return Column(
                  children: [
                    _buildWeekNavigator(context),
                    const SizedBox(height: 8),
                    _buildCalendarGrid(context),
                  ],
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWeekNavigator(BuildContext context) {
    final theme = ThemeConfig(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          IconButton(
            icon: Icon(Icons.chevron_left, color: theme.MprimaryText),
            onPressed: () => controller.navigateWeek(-1),
          ),
          Obx(() {
            final start = controller.currentWeekStart.value;
            final end = start.add(const Duration(days: 6));
            return Text(
              '${DateFormat('MMM d').format(start)} - ${DateFormat('MMM d').format(end)}, ${start.year}',
              style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
            );
          }),
          IconButton(
            icon: Icon(Icons.chevron_right, color: theme.MprimaryText),
            onPressed: () => controller.navigateWeek(1),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarGrid(BuildContext context) {
    final theme = ThemeConfig(context);
    final timeSlots = <String>[];
    for (int h = 0; h < 24; h++) {
      for (int m = 0; m < 60; m += 15) {
        timeSlots.add(
          '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}',
        );
      }
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final double minWidth = 800.0;
        final double containerWidth = constraints.maxWidth > minWidth
            ? constraints.maxWidth
            : minWidth;
        final double timeColWidth = 100.0;
        final double dayColWidth = (containerWidth - timeColWidth) / 7;

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: containerWidth,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: timeColWidth,
                  child: Column(
                    children: [
                      Container(
                        height: 50,
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(color: theme.MstrokeColor),
                            right: BorderSide(color: theme.MstrokeColor),
                          ),
                        ),
                      ),
                      ...timeSlots.map(
                        (time) => Container(
                          height: 48,
                          padding: const EdgeInsets.only(right: 12),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(color: theme.MstrokeColor),
                              right: BorderSide(color: theme.MstrokeColor),
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                time,
                                style: outfitBold(
                                  fontSize: 10,
                                  color: theme.MprimaryText,
                                ),
                              ),
                              Text(
                                'to ${DateFormat('HH:mm').format(DateFormat('HH:mm').parse(time).add(const Duration(minutes: 15)))}',
                                style: outfitMedium(
                                  fontSize: 10,
                                  color: theme.MsecondaryText.withOpacity(0.5),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                ...List.generate(7, (dayIndex) {
                  return SizedBox(
                    width: dayColWidth,
                    child: Obx(() {
                      final dayDate = controller.currentWeekStart.value.add(
                        Duration(days: dayIndex),
                      );
                      final isToday =
                          DateFormat('yyyy-MM-dd').format(dayDate) ==
                          DateFormat('yyyy-MM-dd').format(DateTime.now());
                      return Column(
                        children: [
                          Container(
                            height: 50,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isToday
                                  ? primary.withOpacity(0.1)
                                  : Colors.transparent,
                              border: Border(
                                bottom: BorderSide(color: theme.MstrokeColor),
                                right: BorderSide(color: theme.MstrokeColor),
                              ),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  DateFormat(
                                    'EEE',
                                  ).format(dayDate).toUpperCase(),
                                  style: outfitMedium(
                                    fontSize: 12,
                                    color: isToday
                                        ? primary
                                        : theme.MsecondaryText,
                                  ),
                                ),
                                Text(
                                  dayDate.day.toString(),
                                  style: outfitBold(
                                    fontSize: 14,
                                    color: isToday
                                        ? primary
                                        : theme.MprimaryText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          ...timeSlots.map((timeStr) {
                            final parts = timeStr.split(':');
                            final slotStart = DateTime(
                              dayDate.year,
                              dayDate.month,
                              dayDate.day,
                              int.parse(parts[0]),
                              int.parse(parts[1]),
                            );
                            final existingSlot = controller.siteVisitSlots
                                .where(
                                  (s) =>
                                      s.startTime.isAtSameMomentAs(slotStart),
                                )
                                .firstOrNull;
                            final conflictingJob = controller.jobs.where((j) {
                              final jobT = j['scheduledAt'] as DateTime?;
                              if (jobT == null) return false;
                              return jobT.isAtSameMomentAs(slotStart) ||
                                  (jobT.isAfter(slotStart) &&
                                      jobT.isBefore(
                                        slotStart.add(
                                          const Duration(minutes: 15),
                                        ),
                                      ));
                            }).firstOrNull;

                            final isWorkingHour = controller.isTimeWithinWorkingHours(slotStart);

                            // Status-based colors
                            Color? cellBgColor;
                            Color indicatorColor = Colors.purple;

                            if (!isWorkingHour) {
                              cellBgColor = theme.isDarkMode
                                  ? Colors.white.withOpacity(0.04)
                                  : Colors.grey.shade200.withOpacity(0.8);
                            }

                            if (existingSlot != null) {
                              if (existingSlot.isAvailable) {
                                cellBgColor = Colors.purple.withOpacity(0.08);
                                indicatorColor = Colors.purple;
                              } else {
                                cellBgColor = Colors.green.withOpacity(0.08);
                                indicatorColor = Colors.green;
                              }
                            }

                            if (conflictingJob != null) {
                              cellBgColor = Colors.red.withOpacity(0.04);
                            }
                            
                            final isPast = slotStart.isBefore(DateTime.now());

                            return GestureDetector(
                              onTap: () {
                                if (existingSlot == null && isPast) {
                                  AppSnackbar().show(
                                    title: 'Past Time',
                                    message: 'You cannot create a site visit in the past.',
                                    position: SnackPosition.BOTTOM,
                                    type: SnackType.error,
                                  );
                                  return;
                                }

                                if (existingSlot == null && !isWorkingHour) {
                                  final dayNames = [
                                    'Monday',
                                    'Tuesday',
                                    'Wednesday',
                                    'Thursday',
                                    'Friday',
                                    'Saturday',
                                    'Sunday'
                                  ];
                                  final dayName = dayNames[slotStart.weekday - 1];
                                  AppSnackbar().show(
                                    title: 'Outside Working Hours',
                                    message: 'Cannot add a site visit slot outside working hours for $dayName.',
                                    position: SnackPosition.BOTTOM,
                                    type: SnackType.error,
                                  );
                                  return;
                                }
                                _handleSlotTap(
                                  context,
                                  slotStart,
                                  existingSlot,
                                  conflictingJob,
                                  theme,
                                );
                              },
                              child: Container(
                                height: 48,
                                decoration: BoxDecoration(
                                  color: cellBgColor,
                                  border: Border(
                                    bottom: BorderSide(
                                      color: theme.MstrokeColor.withOpacity(
                                        0.5,
                                      ),
                                    ),
                                    right: BorderSide(
                                      color: theme.MstrokeColor.withOpacity(
                                        0.5,
                                      ),
                                    ),
                                  ),
                                ),
                                child: Stack(
                                  children: [
                                    if (existingSlot != null)
                                      Container(
                                        margin: const EdgeInsets.all(3),
                                        decoration: BoxDecoration(
                                          color: indicatorColor,
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: indicatorColor.withOpacity(
                                                0.2,
                                              ),
                                              blurRadius: 4,
                                              offset: const Offset(0, 2),
                                            ),
                                          ],
                                        ),
                                        alignment: Alignment.center,
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Text(
                                              DateFormat(
                                                'HH:mm',
                                              ).format(existingSlot.startTime),
                                              style: outfitBold(
                                                fontSize: 10,
                                                color: Colors.white,
                                              ),
                                            ),
                                            Container(
                                              width: 12,
                                              height: 1,
                                              color: Colors.white24,
                                              margin:
                                                  const EdgeInsets.symmetric(
                                                    vertical: 2,
                                                  ),
                                            ),
                                            Text(
                                              DateFormat(
                                                'HH:mm',
                                              ).format(existingSlot.endTime),
                                              style: outfitBold(
                                                fontSize: 10,
                                                color: Colors.white,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    if (conflictingJob != null)
                                      Positioned.fill(
                                        child: Row(
                                          children: [
                                            Container(
                                              width: 4,
                                              color: Colors.red,
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(
                                              child: Column(
                                                mainAxisAlignment:
                                                    MainAxisAlignment.center,
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    'JOB BOOKED',
                                                    style: outfitBold(
                                                      fontSize: 8,
                                                      color:
                                                          Colors.red.shade400,
                                                    ),
                                                  ),
                                                  Text(
                                                    (conflictingJob['jobReference']
                                                                as String)
                                                            .isNotEmpty
                                                        ? conflictingJob['jobReference']
                                                        : (conflictingJob['title'] ??
                                                              'Booked'),
                                                    style: outfitBold(
                                                      fontSize: 9,
                                                      color:
                                                          Colors.red.shade900,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ],
                      );
                    }),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  void _handleSlotTap(
    BuildContext context,
    DateTime slotStart,
    SiteVisitSlotModel? existingSlot,
    Map<String, dynamic>? conflictingJob,
    ThemeConfig theme,
  ) {
    if (existingSlot != null && !existingSlot.isAvailable) {
      Get.defaultDialog(
        title: 'Slot Booked',
        middleText: 'This slot has already been booked by a customer.',
        textConfirm: 'OK',
        onConfirm: () => Get.back(),
        buttonColor: primary,
      );
      return;
    }
    final format = DateFormat('EEE, d MMM - HH:mm');
    Get.bottomSheet(
      SafeArea(
        child: Container(
          decoration: BoxDecoration(
            color: theme.MprimaryBackground,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          padding: EdgeInsets.fromLTRB(
            24,
            24,
            24,
            MediaQuery.of(context).padding.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                existingSlot != null ? 'Remove Visit Slot' : 'Add Visit Slot',
                style: outfitBold(fontSize: 20, color: theme.MprimaryText),
              ),
              const SizedBox(height: 16),
              Text(
                'Time: ${format.format(slotStart)}',
                style: outfitMedium(fontSize: 16, color: theme.MsecondaryText),
              ),
              if (conflictingJob != null) ...[
                const SizedBox(height: 12),
                Text(
                  'Warning: Overlaps with ${conflictingJob['title']}',
                  style: outfitMedium(fontSize: 14, color: Colors.red),
                ),
              ],
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Get.back(),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Get.back();
                        if (existingSlot != null) {
                          controller.removeSiteVisitSlot(existingSlot.id);
                        } else {
                          controller.createSiteVisitSlot(
                            slotStart,
                            slotStart.add(const Duration(minutes: 15)),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: existingSlot != null
                            ? Colors.red
                            : primary,
                      ),
                      child: Text(existingSlot != null ? 'Remove' : 'Confirm'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  Widget _buildReminderHeader(BuildContext context, ThemeConfig theme) {
    return Obx(() {
      final settings = controller.siteVisitReminderSettings;
      final bool isEnabled = settings['enabled'] ?? false;
      final bool notifyEmail = settings['notifyEmail'] ?? true;
      final bool notifySMS = settings['notifySMS'] ?? false;
      final bool isTrial = controller.isTrial.value;

      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.amber.withOpacity(0.05),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.amber.withOpacity(0.1)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.notifications_active_outlined,
                  size: 16,
                  color: isEnabled ? Colors.amber.shade700 : Colors.grey,
                ),
                const SizedBox(width: 8),
                Text(
                  '24h Reminder',
                  style: outfitBold(
                    fontSize: 12,
                    color: Colors.amber.shade900.withOpacity(0.8),
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 24,
                  width: 40,
                  child: Transform.scale(
                    scale: 0.7,
                    child: Switch(
                      value: isEnabled,
                      onChanged: (val) {
                        final newSettings = Map<String, dynamic>.from(settings);
                        newSettings['enabled'] = val;
                        controller.saveReminderSettings(newSettings);
                      },
                      activeTrackColor: Colors.amber.shade600,
                      activeThumbColor: Colors.white,
                      inactiveTrackColor: Colors.grey.shade300,
                    ),
                  ),
                ),
                if (isEnabled) ...[
                  const SizedBox(width: 4),
                  Container(
                    height: 16,
                    width: 1,
                    color: Colors.amber.withOpacity(0.2),
                  ),
                  const SizedBox(width: 4),
                  _buildIconButton(
                    icon: Icons.mail_outline,
                    isSelected: notifyEmail,
                    onTap: () {
                      final newSettings = Map<String, dynamic>.from(settings);
                      newSettings['notifyEmail'] = !notifyEmail;
                      controller.saveReminderSettings(newSettings);
                    },
                  ),
                  const SizedBox(width: 2),
                  _buildIconButton(
                    icon: Icons.message_outlined,
                    isSelected: notifySMS,
                    isLocked: isTrial,
                    onTap: () {
                      if (isTrial) {
                        AppSnackbar().show(
                          title: 'SMS Addon Required',
                          message:
                              'SMS notifications require credits (ADDON). Visit the SMS Addon page to purchase credits.',
                          type: SnackType.info,
                        );
                        Get.toNamed(Routes.smscredit);
                        return;
                      }
                      final newSettings = Map<String, dynamic>.from(settings);
                      newSettings['notifySMS'] = !notifySMS;
                      controller.saveReminderSettings(newSettings);
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      );
    });
  }

  Widget _buildIconButton({
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
    bool isLocked = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.amber.withOpacity(0.1)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 16,
          color: isLocked
              ? Colors.grey.withOpacity(0.4)
              : (isSelected ? Colors.amber.shade700 : Colors.grey),
        ),
      ),
    );
  }
}
