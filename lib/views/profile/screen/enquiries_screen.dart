import 'dart:ui' as ui;

import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/settings/enquiries_controller.dart';
import 'package:day_done/model/enquiry_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/services/file_share/file_share_io.dart';
import 'package:day_done/views/profile/bottomsheet/enquiry_details_sheet.dart';
import 'package:day_done/views/profile/widget/site_visit_calendar_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:qr_flutter/qr_flutter.dart';

class EnquiriesScreen extends GetView<EnquiriesController> {
  const EnquiriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            const SizedBox(height: 16),
            _buildTabSwitcher(context),
            const SizedBox(height: 24),
            Expanded(
              child: Obx(() {
                if (controller.selectedTab.value == 1) {
                  return _buildFormSettings(context);
                } else if (controller.selectedTab.value == 2) {
                  return SiteVisitCalendarWidget();
                }

                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }

                return Column(
                  children: [
                    _buildStatusTabs(context),
                    Expanded(
                      child: controller.filteredEnquiries.isEmpty
                          ? Center(
                              child: Text(
                                'No enquiries found.',
                                style: outfitBold(
                                  fontSize: 20,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                            )
                          : ListView.separated(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 8,
                              ),
                              itemCount: controller.filteredEnquiries.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(height: 16),
                              itemBuilder: (context, index) {
                                final enquiry =
                                    controller.filteredEnquiries[index];
                                final isConverted =
                                    enquiry.status.toLowerCase() == 'converted';

                                String statusDisplay =
                                    enquiry.status.capitalizeFirst ?? '';
                                Color statusColor = theme.McardBackground;
                                Color statusTextColor = theme.MsecondaryText;

                                final infoState = enquiry.infoRequest.isNotEmpty
                                    ? enquiry.infoRequest
                                    : (enquiry.status == 'info_requested'
                                          ? 'requested'
                                          : 'none');

                                if (infoState == 'requested') {
                                  statusDisplay = 'Info Requested';
                                  statusColor = theme.isDarkMode
                                      ? const Color(0xff1A2035)
                                      : const Color(0xFFE0E7FF);
                                  statusTextColor = const Color(0xFF4338CA);
                                } else if (infoState == 'provided') {
                                  statusDisplay = 'Info Provided';
                                  statusColor = theme.isDarkMode
                                      ? const Color(0xff132824)
                                      : const Color(0xFFCCFBF1);
                                  statusTextColor = const Color(0xFF0F766E);
                                } else if (isConverted) {
                                  statusDisplay = 'Converted';
                                  statusColor = theme.isDarkMode
                                      ? const Color(0xff132318)
                                      : const Color(0xFFe9f9ef);
                                  statusTextColor = successColor;
                                } else if (enquiry.status == 'contacted') {
                                  statusDisplay = 'Contacted';
                                  statusColor = theme.isDarkMode
                                      ? const Color(0xff2A2118)
                                      : const Color(0xFFFEF3C7);
                                  statusTextColor = const Color(0xFFB45309);
                                } else {
                                  statusDisplay = 'New';
                                  statusColor = theme.isDarkMode
                                      ? const Color(0xff151c28)
                                      : const Color(0xFFebf3fe);
                                  statusTextColor = primary;
                                }

                                String timeString = '';
                                if (enquiry.createdAt != null) {
                                  timeString = DateFormat(
                                    'dd MMM yyyy, hh:mm a',
                                  ).format(enquiry.createdAt!);
                                }

                                String displayName = enquiry.name;
                                if (displayName.isEmpty) {
                                  displayName =
                                      "${enquiry.firstName} ${enquiry.lastName}"
                                          .trim();
                                }

                                return _buildEnquiryCard(
                                  context: context,
                                  enquiry: enquiry,
                                  isConverted: isConverted,
                                  name: displayName.isEmpty
                                      ? 'Unknown'
                                      : displayName,
                                  time: timeString,
                                  email: enquiry.email.isEmpty
                                      ? 'N/A'
                                      : enquiry.email,
                                  phone: enquiry.phone.isEmpty
                                      ? 'N/A'
                                      : enquiry.phone,
                                  location: enquiry.address.isEmpty
                                      ? 'N/A'
                                      : enquiry.address,
                                  status: statusDisplay,
                                  statusColor: statusColor,
                                  statusTextColor: statusTextColor,
                                  primaryAction: isConverted
                                      ? 'View Customer'
                                      : 'Create Job',
                                  onViewTap: () {
                                    Get.bottomSheet(
                                      EnquiryDetailsSheet(enquiry: enquiry),
                                      isScrollControlled: true,
                                      backgroundColor: Colors.transparent,
                                    );
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = ThemeConfig(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () => Get.back(),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.MstrokeColor),
                color: theme.McardBackground,
              ),
              child: Icon(
                Icons.arrow_back,
                color: theme.MprimaryText,
                size: 20,
              ),
            ),
          ),
          Text(
            'Enquiries',
            style: outfitBold(fontSize: 20, color: theme.MprimaryText),
          ),
          const SizedBox(width: 44),
        ],
      ),
    );
  }

  Widget _buildTabSwitcher(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Obx(
        () => Row(
          spacing: 12,
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => controller.selectedTab.value = 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: controller.selectedTab.value == 0
                        ? primary
                        : theme.McardBackground,
                    borderRadius: BorderRadius.circular(8),
                    border: controller.selectedTab.value == 0
                        ? null
                        : Border.all(color: theme.MstrokeColor),
                  ),
                  child: Center(
                    child: Text(
                      'Enquiries',
                      style: outfitMedium(
                        fontSize: 14,
                        color: controller.selectedTab.value == 0
                            ? white
                            : theme.MsecondaryText,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: GestureDetector(
                onTap: () => controller.selectedTab.value = 1,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: controller.selectedTab.value == 1
                        ? primary
                        : theme.McardBackground,
                    borderRadius: BorderRadius.circular(8),
                    border: controller.selectedTab.value == 1
                        ? null
                        : Border.all(color: theme.MstrokeColor),
                  ),
                  child: Center(
                    child: Text(
                      'Settings',
                      style: outfitMedium(
                        fontSize: 14,
                        color: controller.selectedTab.value == 1
                            ? white
                            : theme.MsecondaryText,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: GestureDetector(
                onTap: () => controller.selectedTab.value = 2,
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: controller.selectedTab.value == 2
                        ? primary
                        : theme.McardBackground,
                    borderRadius: BorderRadius.circular(8),
                    border: controller.selectedTab.value == 2
                        ? null
                        : Border.all(color: theme.MstrokeColor),
                  ),
                  child: Center(
                    child: Text(
                      'Site Visits',
                      style: outfitMedium(
                        fontSize: 14,
                        color: controller.selectedTab.value == 2
                            ? white
                            : theme.MsecondaryText,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusTabs(BuildContext context) {
    return Container(
      height: 40,
      margin: const EdgeInsets.only(bottom: 12),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          _buildStatusTab('all', 'All', context),
          _buildStatusTab('new', 'New', context),
          _buildStatusTab('info_requested', 'Info Requested', context),
          _buildStatusTab('contacted', 'Contacted', context),
          _buildStatusTab('converted', 'Converted', context),
        ],
      ),
    );
  }

  Widget _buildStatusTab(String filter, String label, BuildContext context) {
    final theme = ThemeConfig(context);
    return Obx(() {
      final isSelected = controller.activeFilter.value == filter;
      final count = controller.countForFilter(filter);
      return GestureDetector(
        onTap: () => controller.activeFilter.value = filter,
        child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isSelected ? primary : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Text(
            '$label ($count)',
            style: outfitMedium(
              fontSize: 14,
              color: isSelected ? primary : theme.MsecondaryText,
            ),
          ),
        ),
      );
    });
  }

  Widget _buildEnquiryCard({
    required EnquiryModel enquiry,
    required bool isConverted,
    required String name,
    required String time,
    required String email,
    required String phone,
    required String location,
    required String status,
    Color? statusColor,
    Color? statusTextColor,
    required String primaryAction,
    required VoidCallback onViewTap,
    required BuildContext context,
  }) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: outfitBold(fontSize: 16, color: theme.MprimaryText),
                  ),
                  Text(
                    time,
                    style: outfitRegular(
                      fontSize: 12,
                      color: theme.MsecondaryText,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: statusColor ?? brandsoftaccent.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  status,
                  style: outfitRegular(
                    fontSize: 12,
                    color: statusTextColor ?? primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildInfoRow(
            Icons.mail_outline,
            email,
            context,
            onTap: () {
              if (email != 'N/A') {
                controller.emailCustomerDirectly(email);
              }
            },
          ),
          const SizedBox(height: 8),
          _buildInfoRow(
            Icons.phone_outlined,
            phone,
            context,
            onTap: () {
              if (phone != 'N/A') {
                controller.callCustomerDirectly(phone);
              }
            },
          ),
          const SizedBox(height: 8),
          _buildInfoRow(Icons.location_on_outlined, location, context),
          if (enquiry.infoRequest == 'provided' ||
              enquiry.additionalInfoFromCustomer.isNotEmpty ||
              enquiry.customerPhotos.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: theme.isDarkMode
                    ? const Color(0xff132824)
                    : const Color(0xFFCCFBF1),
                border: Border.all(color: const Color(0xFF99F6E4)),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Response received${enquiry.infoProvidedAt != null ? ' • ${DateFormat('dd MMM yyyy, hh:mm a').format(enquiry.infoProvidedAt!)}' : ''}',
                style: outfitMedium(
                  fontSize: 12,
                  color: const Color(0xFF0F766E),
                ),
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (!isConverted) ...[
            // Main CTA: Convert to Site Visit (Indigo matching web)
            Obx(() {
              final isConverting =
                  controller.convertingVisitIds.contains(enquiry.id);
              return GestureDetector(
                onTap: isConverting
                    ? null
                    : () => controller.convertToSiteVisit(enquiry),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  decoration: BoxDecoration(
                    color: isConverting
                        ? Colors.grey.shade400
                        : const Color(0xFF4F46E5),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: isConverting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.assignment_outlined,
                                color: Colors.white,
                                size: 16,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Convert to Site Visit',
                                style: outfitMedium(
                                  fontSize: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 8),
            // Secondary row: Create Job + View
            Row(
              children: [
                Expanded(
                  child: Obx(() {
                    final isJobLoading =
                        controller.creatingJobIds.contains(enquiry.id);
                    return GestureDetector(
                      onTap: isJobLoading
                          ? null
                          : () => controller.createJobFromEnquiry(enquiry),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: isJobLoading
                              ? Colors.grey.shade400
                              : (theme.isDarkMode
                                  ? const Color(0xFF2E1065)
                                      .withValues(alpha: 0.4)
                                  : const Color(0xFFF3E8FF)),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFFD8B4FE),
                          ),
                        ),
                        child: Center(
                          child: isJobLoading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFF9333EA),
                                  ),
                                )
                              : Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(
                                      Icons.add,
                                      color: Color(0xFF9333EA),
                                      size: 16,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Create Job',
                                      style: outfitMedium(
                                        fontSize: 13,
                                        color: const Color(0xFF9333EA),
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: GestureDetector(
                    onTap: onViewTap,
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: theme.isDarkMode
                            ? darkSecondaryBackground
                            : Colors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: theme.MstrokeColor),
                      ),
                      child: Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.visibility_outlined,
                              color: theme.MprimaryText,
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'View',
                              style: outfitMedium(
                                fontSize: 13,
                                color: theme.MprimaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            // Converted state: View Customer (green) + View
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => controller.viewCustomer(enquiry),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      decoration: BoxDecoration(
                        color: const Color(0xFF16A34A),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.people_outline,
                              color: Colors.white,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'View Customer',
                              style: outfitMedium(
                                fontSize: 14,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: onViewTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: theme.isDarkMode
                          ? darkSecondaryBackground
                          : Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: theme.MstrokeColor),
                    ),
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.visibility_outlined,
                            color: theme.MprimaryText,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'View',
                            style: outfitMedium(
                              fontSize: 13,
                              color: theme.MprimaryText,
                            ),
                          ),
                        ],
                      ),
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

  Widget _buildInfoRow(
    IconData icon,
    String value,
    BuildContext context, {
    VoidCallback? onTap,
  }) {
    final theme = ThemeConfig(context);
    return GestureDetector(
      onTap: onTap,
      child: Row(
        children: [
          Icon(icon, size: 16, color: primary),
          const SizedBox(width: 12),
          Text(
            value,
            style: outfitRegular(fontSize: 13, color: theme.MsecondaryText),
          ),
        ],
      ),
    );
  }

  Widget _buildFormSettings(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          _buildEnquiryLinkCard(context),
          const SizedBox(height: 16),
          _buildHowToUseCard(context),
          const SizedBox(height: 16),
          _buildQRCodeCard(context),
          const SizedBox(height: 16),
          _buildSiteVisitRemindersSettingsCard(context),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSiteVisitRemindersSettingsCard(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.settings_outlined,
                color: Colors.purple.shade600,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Site Visit Reminders',
                style: outfitBold(fontSize: 16, color: theme.MprimaryText),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Configure automated booking confirmations and reminders for your customers.',
            style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
          ),
          const SizedBox(height: 24),

          Obx(
            () => _buildToggleSettingRow(
              context: context,
              title: 'Send Email Confirmations',
              subtitle: 'Customers will receive an email when they book.',
              value: controller.sendEmail.value,
              onChanged: (val) {
                controller.sendEmail.value = val;
                controller.saveReminderSettings();
              },
            ),
          ),
          const SizedBox(height: 12),

          Obx(
            () => _buildToggleSettingRow(
              context: context,
              title: 'Send SMS Confirmations',
              subtitle: 'Customers will receive a text when they book.',
              value: controller.sendSMS.value,
              onChanged: (val) {
                controller.sendSMS.value = val;
                controller.saveReminderSettings();
              },
            ),
          ),
          const SizedBox(height: 24),

          Divider(color: theme.MstrokeColor, height: 1),
          const SizedBox(height: 24),

          Text(
            'Send Reminders Before Visit',
            style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
          ),
          const SizedBox(height: 12),

          Obx(
            () => Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildReminderIntervalPill(context, '3d', '3 Days Before'),
                _buildReminderIntervalPill(context, '1d', '1 Day Before'),
                _buildReminderIntervalPill(context, '3h', '3 Hours Before'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleSettingRow({
    required BuildContext context,
    required String title,
    required String subtitle,
    required bool value,
    required Function(bool) onChanged,
  }) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.isDarkMode
            ? const Color(0xff151c28)
            : const Color(0xFFF9FAFB),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: outfitRegular(
                    fontSize: 12,
                    color: theme.MsecondaryText,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: controller.isSavingSettings.value ? null : onChanged,
            activeThumbColor: white,
            activeTrackColor: Colors.purple.shade600,
            inactiveThumbColor: white,
            inactiveTrackColor: Colors.grey.shade300,
          ),
        ],
      ),
    );
  }

  Widget _buildReminderIntervalPill(
    BuildContext context,
    String id,
    String label,
  ) {
    final theme = ThemeConfig(context);
    final isSelected = controller.reminderIntervals.contains(id);

    return GestureDetector(
      onTap: controller.isSavingSettings.value
          ? null
          : () => controller.toggleReminderInterval(id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? Colors.purple.shade50
              : (theme.isDarkMode ? theme.McardBackground : white),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? Colors.purple.shade200 : theme.MstrokeColor,
          ),
        ),
        child: Text(
          label,
          style: outfitMedium(
            fontSize: 13,
            color: isSelected ? Colors.purple.shade700 : theme.MsecondaryText,
          ),
        ),
      ),
    );
  }

  Widget _buildEnquiryLinkCard(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.share_outlined, color: primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'Your Enquiry Link',
                style: outfitBold(fontSize: 16, color: theme.MprimaryText),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.isDarkMode
                  ? const Color(0xff151c28)
                  : const Color(0xFFF8F9FA),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Obx(
              () => Text(
                controller.enquiryLink.value,
                style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    Clipboard.setData(
                      ClipboardData(text: controller.enquiryLink.value),
                    );
                    AppSnackbar().show(
                      title: 'Success',
                      message: 'Link copied to clipboard',
                      type: SnackType.success,
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: primary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.copy, color: white, size: 16),
                        const SizedBox(width: 8),
                        Text(
                          'Copy Link',
                          style: outfitMedium(fontSize: 14, color: white),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    final tenantId = AppPreferences.getTenantId();
                    if (tenantId != null) {
                      Get.toNamed(
                        Routes.publicEnquiryForm,
                        arguments: tenantId,
                      );
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: theme.isDarkMode
                          ? const Color(0xff151c28)
                          : const Color(0xFFF3F4F6),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.visibility_outlined,
                          color: theme.MprimaryText,
                          size: 16,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Preview',
                          style: outfitMedium(
                            fontSize: 14,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHowToUseCard(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'How to Use',
            style: outfitBold(fontSize: 16, color: theme.MprimaryText),
          ),
          const SizedBox(height: 16),
          _buildInstructionStep(
            context,
            '1',
            'Copy your unique enquiry link and share it on your website, social media, or email',
          ),
          const SizedBox(height: 12),
          _buildInstructionStep(
            context,
            '2',
            'Download the QR code and add it to your flyers, business cards, or printed materials',
          ),
          const SizedBox(height: 12),
          _buildInstructionStep(
            context,
            '3',
            'Customers scan the QR code or visit the link to submit enquiries',
          ),
          const SizedBox(height: 12),
          _buildInstructionStep(
            context,
            '4',
            'View and manage all enquiries in the Enquiries tab',
          ),
        ],
      ),
    );
  }

  Widget _buildInstructionStep(
    BuildContext context,
    String number,
    String text,
  ) {
    final theme = ThemeConfig(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: BoxDecoration(
            color: theme.isDarkMode
                ? const Color(0xff151c28)
                : const Color(0xFFE5EDFF),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              number,
              style: outfitMedium(fontSize: 12, color: primary),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
          ),
        ),
      ],
    );
  }

  Widget _buildQRCodeCard(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.qr_code_2, color: primary, size: 20),
              const SizedBox(width: 8),
              Text(
                'QR Code',
                style: outfitBold(fontSize: 16, color: theme.MprimaryText),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Center(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: white,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Obx(
                () => QrImageView(
                  data: controller.enquiryLink.value,
                  version: QrVersions.auto,
                  size: 200.0,
                  backgroundColor: white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          GestureDetector(
            onTap: () async {
              final link = controller.enquiryLink.value;
              if (link.isEmpty) {
                AppSnackbar().show(
                  title: 'Error',
                  message: 'No link available to download.',
                  type: SnackType.error,
                );
                return;
              }
              try {
                // Show loading indicator
                Get.dialog(
                  const Center(child: CircularProgressIndicator()),
                  barrierDismissible: false,
                );

                final qrPainter = QrPainter(
                  data: link,
                  version: QrVersions.auto,
                  errorCorrectionLevel: QrErrorCorrectLevel.L,
                  gapless: true,
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: Colors.black,
                  ),
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: Colors.black,
                  ),
                );
                final image = await qrPainter.toImage(512);
                final byteData = await image.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                final bytes = byteData!.buffer.asUint8List();

                // Close loading indicator
                if (Get.isDialogOpen ?? false) {
                  Get.back();
                }

                // Share/Download the image using our file share utility
                await shareBytes(
                  bytes: bytes,
                  filename: 'enquiry_qr_code.png',
                  mimeType: 'image/png',
                );
              } catch (e) {
                // Close loading indicator if open
                if (Get.isDialogOpen ?? false) {
                  Get.back();
                }
                AppSnackbar().show(
                  title: 'Error',
                  message: 'Failed to download QR code: $e',
                  type: SnackType.error,
                );
              }
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: primary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.download_outlined, color: white, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Download QR Code',
                    style: outfitMedium(fontSize: 16, color: white),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: Text(
              'Print this QR code on your marketing materials',
              style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}
