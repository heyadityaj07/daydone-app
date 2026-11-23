import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/profile/sms_logs_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class SmsLogsScreen extends StatelessWidget {
  const SmsLogsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(SmsLogsController());
    final theme = ThemeConfig(context);

    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _buildSummaryCards(context, controller),
                    ),
                    const SizedBox(height: 24),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _buildSearchBar(context, controller),
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _buildFilters(context, controller),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: controller.filteredLogs.isEmpty
                          ? _buildEmptyState(context, controller)
                          : ListView.separated(
                              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                              itemCount: controller.filteredLogs.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(height: 16),
                              itemBuilder: (context, index) {
                                final log = controller.filteredLogs[index];
                                return _buildLogItem(
                                  context: context,
                                  controller: controller,
                                  log: log,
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
            'SMS Logs',
            style: outfitMedium(fontSize: 22, color: theme.MprimaryText),
          ),
          const SizedBox(width: 44),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(
    BuildContext context,
    SmsLogsController controller,
  ) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _buildSummaryCard(
            controller.totalSent.value.toString(),
            'Total Sent',
            context,
          ),
          const SizedBox(width: 8),
          _buildSummaryCard(
            controller.deliveredCount.value.toString(),
            'Delivered',
            context,
          ),
          const SizedBox(width: 8),
          _buildSummaryCard(
            controller.failedCount.value.toString(),
            'Failed',
            context,
          ),
          const SizedBox(width: 8),
          _buildSummaryCard(
            controller.queuedCount.value.toString(),
            'Queued',
            context,
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(String count, String label, BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      width: 85,
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            count,
            style: outfitMedium(fontSize: 20, color: theme.MprimaryText),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: outfitRegular(fontSize: 10, color: theme.MsecondaryText),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar(BuildContext context, SmsLogsController controller) {
    final theme = ThemeConfig(context);
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: TextField(
        onChanged: (v) => controller.searchQuery.value = v,
        style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
        decoration: InputDecoration(
          hintText: "Search name, phone, or job...",
          hintStyle: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
          prefixIcon: Icon(Icons.search, color: theme.MsecondaryText, size: 20),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }

  Widget _buildFilters(BuildContext context, SmsLogsController controller) {
    final theme = ThemeConfig(context);
    return Row(
      children: [
        Expanded(
          child: _buildFilterDropdown(
            value: controller.statusFilter.value,
            items: const ["all", "delivered", "failed", "queued"],
            onChanged: (v) => controller.statusFilter.value = v!,
            context: context,
            label: "Status",
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildFilterDropdown(
            value: controller.typeFilter.value,
            items: const ["all", "payment_reminder", "quotation", "invoice"],
            onChanged: (v) => controller.typeFilter.value = v!,
            context: context,
            label: "Type",
          ),
        ),
      ],
    );
  }

  Widget _buildFilterDropdown({
    required String value,
    required List<String> items,
    required void Function(String?) onChanged,
    required BuildContext context,
    required String label,
  }) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          icon: Icon(
            Icons.keyboard_arrow_down,
            color: theme.MsecondaryText,
            size: 18,
          ),
          style: outfitRegular(fontSize: 12, color: theme.MprimaryText),
          onChanged: onChanged,
          items: items.map((item) {
            final display = item == "all"
                ? "All $label"
                : item.replaceAll('_', ' ').capitalizeFirst!;
            return DropdownMenuItem(value: item, child: Text(display));
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildLogItem({
    required BuildContext context,
    required SmsLogsController controller,
    required Map<String, dynamic> log,
  }) {
    final theme = ThemeConfig(context);
    final status = log['status'] as String?;
    final date = log['sentAt'] is Timestamp
        ? (log['sentAt'] as Timestamp).toDate()
        : DateTime.now();
    final formattedDate = DateFormat('dd MMM yyyy, hh:mm a').format(date);

    return GestureDetector(
      onTap: () => _showSMSDetails(context, log, controller),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: theme.MstrokeColor),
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
                      if (log['jobId'] != null)
                        Text(
                          "Job: ${log['jobId']}",
                          style: outfitMedium(
                            fontSize: 12,
                            color: theme.MprimaryText,
                          ),
                        ),
                      Text(
                        log['customerName'] ?? "Unknown Customer",
                        style: outfitMedium(
                          fontSize: 16,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: controller.getStatusBgColor(
                      status,
                      theme.isDarkMode,
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    status == "accepted"
                        ? "Delivered"
                        : (status?.capitalizeFirst ?? "Unknown"),
                    style: outfitMedium(
                      fontSize: 10,
                      color: controller.getStatusColor(status),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              log['message'] ?? "No message content",
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: outfitRegular(
                fontSize: 13,
                color: theme.MprimaryText,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  formattedDate,
                  style: outfitRegular(
                    fontSize: 11,
                    color: theme.MsecondaryText,
                  ),
                ),
                if (log['messageType'] != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: theme.MprimaryText.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      controller.getMessageTypeLabel(log['messageType']),
                      style: outfitRegular(
                        fontSize: 10,
                        color: theme.MprimaryText,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, SmsLogsController controller) {
    final theme = ThemeConfig(context);
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.message_outlined,
            size: 64,
            color: theme.MsecondaryText.withOpacity(0.4),
          ),
          const SizedBox(height: 16),
          Text(
            "No messages found",
            style: outfitMedium(fontSize: 18, color: theme.MprimaryText),
          ),
          const SizedBox(height: 8),
          Text(
            controller.searchQuery.value.isNotEmpty ||
                    controller.statusFilter.value != "all"
                ? "Try adjusting your filters"
                : "Your SMS history will appear here",
            style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
          ),
        ],
      ),
    );
  }

  void _showSMSDetails(
    BuildContext context,
    Map<String, dynamic> log,
    SmsLogsController controller,
  ) {
    final theme = ThemeConfig(context);
    final date = log['sentAt'] is Timestamp
        ? (log['sentAt'] as Timestamp).toDate()
        : DateTime.now();
    final formattedDate = DateFormat('dd MMM yyyy, hh:mm a').format(date);
    final status = log['status'] as String?;

    Get.bottomSheet(
      SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.MstrokeColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "SMS Details",
                      style: outfitMedium(
                        fontSize: 20,
                        color: theme.MprimaryText,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: controller.getStatusBgColor(
                          status,
                          theme.isDarkMode,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        status == "accepted"
                            ? "Delivered"
                            : (status?.capitalizeFirst ?? "Unknown"),
                        style: outfitMedium(
                          fontSize: 12,
                          color: controller.getStatusColor(status),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                _buildDetailRow(
                  "Sent To",
                  log['customerPhone'] ?? "N/A",
                  context,
                ),
                _buildDetailRow(
                  "Customer",
                  log['customerName'] ?? "Unknown",
                  context,
                ),
                _buildDetailRow("Sent At", formattedDate, context),
                if (log['jobId'] != null)
                  _buildDetailRow("Job ID", log['jobId'], context),
                _buildDetailRow(
                  "Message Type",
                  controller.getMessageTypeLabel(log['messageType']),
                  context,
                ),
                if (log['creditsUsed'] != null)
                  _buildDetailRow(
                    "Credits Used",
                    "${log['creditsUsed']}",
                    context,
                  ),
                if (log['twilioSid'] != null)
                  _buildDetailRow("SID", log['twilioSid'], context),

                const SizedBox(height: 24),
                Text(
                  "Message Content",
                  style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.MprimaryBackground,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: theme.MstrokeColor),
                  ),
                  child: Text(
                    log['message'] ?? "No content",
                    style: outfitRegular(
                      fontSize: 14,
                      color: theme.MprimaryText,
                      height: 1.5,
                    ),
                  ),
                ),
                if (log['errorMessage'] != null) ...[
                  const SizedBox(height: 20),
                  Text(
                    "Error Details",
                    style: outfitRegular(
                      fontSize: 12,
                      color: theme.MsecondaryText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    log['errorMessage'],
                    style: outfitRegular(fontSize: 13, color: errorColor),
                  ),
                ],
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Get.back(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.MdisabledText,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: Text(
                      "Close",
                      style: outfitMedium(fontSize: 16, color: Colors.white),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  Widget _buildDetailRow(String label, String value, BuildContext context) {
    final theme = ThemeConfig(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
          ),
          Text(
            value,
            style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
          ),
        ],
      ),
    );
  }
}
