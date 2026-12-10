import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/settings/invoice_hub_controller.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/model/xero_sync_state.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class InvoiceHubScreen extends GetView<InvoiceHubController> {
  const InvoiceHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Scaffold(
      backgroundColor: theme.secondaryBg,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: theme.titleColor,
            size: 20,
          ),
          onPressed: () => Get.back(),
        ),
        centerTitle: true,
        title: Text(
          "Invoice Hub",
          style: outfitTextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w900,
            color: theme.titleColor,
          ).copyWith(letterSpacing: -0.5),
        ),
      ),
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              // Header with Total Pending Metric Card and Sort Dropdown
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Obx(
                          () => _buildTotalPendingMetricCard(
                            context,
                            amount: controller.totalOverallPending,
                          ),
                        ),
                      ),
                      12.width,
                      _buildSortDropdown(context),
                    ],
                  ),
                ),
              ),

              // Search and Filters
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                  child: Column(
                    children: [
                      TextField(
                        onChanged: (v) => controller.setSearchTerm(v),
                        style: outfitMedium(
                          fontSize: 14,
                          color: theme.titleColor,
                        ),
                        decoration: InputDecoration(
                          hintText: "Search by customer or job...",
                          hintStyle: outfitRegular(
                            fontSize: 14,
                            color: theme.subtitleColor,
                          ),
                          prefixIcon: Icon(
                            Icons.search_rounded,
                            color: theme.subtitleColor,
                            size: 20,
                          ),
                          filled: true,
                          fillColor: theme.cardBg,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: theme.dividerColor),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: BorderSide(color: theme.dividerColor),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(
                              color: Color(0xFF9333EA),
                            ),
                          ),
                        ),
                      ),
                      16.height,
                      Obx(
                        () => Row(
                          children: [
                            _filterChip("All", "all"),
                            8.width,
                            _filterChip("Pending", "pending"),
                            8.width,
                            _filterChip("Sent", "sent"),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Customers List
              Obx(() {
                if (controller.isLoading.value) {
                  return const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                if (controller.customerGroups.isEmpty) {
                  return SliverFillRemaining(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            size: 64,
                            color: theme.dividerColor,
                          ),
                          16.height,
                          Text(
                            "All Caught Up!",
                            style: outfitBold(
                              fontSize: 18,
                              color: theme.titleColor,
                            ),
                          ),
                          Text(
                            "No pending invoices to send right now.",
                            style: outfitRegular(
                              fontSize: 14,
                              color: theme.subtitleColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 0,
                    ),
                    child: Column(
                      children: controller.customerGroups.map((group) {
                        return _buildCustomerAccordion(context, group);
                      }).toList(),
                    ),
                  ),
                );
              }),
              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
          Obx(() {
            if (!controller.isProcessing.value) {
              return const SizedBox.shrink();
            }
            return Container(
              color: Colors.black.withValues(alpha: 0.4),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 24,
                  ),
                  margin: const EdgeInsets.symmetric(horizontal: 36),
                  decoration: BoxDecoration(
                    color: theme.cardBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: theme.dividerColor, width: 0.8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.2),
                        blurRadius: 24,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 44,
                        height: 44,
                        child: CircularProgressIndicator(
                          strokeWidth: 3.5,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            Color(0xFF9333EA),
                          ),
                          backgroundColor: Color(0xFFE9D5FF),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        controller.processingMessage.value.isNotEmpty
                            ? controller.processingMessage.value
                            : "Processing...",
                        textAlign: TextAlign.center,
                        style: outfitBold(
                          fontSize: 16,
                          color: theme.titleColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "Please wait, do not close the app",
                        textAlign: TextAlign.center,
                        style: outfitRegular(
                          fontSize: 12,
                          color: theme.subtitleColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
      floatingActionButton: Obx(() {
        // Trigger bulk preview dialog if reactive state changes
        if (controller.showBulkPreview.value) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => _showBulkPreview(context),
          );
        }

        if (controller.selectedJobIds.isEmpty) return const SizedBox.shrink();

        final isProc = controller.isProcessing.value;
        return FloatingActionButton.extended(
          heroTag: "send_bulk",
          onPressed: isProc ? null : controller.sendBulkInvoices,
          label: isProc
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      "Sending...",
                      style: outfitBold(fontSize: 14, color: Colors.white),
                    ),
                  ],
                )
              : Text(
                  "Send ${controller.selectedJobIds.length} Invoices",
                  style: outfitBold(fontSize: 14, color: Colors.white),
                ),
          icon: isProc
              ? null
              : const Icon(Icons.send_rounded, color: Colors.white),
          backgroundColor: isProc
              ? const Color(0xFF9333EA).withValues(alpha: 0.6)
              : const Color(0xFF9333EA),
          elevation: 4,
        );
      }),
    );
  }

  Widget _buildWebStyleMetricCard(
    BuildContext context, {
    required String title,
    required double amount,
    required IconData icon,
    required Color color,
  }) {
    final theme = ThemeConfig(context);
    return Container(
      width: 260,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: theme.dividerColor, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: color.withOpacity(0.03),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          16.height,
          Text(
            title,
            style: outfitTextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: theme.subtitleColor,
            ).copyWith(letterSpacing: 1),
          ),
          4.height,
          FittedBox(
            child: Text(
              NumberFormat.currency(
                locale: "en_GB",
                symbol: "£",
              ).format(amount),
              style: outfitTextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w900,
                color: theme.titleColor,
              ).copyWith(letterSpacing: -0.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTotalPendingMetricCard(
    BuildContext context, {
    required double amount,
  }) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.dividerColor, width: 0.8),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: theme.isDarkMode
                  ? const Color(0xFF9333EA).withValues(alpha: 0.2)
                  : const Color(0xFFF3E8FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.currency_pound_rounded,
              color: Color(0xFF9333EA),
              size: 22,
            ),
          ),
          12.width,
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "TOTAL PENDING",
                  style: outfitTextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: theme.subtitleColor,
                  ).copyWith(letterSpacing: 1),
                ),
                2.height,
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    NumberFormat.currency(
                      locale: "en_GB",
                      symbol: "£",
                    ).format(amount),
                    style: outfitTextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: theme.titleColor,
                    ).copyWith(letterSpacing: -0.5),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, String value) {
    final theme = ThemeConfig(Get.context!);
    final isSelected = controller.activeFilter.value == value;
    return GestureDetector(
      onTap: () => controller.setActiveFilter(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF9333EA) : theme.cardBg,
          borderRadius: BorderRadius.circular(100),
          border: Border.all(
            color: isSelected ? const Color(0xFF9333EA) : theme.dividerColor,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF9333EA).withValues(alpha: 0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: Text(
          label,
          style: outfitBold(
            fontSize: 13,
            color: isSelected ? Colors.white : theme.subtitleColor,
          ),
        ),
      ),
    );
  }

  Widget _buildSortDropdown(BuildContext context) {
    final theme = ThemeConfig(context);
    final sortLabels = {
      'mostPending': 'Most Pending',
      'asc': 'Ascending',
      'desc': 'Descending',
    };

    return Obx(() {
      final currentSort = controller.sortOption.value;
      final currentLabel = sortLabels[currentSort] ?? 'Most Pending';

      return Theme(
        data: Theme.of(context).copyWith(
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
        ),
        child: PopupMenuButton<String>(
          initialValue: currentSort,
          onSelected: (val) => controller.setSortOption(val),
          offset: const Offset(0, 56),
          position: PopupMenuPosition.under,
          elevation: 8,
          color: theme.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: theme.dividerColor, width: 0.8),
          ),
          itemBuilder: (context) {
            return sortLabels.entries.map((entry) {
              final isSelected = entry.key == currentSort;
              return PopupMenuItem<String>(
                value: entry.key,
                height: 44,
                child: Row(
                  children: [
                    SizedBox(
                      width: 20,
                      child: isSelected
                          ? const Icon(
                              Icons.check_rounded,
                              size: 18,
                              color: Color(0xFF9333EA),
                            )
                          : const SizedBox.shrink(),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      entry.value,
                      style: outfitBold(
                        fontSize: 13,
                        color: isSelected
                            ? const Color(0xFF9333EA)
                            : theme.titleColor,
                      ),
                    ),
                  ],
                ),
              );
            }).toList();
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: theme.cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: theme.dividerColor, width: 0.8),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  "SORT BY",
                  style: outfitTextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: theme.subtitleColor,
                  ).copyWith(letterSpacing: 1),
                ),
                4.height,
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      currentLabel,
                      style: outfitTextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: theme.titleColor,
                      ),
                    ),
                    4.width,
                    Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: theme.subtitleColor,
                      size: 18,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    });
  }

  Widget _buildCustomerAccordion(BuildContext context, CustomerJobGroup group) {
    final theme = ThemeConfig(context);
    return Obx(() {
      final isExpanded = group.isExpanded.value;
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: theme.cardBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.dividerColor, width: 0.8),
        ),
        child: Column(
          children: [
            InkWell(
              onTap: () => group.isExpanded.toggle(),
              borderRadius: BorderRadius.circular(12),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            const Color(0xFF9333EA).withOpacity(0.1),
                            const Color(0xFFC084FC).withOpacity(0.1),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFF9333EA).withOpacity(0.1),
                        ),
                      ),
                      child: const Icon(
                        Icons.person_rounded,
                        color: Color(0xFF9333EA),
                        size: 24,
                      ),
                    ),
                    16.width,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            group.customerName,
                            style: outfitTextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: theme.titleColor,
                            ),
                          ),
                          Row(
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: const BoxDecoration(
                                  color: Color(0xFF9333EA),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              8.width,
                              Text(
                                group.subtext,
                                style: outfitMedium(
                                  fontSize: 12,
                                  color: theme.subtitleColor,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: theme.secondaryBg,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isExpanded
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: theme.subtitleColor,
                        size: 20,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (isExpanded) ...[
              Divider(height: 1, color: theme.dividerColor),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    if (group.pendingJobs.isEmpty && group.sentJobs.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        width: double.infinity,
                        alignment: Alignment.center,
                        child: Text(
                          "No pending invoices for this customer.",
                          style: outfitMedium(
                            fontSize: 14,
                            color: theme.subtitleColor,
                          ),
                        ),
                      ),
                    if (group.pendingJobs.isNotEmpty)
                      _buildDetailedSubSection(
                        context,
                        "Pending",
                        group.pendingJobs,
                        group,
                      ),
                    if (group.sentJobs.isNotEmpty) ...[
                      if (group.pendingJobs.isNotEmpty)
                        const SizedBox(height: 16),
                      _buildDetailedSubSection(
                        context,
                        "Sent",
                        group.sentJobs,
                        group,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    });
  }

  Widget _buildDetailedSubSection(
    BuildContext context,
    String title,
    List<Map<String, dynamic>> jobs,
    CustomerJobGroup group,
  ) {
    final theme = ThemeConfig(context);
    final double totalAmount = jobs.fold(
      0.0,
      (sum, j) => sum + (j['renderAmount'] ?? 0.0),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: outfitTextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w400,
                  color: theme.titleColor,
                ),
              ),
              Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        "TOTAL AMOUNT",
                        style: outfitTextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.w800,
                          color: theme.subtitleColor,
                        ).copyWith(letterSpacing: 0.5),
                      ),
                      Text(
                        NumberFormat.currency(
                          locale: "en_GB",
                          symbol: "£",
                        ).format(totalAmount),
                        style: outfitBold(
                          fontSize: 14,
                          color: const Color(0xFF2563EB),
                        ),
                      ),
                    ],
                  ),
                  16.width,
                  _buildWebStyleButton(
                    jobs.every(
                          (j) => controller.selectedJobIds.contains(j['id']),
                        )
                        ? "Deselect All"
                        : "Select All",
                    const Color(0xFF9333EA),
                    () => controller.toggleCustomerSelectAll(group, jobs),
                  ),
                  8.width,
                  _buildWebStyleButton(
                    "Actions",
                    const Color(0xFFF3F4F6),
                    () {
                      if (jobs.any(
                        (j) => controller.selectedJobIds.contains(j['id']),
                      )) {
                        controller.openBulkPreview(group, jobs);
                      } else {
                        AppSnackbar().show(
                          title: "Info",
                          message: "Select at least one job first",
                          type: SnackType.info,
                        );
                      }
                    },
                    isSecondary: true,
                    textColor: Colors.black87,
                  ),
                ],
              ),
            ],
          ),
        ),
        8.height,
        // Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          color: Colors.grey.withOpacity(0.05),
          child: Row(
            children: [
              36.width, // Checkbox space
              Expanded(child: _tableHeader("JOB DETAILS")),
              Expanded(flex: 1, child: _tableHeader("STATUS / DATE")),
              Expanded(flex: -2, child: _tableHeader("AMOUNT")),
              // const Spacer(),
            ],
          ),
        ),
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: jobs.length,
          itemBuilder: (context, idx) {
            return _buildWebStyleJobRow(
              context,
              jobs[idx],
              group,
              idx == jobs.length - 1,
            );
          },
        ),
      ],
    );
  }

  Widget _tableHeader(String title) {
    return Text(
      title,
      style: outfitTextStyle(
        fontSize: 8,
        fontWeight: FontWeight.w900,
        color: Colors.grey.shade500,
      ),
    );
  }

  Widget _buildWebStyleButton(
    String label,
    Color color,
    VoidCallback? onTap, {
    bool isSecondary = false,
    Color? textColor,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSecondary ? color : color,
          borderRadius: BorderRadius.circular(10),
          border: isSecondary ? null : null,
        ),
        child: Text(
          label,
          style: outfitBold(
            fontSize: 12,
            color: textColor ?? (isSecondary ? Colors.black87 : Colors.white),
          ),
        ),
      ),
    );
  }

  Widget _buildWebStyleJobRow(
    BuildContext context,
    Map<String, dynamic> job,
    CustomerJobGroup group,
    bool isLast,
  ) {
    final theme = ThemeConfig(context);
    final String jobId = job['id'];
    final double amount = (job['renderAmount'] ?? 0.0).toDouble();
    final DateTime? date =
        (job['completedAt'] ??
                job['updatedAt'] ??
                job['scheduledAt'] as Timestamp?)
            ?.toDate();

    return Obx(() {
      final bool isSelected = controller.selectedJobIds.contains(jobId);
      final bool isHighlighted = controller.highlightJobId.value == jobId;
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        decoration: BoxDecoration(
          border: isLast
              ? null
              : Border(
                  bottom: BorderSide(color: theme.dividerColor, width: 0.5),
                ),
          color: isSelected
              ? const Color(0xFF9333EA).withOpacity(0.15)
              : isHighlighted
              ? const Color(0xFF9333EA).withOpacity(0.1)
              : null,
        ),
        child: Column(
          children: [
            Row(
              children: [
                // Checkbox
                InkWell(
                  onTap: () => controller.toggleJobSelection(jobId),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF9333EA)
                          : Colors.transparent,
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF9333EA)
                            : const Color(0xFF9333EA),
                        width: 1.5,
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, size: 14, color: Colors.white)
                        : null,
                  ),
                ),
                16.width,
                // Job Details
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (job['title'] ?? 'JOB-${jobId.substring(0, 5)}')
                            .toString(),
                        style: outfitTextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: theme.titleColor,
                        ),
                      ),
                      Text(
                        "ID: ${(job['jobNumber'] ?? jobId.substring(0, 8)).toString().toUpperCase()}",
                        style: outfitTextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w400,
                          color: theme.subtitleColor,
                        ).copyWith(fontFamily: 'Courier', letterSpacing: -0.2),
                      ),
                    ],
                  ),
                ),
                // Status / Date
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (job['status'] == 'completed'
                                ? 'Completed'
                                : job['status'] == 'scheduled'
                                ? 'Scheduled'
                                : job['status'] ?? 'Active')
                            .toString()
                            .toUpperCase(),
                        style: outfitTextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF9333EA),
                        ).copyWith(letterSpacing: 0.5),
                      ),
                      4.height,
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 13,
                            color: const Color(0xFFC084FC),
                          ),
                          6.width,
                          Text(
                            date != null
                                ? DateFormat('dd/MM/yyyy').format(date)
                                : "N/A",
                            style: outfitMedium(
                              fontSize: 12,
                              color: theme.subtitleColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                // Amount
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        NumberFormat.currency(
                          locale: "en_GB",
                          symbol: "£",
                        ).format(amount),
                        style: outfitTextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: theme.titleColor,
                        ),
                      ),
                      if (job['renderType'] == 'deposit')
                        Container(
                          margin: const EdgeInsets.only(top: 2),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF3E8FF),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            "DEPOSIT",
                            style: outfitTextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                              color: const Color(0xFF9333EA),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            20.height,
            Row(
              children: [
                36.width, // Offset for checkbox
                InkWell(
                  onTap: () {
                    final statusStr =
                        job['calculatedPaymentStatus'] ??
                        (job['paymentStatus'] == 'paid' ? "Paid" : "Not Paid");
                    final isPaid = statusStr == "Paid" || statusStr == "paid";
                    Get.toNamed(
                      '/jobs',
                      arguments: {
                        'initialTab': isPaid ? 'all' : 'unpaid',
                        'fromInvoiceHub': true,
                        'jobId': job['id'],
                      },
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Builder(
                      builder: (context) {
                        final statusStr =
                            job['calculatedPaymentStatus'] ??
                            (job['paymentStatus'] == 'paid'
                                ? "Paid"
                                : "Not Paid");
                        final isPaid =
                            statusStr == "Paid" || statusStr == "paid";
                        return Text(
                          isPaid ? "Paid" : "Not Paid",
                          style: outfitBold(
                            fontSize: 12,
                            color: isPaid
                                ? const Color(0xFF16A34A)
                                : theme.subtitleColor,
                          ),
                        );
                      },
                    ),
                  ),
                ),
                if (controller.isXeroConnected) ...[
                  8.width,
                  Obx(
                    () {
                      final invoice = controller.getInvoiceForJob(jobId);
                      final state = deriveXeroSyncState(
                        isXeroConnected: controller.isXeroConnected,
                        autoSync: controller.isXeroAutoSync,
                        invoice: invoice,
                      );
                      final isSyncing = controller.syncingJobIds.contains(jobId);
                      final isAttention = state == XeroInvoiceSyncState.needsAttention;
                      final isRetrying = state == XeroInvoiceSyncState.retrying;

                      return InkWell(
                        onTap: (isAttention || isRetrying)
                            ? () => controller.retryOrRecoverSync(jobId)
                            : null,
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: state.color.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: state.color.withOpacity(0.3),
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              isSyncing
                                  ? SizedBox(
                                      width: 10,
                                      height: 10,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: state.color,
                                      ),
                                    )
                                  : Icon(
                                      state.icon,
                                      size: 11,
                                      color: state.color,
                                    ),
                              4.width,
                              Text(
                                isSyncing ? "Syncing..." : state.label,
                                style: outfitBold(
                                  fontSize: 10,
                                  color: state.color,
                                ),
                              ),
                              if (isAttention) ...[
                                4.width,
                                Text(
                                  "(Tap to recover)",
                                  style: outfitRegular(
                                    fontSize: 9,
                                    color: state.color,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
                const Spacer(),
                _iconBtn(
                  context,
                  Icons.visibility_rounded,
                  Colors.white,
                  const Color(0xFF9333EA),
                  () => _showPreviewModal(context, job, group),
                  border: Border.all(color: theme.dividerColor),
                ),
                8.width,
                Obx(() {
                  final isDownloading =
                      controller.isGeneratingPdf.value &&
                      controller.generatingPdfJobId.value == jobId;
                  return _iconBtn(
                    context,
                    Icons.file_download_rounded,
                    Colors.white,
                    const Color(0xFF2563EB),
                    () => controller.generatePDF(job),
                    border: Border.all(color: theme.dividerColor),
                    isLoading: isDownloading,
                  );
                }),
                8.width,
                _iconBtn(
                  context,
                  Icons.send_rounded,
                  Colors.white,
                  const Color(0xFF111827),
                  () => _showPreviewModal(
                    context,
                    job,
                    group,
                    fromPreview: false,
                  ),
                  border: Border.all(color: theme.dividerColor),
                  isSendIcon: true,
                ),
                8.width,
                _iconBtn(
                  context,
                  Icons.access_time_rounded,
                  Colors.white,
                  const Color(0xFF111827),
                  () => controller.sendReminder(job),
                  border: Border.all(color: theme.dividerColor),
                ),
              ],
            ),
          ],
        ),
      );
    });
  }

  Widget _iconBtn(
    BuildContext context,
    IconData icon,
    Color bg,
    Color color,
    VoidCallback onTap, {
    BoxBorder? border,
    bool isSendIcon = false,
    bool isLoading = false,
  }) {
    return InkWell(
      onTap: isLoading ? null : onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
          border: border,
        ),
        child: isLoading
            ? SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              )
            : isSendIcon
            ? Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  color: const Color(0xFFE5E7EB),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.black, width: 0.5),
                ),
                child: Center(child: Icon(icon, size: 8, color: Colors.black)),
              )
            : Icon(icon, size: 16, color: color),
      ),
    );
  }

  Future<void> _showPreviewModal(
    BuildContext context,
    Map<String, dynamic> job,
    CustomerJobGroup group, {
    bool fromPreview = true,
  }) async {
    // Show loading
    Get.dialog(
      const Center(child: CircularProgressIndicator()),
      barrierDismissible: false,
    );

    try {
      Map<String, dynamic> effectiveJob = Map<String, dynamic>.from(job);
      try {
        final doc = await FirebaseFirestore.instance
            .collection('jobs')
            .doc(job['id'])
            .get();
        if (doc.exists && doc.data() != null) {
          final freshData = doc.data()!;
          freshData['id'] = doc.id;
          freshData['renderAmount'] = job['renderAmount'];
          freshData['renderType'] = job['renderType'];
          freshData['paidAmount'] = job['paidAmount'];
          effectiveJob = freshData;
        }
      } catch (e) {
        debugPrint("Error fetching fresh job for preview: $e");
      }

      List<Map<String, dynamic>> tasks = controller.getJobTasks(effectiveJob);
      if (tasks.isEmpty) {
        final fetched = await controller.fetchTasksForJobs([job['id']]);
        tasks = controller.getJobTasks(effectiveJob, allFetchedTasks: fetched);
      }
      Get.back(); // close loading

      Get.dialog(
        InvoicePreviewDialog(
          job: effectiveJob,
          tasks: tasks,
          group: group,
          tenantInfo: controller.tenantInfo,
          controller: controller,
          fromPreview: fromPreview,
        ),
        useSafeArea: true,
      );
    } catch (e) {
      Get.back();
      // Handle error
    }
  }

  // --- BULK PREVIEW ---
  void _showBulkPreview(BuildContext context) {
    Get.dialog(
      Obx(() {
        if (!controller.showBulkPreview.value) return const SizedBox.shrink();
        final group = controller.previewCustomer.value;
        if (group == null) return const SizedBox.shrink();

        return BulkPreviewDialog(
          group: group,
          jobs: controller.previewJobs,
          tenantInfo: controller.tenantInfo,
          controller: controller,
        );
      }),
      useSafeArea: true,
    ).then((_) => controller.showBulkPreview.value = false);
  }
}

class BulkPreviewDialog extends StatelessWidget {
  final CustomerJobGroup group;
  final List<Map<String, dynamic>> jobs;
  final Map<String, dynamic> tenantInfo;
  final InvoiceHubController controller;

  const BulkPreviewDialog({
    super.key,
    required this.group,
    required this.jobs,
    required this.tenantInfo,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    double calculatedSubtotal = 0;
    double calculatedVat = 0;

    for (var job in jobs) {
      final Map<String, dynamic> snapshot = job['vatSnapshot'] ?? {};
      final Map<String, dynamic> tenantVat = tenantInfo['vatSettings'] ?? {};
      final bool vatEnabled =
          job['vatEnabled'] ??
          snapshot['enabled'] ??
          tenantVat['enabled'] ??
          false;
      final bool isVatExempt =
          job['customerVatExempt'] == true || job['vatExempt'] == true;
      final bool pricesIncludeVAT =
          job['pricesIncludeVAT'] ??
          snapshot['pricesIncludeVAT'] ??
          tenantVat['pricesIncludeVAT'] ??
          false;
      final double defaultVatRate =
          (job['vatRate'] ??
                  snapshot['defaultRate'] ??
                  tenantVat['defaultRate'] ??
                  20.0)
              .toDouble();

      final List<Map<String, dynamic>> jobTasks = controller.getJobTasks(job);
      if (jobTasks.isEmpty) {
        // Fallback if no tasks found
        final double jobPrice =
            (job['renderAmount'] ?? job['totalAmount'] ?? job['amount'] ?? 0.0)
                .toDouble();
        if (vatEnabled && !isVatExempt) {
          if (pricesIncludeVAT) {
            final double net = jobPrice / (1 + defaultVatRate / 100);
            calculatedVat += (jobPrice - net);
            calculatedSubtotal += net;
          } else {
            calculatedVat += (jobPrice * defaultVatRate / 100);
            calculatedSubtotal += jobPrice;
          }
        } else {
          calculatedSubtotal += jobPrice;
        }
        continue;
      }

      for (var task in jobTasks) {
        final double qty = (task['qty'] ?? task['quantity'] ?? 1).toDouble();
        final double price = (task['price'] ?? 0.0).toDouble();
        final double lineTotal = qty * price;
        final double taskRate =
            (task['vatRate'] ??
                    task['vat'] ??
                    task['vat_rate'] ??
                    defaultVatRate)
                .toDouble();

        if (vatEnabled && !isVatExempt) {
          if (pricesIncludeVAT) {
            final double net = lineTotal / (1 + taskRate / 100);
            calculatedVat += (lineTotal - net);
            calculatedSubtotal += net;
          } else {
            calculatedVat += (lineTotal * taskRate / 100);
            calculatedSubtotal += lineTotal;
          }
        } else {
          calculatedSubtotal += lineTotal;
        }
      }
    }

    final double subtotal = calculatedSubtotal;
    final double vatAmount = calculatedVat;
    final double totalAmount = subtotal + vatAmount;
    final bool hasVat = vatAmount > 0;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: theme.isDarkMode
          ? const Color(0xFF1E1E1E)
          : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 450),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              decoration: const BoxDecoration(
                color: Color(0xFF9333EA),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Invoice Summary",
                          style: outfitTextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ).copyWith(letterSpacing: -0.5),
                        ),
                        Text(
                          group.customerName.toUpperCase(),
                          style: outfitTextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: Colors.white.withOpacity(0.8),
                          ).copyWith(letterSpacing: 1.2),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                    onPressed: () => Get.back(),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ),
            // Jobs List
            Flexible(
              child: Container(
                color: theme.isDarkMode
                    ? Colors.black
                    : const Color(0xFFF9FAFB),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: jobs.asMap().entries.map((entry) {
                      final int idx = entry.key;
                      final Map<String, dynamic> job = entry.value;
                      final double amt = (job['renderAmount'] ?? 0.0)
                          .toDouble();
                      final List<Map<String, dynamic>> rawTasks = controller
                          .getJobTasks(job);

                      final groupMap = <String, String>{};
                      final rawLineItemGroups = job['lineItemGroups'];
                      if (rawLineItemGroups is List) {
                        for (var g in rawLineItemGroups) {
                          if (g is Map) {
                            final gid = (g['id'] ?? '').toString().trim();
                            final gname = (g['name'] ?? '').toString().trim();
                            if (gid.isNotEmpty && gname.isNotEmpty) {
                              groupMap[gid] = gname;
                            }
                          }
                        }
                      }

                      final List<Map<String, dynamic>> displayTasks = [];
                      if (groupMap.isNotEmpty && rawLineItemGroups is List) {
                        final Set<int> addedIndices = {};
                        for (var group in rawLineItemGroups) {
                          if (group is! Map) continue;
                          final gid = (group['id'] ?? '').toString().trim();
                          final gname = (group['name'] ?? '').toString().trim();
                          for (int i = 0; i < rawTasks.length; i++) {
                            if (addedIndices.contains(i)) continue;
                            final t = Map<String, dynamic>.from(
                              rawTasks[i] as Map,
                            );
                            final tGid = (t['groupId'] ?? '').toString().trim();
                            final tCat = (t['category'] ?? '')
                                .toString()
                                .trim();
                            if ((gid.isNotEmpty && tGid == gid) ||
                                (gname.isNotEmpty &&
                                    (tGid.toLowerCase() ==
                                            gname.toLowerCase() ||
                                        tCat.toLowerCase() ==
                                            gname.toLowerCase()))) {
                              displayTasks.add({
                                ...t,
                                '_resolvedGroupName': gname,
                              });
                              addedIndices.add(i);
                            }
                          }
                        }
                        for (int i = 0; i < rawTasks.length; i++) {
                          if (!addedIndices.contains(i)) {
                            displayTasks.add({
                              ...Map<String, dynamic>.from(rawTasks[i] as Map),
                              '_resolvedGroupName': '',
                            });
                          }
                        }
                      } else {
                        for (var t in rawTasks) {
                          displayTasks.add({
                            ...Map<String, dynamic>.from(t as Map),
                            '_resolvedGroupName': '',
                          });
                        }
                      }

                      return Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: theme.isDarkMode
                              ? const Color(0xFF2C2C2C)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(20),
                          child: Stack(
                            children: [
                              Positioned(
                                left: 0,
                                top: 0,
                                bottom: 0,
                                width: 4,
                                child: Container(
                                  color: const Color(0xFF9333EA),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: theme.isDarkMode
                                                ? const Color(
                                                    0xFF9333EA,
                                                  ).withOpacity(0.2)
                                                : const Color(0xFFF3E8FF),
                                            borderRadius: BorderRadius.circular(
                                              100,
                                            ),
                                          ),
                                          child: Text(
                                            "JOB ${idx + 1}",
                                            style: outfitTextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w900,
                                              color: const Color(0xFF9333EA),
                                            ).copyWith(letterSpacing: 1),
                                          ),
                                        ),
                                        8.width,
                                        Text(
                                          (job['jobNumber'] ??
                                                  job['id'].substring(0, 8))
                                              .toString()
                                              .toUpperCase(),
                                          style: outfitTextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w400,
                                            color: theme.subtitleColor,
                                          ).copyWith(fontFamily: 'Courier'),
                                        ),
                                      ],
                                    ),
                                    8.height,
                                    Text(
                                      job['title'] ?? "Service",
                                      style:
                                          outfitTextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w900,
                                            color: theme.titleColor,
                                          ).copyWith(
                                            letterSpacing: -0.2,
                                            height: 1.1,
                                          ),
                                    ),
                                    if (displayTasks.isNotEmpty) ...[
                                      12.height,
                                      ...() {
                                        final List<Widget> taskWidgets = [];
                                        String? currentGroup;

                                        for (var task in displayTasks) {
                                          final groupName =
                                              (task['_resolvedGroupName'] ?? '')
                                                  .toString();
                                          if (groupName.isNotEmpty &&
                                              groupName != currentGroup) {
                                            currentGroup = groupName;
                                            taskWidgets.add(
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 6,
                                                  bottom: 4,
                                                ),
                                                child: Row(
                                                  children: [
                                                    const Icon(
                                                      Icons.folder_open_rounded,
                                                      size: 13,
                                                      color: Color(0xFF9333EA),
                                                    ),
                                                    6.width,
                                                    Text(
                                                      groupName.toUpperCase(),
                                                      style:
                                                          outfitTextStyle(
                                                            fontSize: 10,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            color:
                                                                theme.isDarkMode
                                                                ? Colors.white70
                                                                : const Color(
                                                                    0xFF475569,
                                                                  ),
                                                          ).copyWith(
                                                            letterSpacing: 0.5,
                                                          ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          } else if (groupName.isEmpty &&
                                              currentGroup != null &&
                                              currentGroup.isNotEmpty) {
                                            currentGroup = '';
                                            taskWidgets.add(
                                              Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 6,
                                                  bottom: 4,
                                                ),
                                                child: Text(
                                                  "OTHER ITEMS",
                                                  style:
                                                      outfitTextStyle(
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: theme.isDarkMode
                                                            ? Colors.white70
                                                            : const Color(
                                                                0xFF475569,
                                                              ),
                                                      ).copyWith(
                                                        letterSpacing: 0.5,
                                                      ),
                                                ),
                                              ),
                                            );
                                          }

                                          final qty =
                                              ((task['qty'] ??
                                                          task['quantity'] ??
                                                          1)
                                                      as num)
                                                  .toDouble();
                                          final price =
                                              ((task['price'] ?? 0.0) as num)
                                                  .toDouble();
                                          final lineTotal = qty * price;
                                          final category =
                                              (task['category'] ?? '')
                                                  .toString()
                                                  .trim();
                                          final description =
                                              (task['description'] ?? '')
                                                  .toString()
                                                  .trim();

                                          taskWidgets.add(
                                            Padding(
                                              padding: const EdgeInsets.only(
                                                bottom: 6,
                                              ),
                                              child: Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                mainAxisAlignment:
                                                    MainAxisAlignment
                                                        .spaceBetween,
                                                children: [
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Wrap(
                                                          crossAxisAlignment:
                                                              WrapCrossAlignment
                                                                  .center,
                                                          spacing: 6,
                                                          runSpacing: 2,
                                                          children: [
                                                            Text(
                                                              task['title'] ??
                                                                  task['name'] ??
                                                                  "Item",
                                                              style: outfitMedium(
                                                                fontSize: 12,
                                                                color: theme
                                                                    .titleColor,
                                                              ),
                                                            ),
                                                            if (category
                                                                .isNotEmpty)
                                                              Container(
                                                                padding:
                                                                    const EdgeInsets.symmetric(
                                                                      horizontal:
                                                                          6,
                                                                      vertical:
                                                                          1.5,
                                                                    ),
                                                                decoration: BoxDecoration(
                                                                  color:
                                                                      theme
                                                                          .isDarkMode
                                                                      ? const Color(
                                                                          0xFF9333EA,
                                                                        ).withOpacity(
                                                                          0.2,
                                                                        )
                                                                      : const Color(
                                                                          0xFFF3E8FF,
                                                                        ),
                                                                  borderRadius:
                                                                      BorderRadius.circular(
                                                                        4,
                                                                      ),
                                                                  border: Border.all(
                                                                    color:
                                                                        theme
                                                                            .isDarkMode
                                                                        ? const Color(
                                                                            0xFF9333EA,
                                                                          ).withOpacity(
                                                                            0.4,
                                                                          )
                                                                        : const Color(
                                                                            0xFFE9D5FF,
                                                                          ),
                                                                  ),
                                                                ),
                                                                child: Text(
                                                                  category,
                                                                  style: const TextStyle(
                                                                    fontSize:
                                                                        10,
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w600,
                                                                    color: Color(
                                                                      0xFF9333EA,
                                                                    ),
                                                                  ),
                                                                ),
                                                              ),
                                                          ],
                                                        ),
                                                        if (description
                                                            .isNotEmpty) ...[
                                                          2.height,
                                                          Text(
                                                            description,
                                                            style: outfitRegular(
                                                              fontSize: 10,
                                                              color: theme
                                                                  .subtitleColor,
                                                            ),
                                                          ),
                                                        ],
                                                        if (qty > 1) ...[
                                                          2.height,
                                                          Text(
                                                            "Qty: ${qty.toStringAsFixed(0)} × £${price.toStringAsFixed(2)}",
                                                            style: outfitRegular(
                                                              fontSize: 10,
                                                              color: theme
                                                                  .subtitleColor,
                                                            ),
                                                          ),
                                                        ],
                                                      ],
                                                    ),
                                                  ),
                                                  8.width,
                                                  Text(
                                                    NumberFormat.currency(
                                                      locale: "en_GB",
                                                      symbol: "£",
                                                    ).format(lineTotal),
                                                    style: outfitBold(
                                                      fontSize: 12,
                                                      color: theme.titleColor,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          );
                                        }
                                        return taskWidgets;
                                      }(),
                                    ] else ...[
                                      12.height,
                                      Text(
                                        "Fixed price job",
                                        style: outfitTextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w400,
                                          color: theme.subtitleColor,
                                        ),
                                      ),
                                    ],
                                    Divider(
                                      height: 24,
                                      color: theme.dividerColor,
                                    ),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          job['renderType'] == 'deposit'
                                              ? 'Deposit'
                                              : 'Total',
                                          style: outfitBold(
                                            fontSize: 14,
                                            color: theme.titleColor,
                                          ),
                                        ),
                                        Text(
                                          NumberFormat.currency(
                                            locale: "en_GB",
                                            symbol: "£",
                                          ).format(amt),
                                          style: outfitTextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w900,
                                            color: theme.titleColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
            // Footer
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: theme.isDarkMode
                    ? const Color(0xFF1E1E1E)
                    : Colors.white,
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Subtotal:",
                        style: outfitTextStyle(
                          fontSize: 12,
                          color: theme.subtitleColor,
                        ),
                      ),
                      Text(
                        NumberFormat.currency(
                          locale: "en_GB",
                          symbol: "£",
                        ).format(subtotal),
                        style: outfitBold(
                          fontSize: 14,
                          color: theme.titleColor,
                        ),
                      ),
                    ],
                  ),
                  if (hasVat) ...[
                    4.height,
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "VAT Total:",
                          style: outfitTextStyle(
                            fontSize: 12,
                            color: theme.subtitleColor,
                          ),
                        ),
                        Text(
                          NumberFormat.currency(
                            locale: "en_GB",
                            symbol: "£",
                          ).format(vatAmount),
                          style: outfitBold(
                            fontSize: 14,
                            color: theme.titleColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                  Divider(height: 24, color: theme.dividerColor),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "INVOICE TOTAL",
                            style: outfitTextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              color: theme.subtitleColor,
                            ).copyWith(letterSpacing: 1.2),
                          ),
                          Text(
                            "${jobs.length} Job(s) selected",
                            style: outfitBold(
                              fontSize: 10,
                              color: const Color(0xFF9333EA),
                            ),
                          ),
                        ],
                      ),
                      Text(
                        NumberFormat.currency(
                          locale: "en_GB",
                          symbol: "£",
                        ).format(totalAmount),
                        style: outfitTextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: theme.titleColor,
                        ).copyWith(letterSpacing: -0.5),
                      ),
                    ],
                  ),
                  24.height,
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Get.back(),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            side: BorderSide(
                              color: theme.dividerColor,
                              width: 2,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            "Cancel",
                            style: outfitBold(
                              fontSize: 14,
                              color: theme.subtitleColor,
                            ),
                          ),
                        ),
                      ),
                      12.width,
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            controller.showBulkPreview.value = false;
                            Get.back();
                            Future.delayed(
                              const Duration(milliseconds: 150),
                              () => controller.sendBulkInvoices(),
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF9333EA),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 8,
                            shadowColor: const Color(
                              0xFF9333EA,
                            ).withOpacity(0.2),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.send_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                              10.width,
                              Text(
                                "Send",
                                style: outfitBold(
                                  fontSize: 14,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class InvoicePreviewDialog extends StatelessWidget {
  final Map<String, dynamic> job;
  final List<Map<String, dynamic>> tasks;
  final CustomerJobGroup group;
  final Map<String, dynamic> tenantInfo;
  final InvoiceHubController controller;

  /// False when opened by the row's Send button.
  final bool fromPreview;

  const InvoicePreviewDialog({
    super.key,
    required this.job,
    required this.tasks,
    required this.group,
    required this.tenantInfo,
    required this.controller,
    required this.fromPreview,
  });

  double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  String _formatDate(dynamic timestamp) {
    if (timestamp == null) return "N/A";
    DateTime? date;
    if (timestamp is Timestamp) {
      date = timestamp.toDate();
    } else if (timestamp is DateTime) {
      date = timestamp;
    } else if (timestamp is int) {
      if (timestamp > 1000000000000) {
        date = DateTime.fromMillisecondsSinceEpoch(timestamp);
      } else {
        date = DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
      }
    } else if (timestamp is Map) {
      final seconds = timestamp['seconds'] ??
          timestamp['_seconds'] ??
          timestamp['secondsSinceEpoch'];
      if (seconds is int) {
        date = DateTime.fromMillisecondsSinceEpoch(seconds * 1000);
      } else if (seconds is num) {
        date = DateTime.fromMillisecondsSinceEpoch((seconds * 1000).toInt());
      }
    } else if (timestamp is String) {
      final trimmed = timestamp.trim();
      if (trimmed.isEmpty || trimmed.toLowerCase() == 'n/a') return "N/A";
      date = DateTime.tryParse(trimmed);
      if (date == null) {
        try {
          if (trimmed.contains('/')) {
            final parts = trimmed.split('/');
            if (parts.length == 3) {
              final p0 = int.tryParse(parts[0]);
              final p1 = int.tryParse(parts[1]);
              final p2 = int.tryParse(parts[2]);
              if (p0 != null && p1 != null && p2 != null) {
                if (parts[2].length == 4) {
                  date = DateTime(p2, p1, p0);
                } else if (parts[0].length == 4) {
                  date = DateTime(p0, p1, p2);
                }
              }
            }
          }
        } catch (_) {}
      }
    }

    if (date == null) return "N/A";
    return DateFormat('dd/MM/yyyy').format(date);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final Map<String, dynamic> snapshot = job['vatSnapshot'] ?? {};
    final Map<String, dynamic> tenantVat = tenantInfo['vatSettings'] ?? {};

    final bool tenantVatEnabled =
        tenantVat['enabled'] == true ||
        tenantVat['isVatRegistered'] == true ||
        tenantInfo['isVatRegistered'] == true;

    final bool vatEnabled =
        tenantVatEnabled &&
        (job['vatEnabled'] ??
            snapshot['enabled'] ??
            tenantVat['enabled'] ??
            false);
    final bool isVatExempt =
        job['customerVatExempt'] == true || job['vatExempt'] == true;
    final bool pricesIncludeVAT =
        job['pricesIncludeVAT'] ??
        snapshot['pricesIncludeVAT'] ??
        tenantVat['pricesIncludeVAT'] ??
        false;
    final double defaultVatRate = _toDouble(
      job['vatRate'] ??
          snapshot['defaultRate'] ??
          tenantVat['defaultRate'] ??
          20.0,
    );

    final List<Map<String, dynamic>> effectiveTasks = controller.getJobTasks(
      job,
      allFetchedTasks: tasks,
    );

    final List<Map<String, dynamic>> displayTasks =
        List<Map<String, dynamic>>.from(effectiveTasks);

    double calculatedSubtotal = 0;
    double calculatedVat = 0;

    if (effectiveTasks.isEmpty) {
      final double jobPrice = _toDouble(
        job['renderAmount'] ?? job['totalAmount'] ?? job['amount'],
      );
      if (vatEnabled && !isVatExempt) {
        if (pricesIncludeVAT) {
          final double net = jobPrice / (1 + defaultVatRate / 100);
          calculatedVat += (jobPrice - net);
          calculatedSubtotal += net;
        } else {
          calculatedVat += (jobPrice * defaultVatRate / 100);
          calculatedSubtotal += jobPrice;
        }
      } else {
        calculatedSubtotal += jobPrice;
      }
    } else {
      for (var task in effectiveTasks) {
        final double qty = _toDouble(task['qty'] ?? task['quantity'] ?? 1);
        final double price = _toDouble(task['price']);
        final double lineTotal = qty * price;
        final double taskRate = _toDouble(
          task['vatRate'] ?? task['vat'] ?? task['vat_rate'] ?? defaultVatRate,
        );

        if (vatEnabled && !isVatExempt) {
          if (pricesIncludeVAT) {
            final double net = lineTotal / (1 + taskRate / 100);
            calculatedVat += (lineTotal - net);
            calculatedSubtotal += net;
          } else {
            calculatedVat += (lineTotal * taskRate / 100);
            calculatedSubtotal += lineTotal;
          }
        } else {
          calculatedSubtotal += lineTotal;
        }
      }
    }

    final double subtotal = calculatedSubtotal;
    final double vatAmount = calculatedVat;
    double totalWithVat = subtotal + vatAmount;

    // --- APPLY DISCOUNT LOGIC ---
    final double discountVal = _toDouble(job['discountValue']);
    final String discountType = job['discountType'] == 'percent'
        ? 'percentage'
        : (job['discountType'] ?? 'fixed');

    double discountAmount = 0.0;
    if (discountVal > 0) {
      if (discountType == 'percentage') {
        discountAmount = totalWithVat * (discountVal / 100);
      } else {
        discountAmount = discountVal;
      }
      totalWithVat -= discountAmount;
    }
    // ----------------------------

    final String vatRateLabel = isVatExempt
        ? "Exempt"
        : "${defaultVatRate.toStringAsFixed(0)}%";
    final double amountPaid = _toDouble(job['paidAmount']);
    final double remainingAmount = (totalWithVat - amountPaid).clamp(
      0,
      double.infinity,
    );
    final bool invoiceSent = job['invoiceSent'] == true;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: theme.secondaryBg,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: theme.dividerColor)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Invoice Preview",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: theme.titleColor,
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: theme.subtitleColor),
                    onPressed: () => Get.back(),
                    constraints: const BoxConstraints(),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
            ),
            // Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Invoice Top
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Powered by DayDone",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: theme.subtitleColor,
                                ),
                              ),
                              const SizedBox(height: 12),
                              // if (tenantInfo['logoUrl'] != null) ...[
                              //   Image.network(
                              //     tenantInfo['logoUrl'],
                              //     height: 60,
                              //     fit: BoxFit.contain,
                              //   ),
                              //   const SizedBox(height: 12),
                              // ],
                              Text(
                                (tenantInfo['businessName'] ??
                                        "Your Company Inc.")
                                    .toUpperCase(),
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w400,
                                  color: theme.titleColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                tenantInfo['address'] ?? "123 Business Rd.",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: theme.MprimaryText,
                                ),
                              ),
                              if (tenantInfo['phone'] != null)
                                Text(
                                  "Phone: ${tenantInfo['phone']}",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.MprimaryText,
                                  ),
                                ),
                              if (tenantInfo['email'] != null)
                                Text(
                                  "Email: ${tenantInfo['email']}",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.MprimaryText,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text(
                              "INVOICE",
                              style: TextStyle(
                                fontSize: 28,
                                color: Color(0xFF4285F4),
                                letterSpacing: 1.2,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  "Invoice #:",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.subtitleColor,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  controller.resolveInvoiceNumber(job),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: theme.titleColor,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  "Date:",
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.subtitleColor,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _formatDate(
                                    job['scheduledAt'] ??
                                        job['scheduledDate'] ??
                                        job['createdAt'],
                                  ),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.MprimaryText,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),

                    // Middle Info Section
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Bill To:",
                          style: TextStyle(
                            fontSize: 16,
                            color: theme.titleColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          group.customerName,
                          style: TextStyle(
                            fontSize: 14,
                            color: theme.MprimaryText,
                          ),
                        ),
                        if (group.email.isNotEmpty)
                          Text(
                            group.email,
                            style: TextStyle(
                              fontSize: 14,
                              color: theme.MprimaryText,
                            ),
                          ),
                        if (group.phone.isNotEmpty)
                          Text(
                            group.phone,
                            style: TextStyle(
                              fontSize: 14,
                              color: theme.MprimaryText,
                            ),
                          ),
                        if (job['customerAddress'] != null)
                          Text(
                            job['customerAddress'],
                            style: TextStyle(
                              fontSize: 14,
                              color: theme.MprimaryText,
                            ),
                          ),
                        if (job['vatExempt'] == true)
                          const Text(
                            "(VAT Exempt)",
                            style: TextStyle(fontSize: 14, color: Colors.green),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Service Details:",
                          style: TextStyle(
                            fontSize: 16,
                            color: theme.titleColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          job['title'] ??
                              job['serviceType'] ??
                              job['service'] ??
                              job['id'] ??
                              "Service",
                          style: TextStyle(
                            fontSize: 14,
                            color: theme.MprimaryText,
                          ),
                        ),
                        Text(
                          "Scheduled Date: ${_formatDate(job['scheduledAt'] ?? job['scheduledDate'] ?? job['createdAt'])}",
                          style: TextStyle(
                            fontSize: 14,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),

                    // Tasks Table
                    Container(
                      color: const Color(0xFF4285F4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: const Row(
                        children: [
                          Expanded(
                            flex: 6,
                            child: Text(
                              "Item",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              "Qty",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              "Unit Price",
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              "Line Total",
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      children: [
                        if (displayTasks.isEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: theme.cardBg,
                              border: Border(
                                bottom: BorderSide(color: theme.dividerColor),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  flex: 6,
                                  child: Text(
                                    job['title'] ?? 'Fixed price service',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    "1",
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    NumberFormat.currency(
                                      symbol: "£",
                                    ).format(subtotal),
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                ),
                                Expanded(
                                  flex: 2,
                                  child: Text(
                                    NumberFormat.currency(
                                      symbol: "£",
                                    ).format(subtotal),
                                    textAlign: TextAlign.right,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: theme.titleColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ...() {
                          final List<Widget> rows = [];
                          for (var i = 0; i < displayTasks.length; i++) {
                            final task = displayTasks[i];

                            final qty = _toDouble(
                              task['qty'] ?? task['quantity'] ?? 1,
                            );
                            final unitPrice = _toDouble(task['price']);
                            final lineTotal = qty * unitPrice;
                            final category = (task['category'] ?? '')
                                .toString()
                                .trim();
                            final description = (task['description'] ?? '')
                                .toString()
                                .trim();

                            rows.add(
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: theme.cardBg,
                                  border: Border(
                                    bottom: BorderSide(
                                      color: theme.dividerColor,
                                    ),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      flex: 6,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Wrap(
                                            crossAxisAlignment:
                                                WrapCrossAlignment.center,
                                            spacing: 6,
                                            runSpacing: 4,
                                            children: [
                                              Text(
                                                task['name'] ??
                                                    task['title'] ??
                                                    'Item',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w500,
                                                  color: theme.MprimaryText,
                                                ),
                                              ),
                                              if (category.isNotEmpty)
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 6,
                                                        vertical: 2,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: theme.isDarkMode
                                                        ? const Color(
                                                            0xFF9333EA,
                                                          ).withOpacity(0.25)
                                                        : const Color(
                                                            0xFFF3E8FF,
                                                          ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          4,
                                                        ),
                                                    border: Border.all(
                                                      color: theme.isDarkMode
                                                          ? const Color(
                                                              0xFF9333EA,
                                                            ).withOpacity(0.5)
                                                          : const Color(
                                                              0xFFE9D5FF,
                                                            ),
                                                    ),
                                                  ),
                                                  child: Text(
                                                    category,
                                                    style: TextStyle(
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color: theme.isDarkMode
                                                          ? const Color(
                                                              0xFFD8B4FE,
                                                            )
                                                          : const Color(
                                                              0xFF7E22CE,
                                                            ),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          if (description.isNotEmpty) ...[
                                            const SizedBox(height: 3),
                                            Text(
                                              description,
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: theme.subtitleColor,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        qty.toStringAsFixed(0),
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: theme.MprimaryText,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        NumberFormat.currency(
                                          symbol: "£",
                                        ).format(unitPrice),
                                        textAlign: TextAlign.right,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: theme.MprimaryText,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 2,
                                      child: Text(
                                        NumberFormat.currency(
                                          symbol: "£",
                                        ).format(lineTotal),
                                        textAlign: TextAlign.right,
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: theme.titleColor,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }
                          return rows;
                        }(),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Payment Methods Accepted
                    Builder(
                      builder: (context) {
                        final dynamic raw = job['allowedPaymentMethods'];
                        final List<String> methods = (raw is List)
                            ? raw.map((e) => e.toString()).toList()
                            : [];
                        if (methods.isEmpty) return const SizedBox.shrink();

                        String paymentLabel(String m) {
                          switch (m) {
                            case 'cash':
                              return 'CASH';
                            case 'bank_transfer':
                              return 'BANK TRANSFER';
                            case 'online_payment':
                              return 'ONLINE PAYMENT';
                            default:
                              return m
                                  .split('_')
                                  .map(
                                    (w) => w.isEmpty
                                        ? w
                                        : w[0].toUpperCase() +
                                              w.substring(1).toUpperCase(),
                                  )
                                  .join(' ');
                          }
                        }

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'PAYMENT METHODS ACCEPTED:',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.5,
                                color: theme.titleColor,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: methods.map((m) {
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEBF3FF),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: const Color(
                                        0xFF4285F4,
                                      ).withOpacity(0.4),
                                      width: 0.8,
                                    ),
                                  ),
                                  child: Text(
                                    paymentLabel(m),
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF2563EB),
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 16),
                          ],
                        );
                      },
                    ),

                    // Financial Summary
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        SizedBox(
                          width: 250,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    "Subtotal:",
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.subtitleColor,
                                    ),
                                  ),
                                  Text(
                                    NumberFormat.currency(
                                      symbol: "£",
                                    ).format(subtotal),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.titleColor,
                                    ),
                                  ),
                                ],
                              ),
                              if (vatEnabled && !isVatExempt) ...[
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "VAT ($vatRateLabel):",
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: theme.subtitleColor,
                                      ),
                                    ),
                                    Text(
                                      NumberFormat.currency(
                                        symbol: "£",
                                      ).format(vatAmount),
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: theme.titleColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              if (discountAmount > 0) ...[
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "Discount (${discountType == 'percentage' ? '${discountVal.toStringAsFixed(0)}%' : 'Fixed'}):",
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: theme.subtitleColor,
                                      ),
                                    ),
                                    Text(
                                      "-${NumberFormat.currency(symbol: "£").format(discountAmount)}",
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.red,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                              Divider(height: 16, color: theme.dividerColor),
                              if (amountPaid > 0) ...[
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      "Amount Paid:",
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: theme.subtitleColor,
                                      ),
                                    ),
                                    Text(
                                      "-${NumberFormat.currency(symbol: "£").format(amountPaid)}",
                                      style: const TextStyle(
                                        fontSize: 12,
                                        color: Colors.green,
                                      ),
                                    ),
                                  ],
                                ),
                                Divider(height: 16, color: theme.dividerColor),
                              ],
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    "Balance Due (GBP):",
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF2563EB),
                                    ),
                                  ),
                                  Text(
                                    NumberFormat.currency(
                                      symbol: "£",
                                    ).format(remainingAmount),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF2563EB),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),

                    // Terms & Conditions Card
                    Builder(
                      builder: (context) {
                        String termsContent = '';
                        final rawJobTerms =
                            job['termsAndConditions'] ?? job['quoteTerms'];
                        if (rawJobTerms is String &&
                            rawJobTerms.trim().isNotEmpty) {
                          termsContent = rawJobTerms.trim();
                        } else {
                          final dynamic termsData =
                              tenantInfo['termsAndConditions'];
                          if (termsData is String &&
                              termsData.trim().isNotEmpty) {
                            termsContent = termsData.trim();
                          } else if (termsData is Map) {
                            final versions =
                                termsData['versions'] as List? ?? [];
                            final String? targetVersionId =
                                job['termsVersionId']?.toString() ??
                                termsData['currentVersionId']?.toString();
                            if (targetVersionId != null &&
                                targetVersionId.isNotEmpty) {
                              final version = versions.firstWhere(
                                (v) =>
                                    v is Map &&
                                    v['id']?.toString() == targetVersionId,
                                orElse: () => null,
                              );
                              if (version != null && version is Map) {
                                termsContent = (version['content'] ?? '')
                                    .toString();
                              }
                            }
                            if (termsContent.isEmpty && versions.isNotEmpty) {
                              final sortedVersions =
                                  List<dynamic>.from(versions)..sort((a, b) {
                                    final aTime =
                                        (a is Map && a['createdAt'] != null)
                                        ? (a['createdAt'] is Timestamp
                                              ? (a['createdAt'] as Timestamp)
                                                    .millisecondsSinceEpoch
                                              : 0)
                                        : 0;
                                    final bTime =
                                        (b is Map && b['createdAt'] != null)
                                        ? (b['createdAt'] is Timestamp
                                              ? (b['createdAt'] as Timestamp)
                                                    .millisecondsSinceEpoch
                                              : 0)
                                        : 0;
                                    return bTime.compareTo(aTime);
                                  });
                              if (sortedVersions.first is Map) {
                                termsContent =
                                    (sortedVersions.first['content'] ?? '')
                                        .toString();
                              }
                            }
                          }
                          if (termsContent.isEmpty &&
                              tenantInfo['quoteTerms'] != null) {
                            termsContent = tenantInfo['quoteTerms']
                                .toString()
                                .trim();
                          }
                        }

                        if (termsContent.isEmpty) {
                          termsContent =
                              "A standard Terms and Conditions agreement includes the following core content:Acceptable Use & User Guidelines: Defines permitted and prohibited behaviors, setting out exactly what a user can and cannot do on your platform.Intellectual Property: Protects your copyrights, trademarks, and trade secrets, clarifying that all platform content belongs to you.Limitation of Liability & Warranty Disclaimers: Disclaims responsibility for specific damages and limits the financial or legal responsibility of the business if something goes wrong.Account Termination: Explains the conditions under which the business can suspend or terminate user accounts for violating the guidelines.Governing Law: States which region's or country's laws will apply if a legal dispute arises.Payment & Refund Terms: Applicable if the website or app involves subscriptions, sales, or digital products.Changes to Terms: Reserves the business's right to update or modify the agreement at any time.";
                        }

                        return Container(
                          width: double.infinity,
                          margin: const EdgeInsets.only(top: 24),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: theme.isDarkMode
                                ? const Color(0xFF1E1E1E)
                                : Colors.white,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: theme.isDarkMode
                                  ? Colors.white12
                                  : const Color(0xFFE5E7EB),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.description_outlined,
                                    size: 18,
                                    color: theme.subtitleColor,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    "Terms & Conditions",
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                      color: theme.titleColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                termsContent,
                                style: TextStyle(
                                  fontSize: 12,
                                  height: 1.5,
                                  color: theme.isDarkMode
                                      ? Colors.white70
                                      : const Color(0xFF4B5563),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),

            // Footer Actions
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: theme.dividerColor)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: Obx(() {
                      final isDownloading =
                          controller.isGeneratingPdf.value &&
                          (controller.generatingPdfJobId.value == job['id'] ||
                              controller.generatingPdfJobId.value == 'bulk');
                      return OutlinedButton.icon(
                        onPressed: isDownloading
                            ? null
                            : () => controller.generatePDF(job),
                        icon: isDownloading
                            ? SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: theme.titleColor,
                                ),
                              )
                            : Icon(
                                Icons.file_download_outlined,
                                size: 18,
                                color: theme.titleColor,
                              ),
                        label: Text(
                          isDownloading ? "Downloading..." : "Print & Save PDF",
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: theme.titleColor,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: theme.isDarkMode
                              ? theme.cardBg
                              : Colors.white,
                          side: BorderSide(
                            color: theme.isDarkMode
                                ? Colors.white24
                                : const Color(0xFFD1D5DB),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Get.back();
                        controller.sendInvoice(
                          jobId: job['id'],
                          customerId: job['customerId'] ?? "",
                          customerName: group.customerName,
                          customerEmail: group.email,
                          customerPhone: group.phone,
                          jobTitle: job['title'] ?? "",
                          fromPreview: fromPreview,
                        );
                      },
                      icon: const Icon(
                        Icons.send_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF2563EB),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        elevation: 0,
                      ),
                      label: Text(
                        invoiceSent ? "Resend to Customer" : "Send to Customer",
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
