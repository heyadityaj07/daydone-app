import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/job_reporting_cards_controller.dart';
import 'package:day_done/routes/routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class JobReportingCardsScreen extends GetView<JobReportingCardsController> {
  const JobReportingCardsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final controller = Get.find<JobReportingCardsController>();

    return Scaffold(
      backgroundColor: theme.currentBgColor,
      appBar: AppBar(
        backgroundColor: theme.currentBgColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: theme.titleColor,
          ),
          onPressed: Get.back,
        ),
        title: Text(
          'Job Reporting Cards',
          style: outfitMedium(fontSize: 18, color: theme.titleColor),
        ),
        centerTitle: false,
        actions: [
          if (!controller.isEmployee)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Center(
                child: TextButton.icon(
                  onPressed: () {
                    Get.toNamed(Routes.jobReportingCardWizard);
                  },
                  icon: const Icon(Icons.add, size: 18, color: primary),
                  label: Text(
                    'New Card',
                    style: outfitMedium(fontSize: 13, color: primary),
                  ),
                  style: TextButton.styleFrom(
                    backgroundColor: primary.withValues(alpha: 0.08),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Obx(() {
        return Column(
          children: [
            // ── Stats Row ───────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      label: 'Total Cards',
                      value: controller.totalCards.toString(),
                      theme: theme,
                      color: primary,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      label: 'Drafts',
                      value: controller.draftCards.toString(),
                      theme: theme,
                      color: theme.bodyColor,
                    ),
                  ),
                ],
              ),
            ),

            // ── Search + Filters ─────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                children: [
                  Row(
                    children: [
                      // Search bar
                      Expanded(
                        child: Container(
                          height: 44,
                          decoration: BoxDecoration(
                            color: theme.cardBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: theme.dividerColor),
                          ),
                          child: TextField(
                            onChanged: controller.setSearch,
                            style: outfitRegular(
                              fontSize: 14,
                              color: theme.titleColor,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Search job ref, customer, engineer…',
                              hintStyle: outfitRegular(
                                fontSize: 13,
                                color: theme.bodyColor,
                              ),
                              prefixIcon: Icon(
                                Icons.search_rounded,
                                size: 20,
                                color: theme.bodyColor,
                              ),
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 12,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Filter toggle button
                      GestureDetector(
                        onTap: controller.toggleFilters,
                        child: Obx(() {
                          final active =
                              controller.showFilters.value ||
                              controller.hasActiveFilters;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            height: 44,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: active
                                  ? primary.withValues(alpha: 0.1)
                                  : theme.cardBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: active ? primary : theme.dividerColor,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.tune_rounded,
                                  size: 18,
                                  color: active ? primary : theme.bodyColor,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Filters',
                                  style: outfitMedium(
                                    fontSize: 13,
                                    color: active ? primary : theme.bodyColor,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ),
                    ],
                  ),

                  // Date filter panel
                  Obx(() {
                    if (!controller.showFilters.value) {
                      return const SizedBox.shrink();
                    }
                    return Container(
                      margin: const EdgeInsets.only(top: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: theme.cardBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.dividerColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: _DateFilterField(
                                  label: 'Created From',
                                  date: controller.filterFrom.value,
                                  theme: theme,
                                  onPick: controller.setFilterFrom,
                                  lastDate: controller.filterTo.value,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _DateFilterField(
                                  label: 'Created To',
                                  date: controller.filterTo.value,
                                  theme: theme,
                                  onPick: controller.setFilterTo,
                                  firstDate: controller.filterFrom.value,
                                ),
                              ),
                            ],
                          ),
                          if (controller.hasActiveFilters) ...[
                            const SizedBox(height: 10),
                            Align(
                              alignment: Alignment.centerRight,
                              child: GestureDetector(
                                onTap: controller.clearFilters,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.secondaryBg,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Clear filters',
                                    style: outfitMedium(
                                      fontSize: 12,
                                      color: theme.bodyColor,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // ── Content ──────────────────────────────────────────────────
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: theme.activeColor),
                        const SizedBox(height: 12),
                        Text(
                          'Loading cards…',
                          style: outfitRegular(
                            fontSize: 14,
                            color: theme.bodyColor,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final filtered = controller.filteredCards;

                if (filtered.isEmpty) {
                  return _buildEmptyState(theme, controller);
                }

                return LayoutBuilder(
                  builder: (context, constraints) {
                    if (constraints.maxWidth > 800) {
                      return _buildTableLayout(
                        filtered,
                        theme,
                        controller,
                        context,
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final card = filtered[index];
                        return _buildCardTile(card, theme, controller, context);
                      },
                    );
                  },
                );
              }),
            ),
          ],
        );
      }),
    );
  }

  Widget _buildCardTile(
    Map<String, dynamic> card,
    ThemeConfig theme,
    JobReportingCardsController controller,
    BuildContext context,
  ) {
    final isDraft = card['isDraft'] != false;
    final names = controller.engineerNames(card);
    final jobReference = controller.jobRef(card);
    final customerName = (card['customerName'] as String?)?.isNotEmpty == true
        ? card['customerName']
        : (card['formData'] as Map?)?['customerName'] ?? 'Unknown';
    final customerAddress =
        (card['customerAddress'] as String?)?.isNotEmpty == true
        ? card['customerAddress']
        : (card['formData'] as Map?)?['customerAddress'] ??
              'No address recorded';

    return Container(
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => controller.viewCard(card['id']),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Row 1: Job Ref + Draft badge + Actions ───────────────
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              jobReference,
                              style: outfitMedium(fontSize: 13, color: primary),
                            ),
                          ),
                          if (isDraft) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: theme.secondaryBg,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: theme.dividerColor),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.edit_outlined,
                                    size: 12,
                                    color: theme.bodyColor,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Draft',
                                    style: outfitMedium(
                                      fontSize: 11,
                                      color: theme.bodyColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    // Actions
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _ActionIconButton(
                          icon: Icons.visibility_outlined,
                          color: primary,
                          tooltip: 'View',
                          onTap: () => controller.viewCard(card['id']),
                        ),
                        if (!controller.isEmployee) ...[
                          const SizedBox(width: 4),
                          _ActionIconButton(
                            icon: Icons.edit_outlined,
                            color: const Color(0xFF16A34A),
                            tooltip: 'Edit',
                            onTap: () => Get.toNamed(
                              Routes.createJobReportingCard,
                              arguments: {'editCardId': card['id']},
                            ),
                          ),
                          const SizedBox(width: 4),
                          _ActionIconButton(
                            icon: Icons.delete_outline_rounded,
                            color: const Color(0xFFDC2626),
                            tooltip: 'Delete',
                            onTap: () => _showDeleteDialog(
                              context,
                              card['id'],
                              controller,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 10),
                Divider(height: 1, color: theme.dividerColor),
                const SizedBox(height: 10),

                // ── Row 2: Customer info ─────────────────────────────────
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.person_outline_rounded,
                      size: 16,
                      color: theme.bodyColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            customerName,
                            style: outfitMedium(
                              fontSize: 13,
                              color: theme.titleColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            customerAddress,
                            style: outfitRegular(
                              fontSize: 12,
                              color: theme.bodyColor,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                if (names.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  // ── Row 3: Engineer names ──────────────────────────────
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.engineering_outlined,
                        size: 16,
                        color: theme.bodyColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            ...names
                                .take(2)
                                .map(
                                  (n) => Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: theme.secondaryBg,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: theme.dividerColor,
                                      ),
                                    ),
                                    child: Text(
                                      n,
                                      style: outfitMedium(
                                        fontSize: 11,
                                        color: theme.titleColor,
                                      ),
                                    ),
                                  ),
                                ),
                            if (names.length > 2)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: primary.withValues(alpha: 0.08),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '+${names.length - 2} more',
                                  style: outfitMedium(
                                    fontSize: 11,
                                    color: primary,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],

                const SizedBox(height: 8),
                // ── Row 4: Date ──────────────────────────────────────────
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 14,
                      color: theme.bodyColor,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      controller.formatDate(card['createdAt']),
                      style: outfitRegular(
                        fontSize: 12,
                        color: theme.bodyColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTableLayout(
    List<dynamic> filtered,
    ThemeConfig theme,
    JobReportingCardsController controller,
    BuildContext context,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: theme.dividerColor)),
            ),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Text(
                    'Job Ref',
                    style: outfitMedium(fontSize: 12, color: theme.bodyColor),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    'Customer',
                    style: outfitMedium(fontSize: 12, color: theme.bodyColor),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Text(
                    'Engineer assigned',
                    style: outfitMedium(fontSize: 12, color: theme.bodyColor),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    'Created At',
                    style: outfitMedium(fontSize: 12, color: theme.bodyColor),
                  ),
                ),
                SizedBox(
                  width: 100,
                  child: Text(
                    'Actions',
                    style: outfitMedium(fontSize: 12, color: theme.bodyColor),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
          ),
          // Rows
          Expanded(
            child: ListView.separated(
              itemCount: filtered.length,
              separatorBuilder: (_, __) =>
                  Divider(height: 1, color: theme.dividerColor),
              itemBuilder: (context, index) {
                final card = filtered[index];
                return _buildTableRow(card, theme, controller, context);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTableRow(
    Map<String, dynamic> card,
    ThemeConfig theme,
    JobReportingCardsController controller,
    BuildContext context,
  ) {
    final isDraft = card['isDraft'] != false;
    final names = controller.engineerNames(card);
    final jobReference = controller.jobRef(card);
    final customerName = (card['customerName'] as String?)?.isNotEmpty == true
        ? card['customerName']
        : (card['formData'] as Map?)?['customerName'] ?? 'Unknown';
    final customerAddress =
        (card['customerAddress'] as String?)?.isNotEmpty == true
        ? card['customerAddress']
        : (card['formData'] as Map?)?['customerAddress'] ??
              'No address recorded';

    final engineerText = names.isNotEmpty ? names.join(', ') : 'Unknown';

    return InkWell(
      onTap: () => controller.viewCard(card['id']),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Job Ref
            Expanded(
              flex: 2,
              child: Row(
                children: [
                  Text(
                    jobReference,
                    style: outfitMedium(fontSize: 13, color: theme.titleColor),
                  ),
                  if (isDraft) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: theme.secondaryBg,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.edit_outlined,
                            size: 10,
                            color: theme.bodyColor,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Draft',
                            style: outfitMedium(
                              fontSize: 10,
                              color: theme.bodyColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            // Customer
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    customerName,
                    style: outfitMedium(fontSize: 13, color: theme.titleColor),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    customerAddress,
                    style: outfitRegular(fontSize: 12, color: theme.bodyColor),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            // Engineer
            Expanded(
              flex: 3,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: theme.secondaryBg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    engineerText,
                    style: outfitMedium(fontSize: 12, color: theme.bodyColor),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
            // Created At
            Expanded(
              flex: 2,
              child: Text(
                controller.formatDate(card['createdAt']),
                style: outfitMedium(fontSize: 13, color: theme.titleColor),
              ),
            ),
            // Actions
            SizedBox(
              width: 100,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  _ActionIconButton(
                    icon: Icons.visibility_outlined,
                    color: theme.bodyColor,
                    tooltip: 'View',
                    onTap: () => controller.viewCard(card['id']),
                  ),
                  if (!controller.isEmployee) ...[
                    const SizedBox(width: 4),
                    _ActionIconButton(
                      icon: Icons.edit_outlined,
                      color: theme.bodyColor,
                      tooltip: 'Edit',
                      onTap: () => Get.toNamed(
                        Routes.createJobReportingCard,
                        arguments: {'editCardId': card['id']},
                      ),
                    ),
                    const SizedBox(width: 4),
                    _ActionIconButton(
                      icon: Icons.delete_outline_rounded,
                      color: theme.bodyColor,
                      tooltip: 'Delete',
                      onTap: () =>
                          _showDeleteDialog(context, card['id'], controller),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteDialog(
    BuildContext context,
    String cardId,
    JobReportingCardsController controller,
  ) {
    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: Color(0xFFFEE2E2),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      color: Color(0xFFDC2626),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Delete Card',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF111827),
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'This action cannot be undone.',
                          style: TextStyle(
                            fontSize: 13,
                            color: Color(0xFF6B7280),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFF3F4F6)),
                ),
                child: const Text(
                  'Are you sure you want to delete this job reporting card?',
                  style: TextStyle(fontSize: 13, color: Color(0xFF374151)),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: Get.back,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFFD1D5DB)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        alignment: Alignment.center,
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            color: Color(0xFF374151),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Obx(() {
                      final deleting = controller.isDeleting.value;
                      return InkWell(
                        onTap: deleting
                            ? null
                            : () async {
                                await controller.deleteCard(cardId);
                                Get.back();
                              },
                        borderRadius: BorderRadius.circular(8),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: deleting
                                ? const Color(0xFFDC2626).withValues(alpha: 0.6)
                                : const Color(0xFFDC2626),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: deleting
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text(
                                  'Delete',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(
    ThemeConfig theme,
    JobReportingCardsController controller,
  ) {
    final hasFilters =
        controller.searchQuery.value.isNotEmpty || controller.hasActiveFilters;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.assignment_outlined,
              size: 64,
              color: theme.bodyColor.withValues(alpha: 0.3),
            ),
            const SizedBox(height: 16),
            Text(
              'No Job Reporting Cards',
              style: outfitMedium(fontSize: 16, color: theme.titleColor),
            ),
            const SizedBox(height: 8),
            Text(
              hasFilters
                  ? 'Try adjusting your search or filters'
                  : controller.isEmployee
                  ? 'No cards have been assigned to you yet'
                  : 'Create your first Job Reporting Card to get started',
              style: outfitRegular(fontSize: 13, color: theme.bodyColor),
              textAlign: TextAlign.center,
            ),
            if (hasFilters) ...[
              const SizedBox(height: 20),
              GestureDetector(
                onTap: controller.clearFilters,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'Clear Filters',
                    style: outfitMedium(fontSize: 13, color: primary),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Stat card widget ──────────────────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final String label;
  final String value;
  final ThemeConfig theme;
  final Color color;

  const _StatCard({
    required this.label,
    required this.value,
    required this.theme,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: outfitRegular(fontSize: 12, color: theme.bodyColor),
          ),
          const SizedBox(height: 6),
          Text(value, style: outfitBold(fontSize: 26, color: color)),
        ],
      ),
    );
  }
}

// ── Action icon button ────────────────────────────────────────────────────────
class _ActionIconButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String tooltip;
  final VoidCallback onTap;

  const _ActionIconButton({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }
}

// ── Date filter field ─────────────────────────────────────────────────────────
class _DateFilterField extends StatelessWidget {
  final String label;
  final DateTime? date;
  final ThemeConfig theme;
  final ValueChanged<DateTime?> onPick;
  final DateTime? firstDate;
  final DateTime? lastDate;

  const _DateFilterField({
    required this.label,
    required this.date,
    required this.theme,
    required this.onPick,
    this.firstDate,
    this.lastDate,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: outfitMedium(fontSize: 11, color: theme.bodyColor)),
        const SizedBox(height: 4),
        GestureDetector(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: date ?? DateTime.now(),
              firstDate: firstDate ?? DateTime(2020),
              lastDate: lastDate ?? DateTime(2100),
              builder: (context, child) => Theme(
                data: Theme.of(context).copyWith(
                  colorScheme: const ColorScheme.light(primary: primary),
                ),
                child: child!,
              ),
            );
            if (picked != null) onPick(picked);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: theme.secondaryBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: date != null ? primary : theme.dividerColor,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today_outlined,
                  size: 14,
                  color: date != null ? primary : theme.bodyColor,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    date != null
                        ? DateFormat('dd MMM yyyy').format(date!)
                        : 'Select date',
                    style: outfitMedium(
                      fontSize: 12,
                      color: date != null ? theme.titleColor : theme.bodyColor,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (date != null)
                  GestureDetector(
                    onTap: () => onPick(null),
                    child: Icon(
                      Icons.close_rounded,
                      size: 14,
                      color: theme.bodyColor,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
