import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../configure/color.dart';
import '../../../configure/frontfamily.dart';
import '../../../configure/theme_helper.dart';
import '../../../controller/owner/customer/customer_maintenance_controller.dart';
import '../../../model/maintenance_programme_model.dart';

String _maintenanceMessageLabel(
  dynamic source, {
  required bool fallbackToCustom,
}) {
  final rawSource = source?.toString().trim() ?? '';
  final normalizedSource = rawSource
      .toLowerCase()
      .replaceAll('_', ' ')
      .replaceAll('-', ' ');

  if (normalizedSource == 'custom') return 'custom';
  if (normalizedSource == 'template' || normalizedSource == 'saved template') {
    return 'saved template';
  }
  if (rawSource.isNotEmpty) return rawSource;
  return fallbackToCustom ? 'custom' : 'saved template';
}

class CustomerMaintenanceScreen extends GetView<CustomerMaintenanceController> {
  const CustomerMaintenanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final customer = controller.customer;

    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      body: SafeArea(
        child: Obx(() {
          if (controller.isLoading.value) {
            return const Center(child: CircularProgressIndicator());
          }

          return RefreshIndicator(
            onRefresh: () => controller.fetchProgrammes(showLoading: false),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ─── Back to customers button ─────────────────────────
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.arrow_back,
                          size: 18,
                          color: theme.MprimaryText,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Back to customers',
                          style: outfitMedium(
                            fontSize: 14,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // ─── Header Card (Customer Profile) ───────────────────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: theme.McardBackground,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: theme.MstrokeColor),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Wrench Icon in Blue rounded container
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: theme.isDarkMode
                                      ? const Color(
                                          0xFF1E3A8A,
                                        ).withValues(alpha: 0.35)
                                      : const Color(0xFFEFF6FF),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  Icons.build_rounded,
                                  size: 22,
                                  color: theme.isDarkMode
                                      ? const Color(0xFF60A5FA)
                                      : const Color(0xFF2563EB),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Maintenance',
                                      style: outfitMedium(
                                        fontSize: 13,
                                        color: theme.isDarkMode
                                            ? const Color(0xFF60A5FA)
                                            : const Color(0xFF2563EB),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      customer?.name ?? 'Customer',
                                      style: outfitBold(
                                        fontSize: 20,
                                        color: theme.MprimaryText,
                                      ),
                                    ),
                                    if ((customer?.location ?? '')
                                        .isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.location_on_outlined,
                                            size: 14,
                                            color: theme.MsecondaryText,
                                          ),
                                          const SizedBox(width: 4),
                                          Expanded(
                                            child: Text(
                                              customer!.location,
                                              style: outfitRegular(
                                                fontSize: 13,
                                                color: theme.MsecondaryText,
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          'All programmes',
                          style: outfitMedium(
                            fontSize: 13,
                            color: theme.isDarkMode
                                ? const Color(0xFF60A5FA)
                                : const Color(0xFF2563EB),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ─── Section Header ───────────────────────────────────
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Maintenance',
                              style: outfitBold(
                                fontSize: 18,
                                color: theme.MprimaryText,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Recurring service reminders for this customer.',
                              style: outfitRegular(
                                fontSize: 13,
                                color: theme.MsecondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      ElevatedButton.icon(
                        onPressed: () => _showAddProgrammeModal(context, theme),
                        icon: const Icon(
                          Icons.add,
                          size: 16,
                          color: Colors.white,
                        ),
                        label: Text(
                          'Add Maintenance Programme',
                          style: outfitMedium(
                            fontSize: 13,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF2563EB),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 0,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // ─── Programmes Content (Empty or List) ────────────────
                  if (controller.programmes.isEmpty)
                    _buildEmptyState(theme, context)
                  else
                    _buildProgrammesList(theme, context),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildEmptyState(ThemeConfig theme, BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 20),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.isDarkMode ? darkStrokeColor : const Color(0xFFE5E7EB),
          style: BorderStyle.solid,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: theme.isDarkMode
                  ? Colors.white.withValues(alpha: 0.05)
                  : const Color(0xFFF3F4F6),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.build_outlined,
              size: 26,
              color: theme.MsecondaryText,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'No maintenance programmes yet.',
            style: outfitBold(fontSize: 16, color: theme.MprimaryText),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            'Set up recurring service reminders for this customer.',
            style: outfitRegular(fontSize: 13, color: theme.MsecondaryText),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: () => _showAddProgrammeModal(context, theme),
            icon: const Icon(Icons.add, size: 16, color: Colors.white),
            label: Text(
              'Add Maintenance Programme',
              style: outfitMedium(fontSize: 13, color: Colors.white),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2563EB),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              elevation: 0,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgrammesList(ThemeConfig theme, BuildContext context) {
    return Obx(() {
      return ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: controller.programmes.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final programme = controller.programmes[index];
          return _buildProgrammeCard(theme, context, programme);
        },
      );
    });
  }

  Widget _buildProgrammeCard(
    ThemeConfig theme,
    BuildContext context,
    MaintenanceProgrammeModel programme,
  ) {
    return Obx(() {
      // Always read the fresh programme from the reactive list so that
      // skip/unskip and enable/disable changes trigger a rebuild.
      final fresh =
          controller.programmes.firstWhereOrNull((p) => p.id == programme.id) ??
          programme;
      final isExpanded = controller.isExpanded(fresh.id);
      final nextServiceDisplay = controller.getNextServiceText(fresh);
      final templateLabel = controller.getTemplateLabel(fresh);

      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.MstrokeColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Top Header Row ─────────────────────────────────────────
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          fresh.name,
                          style: outfitBold(
                            fontSize: 16,
                            color: theme.MprimaryText,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Status Badge (Active / Off)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: fresh.enabled
                              ? (theme.isDarkMode
                                    ? const Color(
                                        0xFF064E3B,
                                      ).withValues(alpha: 0.6)
                                    : const Color(0xFFDCFCE7))
                              : (theme.isDarkMode
                                    ? Colors.white.withValues(alpha: 0.08)
                                    : const Color(0xFFF3F4F6)),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          fresh.enabled ? 'Active' : 'Paused',
                          style: outfitMedium(
                            fontSize: 12,
                            color: fresh.enabled
                                ? (theme.isDarkMode
                                      ? const Color(0xFF6EE7B7)
                                      : const Color(0xFF15803D))
                                : (theme.isDarkMode
                                      ? Colors.white60
                                      : const Color(0xFF6B7280)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isExpanded) ...[
                  // 3-dots PopupMenuButton (Collapsed state only)
                  PopupMenuButton<String>(
                    icon: Icon(
                      Icons.more_vert,
                      size: 20,
                      color: theme.MsecondaryText,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    color: theme.McardBackground,
                    onSelected: (val) {
                      if (val == 'edit') {
                        _showAddProgrammeModal(
                          context,
                          theme,
                          programmeToEdit: fresh,
                        );
                      } else if (val == 'toggle') {
                        controller.toggleProgramme(fresh);
                      } else if (val == 'history') {
                        _showHistoryModal(context, theme, fresh);
                      } else if (val == 'delete') {
                        _confirmDelete(context, fresh.id);
                      }
                    },
                    itemBuilder: (ctx) => [
                      PopupMenuItem(
                        value: 'edit',
                        child: Text(
                          'Edit programme',
                          style: outfitRegular(
                            fontSize: 14,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'toggle',
                        child: Text(
                          fresh.enabled
                              ? 'Turn reminders off'
                              : 'Turn reminders on',
                          style: outfitRegular(
                            fontSize: 14,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'history',
                        child: Text(
                          'View history',
                          style: outfitRegular(
                            fontSize: 14,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text(
                          'Delete programme',
                          style: TextStyle(
                            color: Color(0xFFDC2626),
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                ],
                // Chevron Button (Inside rounded square border)
                GestureDetector(
                  onTap: () => controller.toggleExpand(fresh.id),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: theme.MstrokeColor),
                    ),
                    alignment: Alignment.center,
                    child: Icon(
                      isExpanded
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down,
                      size: 20,
                      color: theme.MsecondaryText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // ── NEXT SERVICE ───────────────────────────────────────────
            Text(
              'NEXT SERVICE',
              style: outfitBold(
                fontSize: 11,
                color: theme.MsecondaryText,
              ).copyWith(letterSpacing: 0.5),
            ),
            const SizedBox(height: 3),
            Text(
              nextServiceDisplay,
              style: outfitMedium(
                fontSize: 14,
                color: fresh.enabled &&
                        nextServiceDisplay !=
                            'No upcoming services for this programme.'
                    ? theme.MprimaryText
                    : theme.MsecondaryText,
              ),
            ),
            const SizedBox(height: 10),

            // ── Meta Icons Row ─────────────────────────────────────────
            Wrap(
              spacing: 16,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.notifications_none_outlined,
                      size: 15,
                      color: theme.MsecondaryText,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      fresh.intervalDisplay,
                      style: outfitRegular(
                        fontSize: 13,
                        color: theme.MsecondaryText,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Web: blue channel icon (mail for email/both, sms icon for sms-only)
                    Icon(
                      fresh.smsEnabled && !fresh.emailEnabled
                          ? Icons.message_outlined
                          : Icons.mail_outline,
                      size: 15,
                      color: const Color(0xFF2563EB),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      fresh.channelsDisplay,
                      style: outfitRegular(
                        fontSize: 13,
                        color: theme.MsecondaryText,
                      ),
                    ),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 15,
                      color: theme.MsecondaryText,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      fresh.leadTimeDisplay,
                      style: outfitRegular(
                        fontSize: 13,
                        color: theme.MsecondaryText,
                      ),
                    ),
                  ],
                ),
              ],
            ),

            // ── Template / Message source label (web: templateLabel row) ──
            const SizedBox(height: 4),
            Text(
              templateLabel,
              style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
            ),

            // ── Expanded State: Upcoming Services & Bottom Action Bar ──
            if (isExpanded) ...[
              const SizedBox(height: 20),
              Text(
                'Upcoming services',
                style: outfitBold(fontSize: 14, color: theme.MprimaryText),
              ),
              const SizedBox(height: 12),
              // Upcoming Service Items
              ...controller.getUpcomingServicesList(fresh, count: 3).map((
                occ,
              ) {
                final dateStr = controller.getOccurrenceDateStr(occ) ?? '';
                final status = (occ['lifecycleStatus'] ?? occ['status'] ?? 'pending').toString().toLowerCase();
                final isSkipped =
                    status == 'skipped' ||
                    (dateStr.isNotEmpty && fresh.isServiceSkipped(dateStr));
                final parsedDate = DateTime.tryParse(dateStr);
                final dateDisplay = parsedDate != null
                    ? DateFormat('d MMM yyyy').format(parsedDate)
                    : dateStr;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            dateDisplay,
                            style: outfitMedium(
                              fontSize: 13,
                              color: isSkipped
                                  ? theme.MsecondaryText
                                  : theme.MprimaryText,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isSkipped ? 'Skipped' : 'Scheduled',
                            style: outfitRegular(
                              fontSize: 12,
                              color: isSkipped
                                  ? Colors.orange
                                  : theme.MsecondaryText,
                            ),
                          ),
                        ],
                      ),
                      // Web behaviour: skipped dates show NO button in the
                      // card — only the orange "Skipped" label is shown.
                      // "Unskip" is available in the "View all upcoming" modal.
                      if (!isSkipped)
                        OutlinedButton(
                          onPressed: () =>
                              _confirmSkipService(context, fresh, dateStr),
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: theme.MstrokeColor),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: Text(
                            'Skip service',
                            style: outfitMedium(
                              fontSize: 12,
                              color: theme.MprimaryText,
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              }),
              GestureDetector(
                onTap: () => _showAllUpcomingModal(context, theme, fresh),
                behavior: HitTestBehavior.opaque,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    'View all upcoming',
                    style: outfitMedium(
                      fontSize: 13,
                      color: const Color(0xFF2563EB),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Divider(color: theme.MstrokeColor, height: 1, thickness: 1),
              const SizedBox(height: 14),

              // ── Bottom Action Bar ────────────────────────────────────
              Wrap(
                spacing: 20,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  // 1. Edit
                  GestureDetector(
                    onTap: () => _showAddProgrammeModal(
                      context,
                      theme,
                      programmeToEdit: fresh,
                    ),
                    behavior: HitTestBehavior.opaque,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.edit_outlined,
                          size: 15,
                          color: Color(0xFF2563EB),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Edit',
                          style: outfitMedium(
                            fontSize: 13,
                            color: const Color(0xFF2563EB),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 2. Turn reminders off / on
                  GestureDetector(
                    onTap: () => controller.toggleProgramme(fresh),
                    behavior: HitTestBehavior.opaque,
                    child: Text(
                      fresh.enabled
                          ? 'Turn reminders off'
                          : 'Turn reminders on',
                      style: outfitMedium(
                        fontSize: 13,
                        color: theme.MprimaryText,
                      ),
                    ),
                  ),

                  // 3. View history
                  GestureDetector(
                    onTap: () => _showHistoryModal(context, theme, fresh),
                    behavior: HitTestBehavior.opaque,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.history,
                          size: 16,
                          color: theme.MsecondaryText,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'View history',
                          style: outfitMedium(
                            fontSize: 13,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 4. Delete programme
                  GestureDetector(
                    onTap: () => _confirmDelete(context, fresh.id),
                    behavior: HitTestBehavior.opaque,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.delete_outline,
                          size: 16,
                          color: Color(0xFFDC2626),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Delete programme',
                          style: outfitMedium(
                            fontSize: 13,
                            color: const Color(0xFFDC2626),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      );
    });
  }

  Future<void> _confirmSkipService(
    BuildContext context,
    MaintenanceProgrammeModel programme,
    String dateStr,
  ) async {
    final theme = ThemeConfig(context);
    final isSkipped = programme.isServiceSkipped(dateStr);
    final actionLabel = isSkipped ? 'Unskip service' : 'Skip service';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: theme.McardBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: const BoxDecoration(
                    color: Color(0xFFEFF6FF),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.warning_amber_rounded,
                    color: Color(0xFF2563EB),
                    size: 27,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    isSkipped ? 'Unskip this service?' : 'Skip this service?',
                    style: outfitBold(fontSize: 20, color: theme.MprimaryText),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  icon: Icon(Icons.close, color: theme.MsecondaryText),
                  tooltip: 'Close',
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              isSkipped
                  ? 'This service will be restored and its reminder will be sent as scheduled.'
                  : 'This service will not send a reminder, but the maintenance programme will continue with the next scheduled service.',
              style: outfitRegular(
                fontSize: 16,
                color: theme.MsecondaryText,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      side: BorderSide(color: theme.MstrokeColor),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      'Cancel',
                      style: outfitMedium(
                        fontSize: 15,
                        color: theme.MprimaryText,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      actionLabel,
                      style: outfitMedium(fontSize: 15, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    if (confirmed == true && context.mounted) {
      await controller.toggleSkipService(programme, dateStr);
    }
  }

  void _showAllUpcomingModal(
    BuildContext context,
    ThemeConfig theme,
    MaintenanceProgrammeModel programme,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.75,
          ),
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Upcoming services',
                            style: outfitBold(
                              fontSize: 18,
                              color: theme.MprimaryText,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            programme.name,
                            style: outfitRegular(
                              fontSize: 13,
                              color: theme.MsecondaryText,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: theme.MsecondaryText),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Flexible(
                    child: Obx(() {
                      // find fresh programme from list
                      final fresh =
                          controller.programmes.firstWhereOrNull(
                            (p) => p.id == programme.id,
                          ) ??
                          programme;
                      final occurrences = controller.getUpcomingOccurrences(
                        fresh,
                        count: 12,
                      );

                      return ListView.separated(
                        shrinkWrap: true,
                        itemCount: occurrences.length,
                        separatorBuilder: (_, __) =>
                            Divider(color: theme.MstrokeColor, height: 16),
                        itemBuilder: (context, idx) {
                          final date = occurrences[idx];
                          final dateStr = DateFormat('yyyy-MM-dd').format(date);
                          final reminders = controller.programmeReminders[fresh.id];
                          final matchingRem = reminders?.firstWhereOrNull(
                            (r) => controller.getOccurrenceDateStr(r) == dateStr,
                          );
                          final remStatus = (matchingRem?['lifecycleStatus'] ??
                                  matchingRem?['status'] ??
                                  '')
                              .toString()
                              .toLowerCase();
                          final isSkipped =
                              fresh.isServiceSkipped(dateStr) ||
                              remStatus == 'skipped';
                          final display = DateFormat(
                            'd MMMM yyyy',
                          ).format(date);

                          return Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    display,
                                    style: outfitMedium(
                                      fontSize: 14,
                                      color: isSkipped
                                          ? theme.MsecondaryText
                                          : theme.MprimaryText,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    isSkipped ? 'Skipped' : 'Scheduled',
                                    style: outfitRegular(
                                      fontSize: 12,
                                      color: isSkipped
                                          ? Colors.orange
                                          : theme.MsecondaryText,
                                    ),
                                  ),
                                ],
                              ),
                              if (isSkipped)
                                OutlinedButton(
                                  onPressed: () => _confirmSkipService(
                                    context,
                                    fresh,
                                    dateStr,
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(color: Colors.orange),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: Text(
                                    'Unskip',
                                    style: outfitMedium(
                                      fontSize: 12,
                                      color: Colors.orange,
                                    ),
                                  ),
                                )
                              else
                                OutlinedButton(
                                  onPressed: () => _confirmSkipService(
                                    context,
                                    fresh,
                                    dateStr,
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    side: BorderSide(color: theme.MstrokeColor),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 8,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: Text(
                                    'Skip service',
                                    style: outfitMedium(
                                      fontSize: 12,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                ),
                            ],
                          );
                        },
                      );
                    }),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showHistoryModal(
    BuildContext context,
    ThemeConfig theme,
    MaintenanceProgrammeModel programme,
  ) {
    controller.fetchRemindersForProgramme(programme.id);
    final isWide = MediaQuery.of(context).size.width >= 768;

    if (isWide) {
      showDialog(
        context: context,
        builder: (ctx) => Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680, maxHeight: 72),
            child: _buildHistoryModalContent(
              ctx,
              theme,
              programme,
              isDialog: true,
            ),
          ),
        ),
      );
    } else {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) =>
            _buildHistoryModalContent(ctx, theme, programme, isDialog: false),
      );
    }
  }

  Widget _buildHistoryModalContent(
    BuildContext ctx,
    ThemeConfig theme,
    MaintenanceProgrammeModel initialProgramme, {
    required bool isDialog,
  }) {
    return Obx(() {
      final freshProgramme =
          controller.programmes.firstWhereOrNull(
            (p) => p.id == initialProgramme.id,
          ) ??
          initialProgramme;

      final reminders = controller.programmeReminders[freshProgramme.id];
      final bool hasReminders = reminders != null && reminders.isNotEmpty;

      final occurrences = controller.getAllOccurrencesForHistory(
        freshProgramme,
      );

      final int totalItemCount = hasReminders
          ? reminders.length
          : occurrences.length;

      DateTime? parseDate(dynamic v) {
        if (v == null) return null;
        if (v is Timestamp) return v.toDate();
        if (v is String) return DateTime.tryParse(v);
        return null;
      }

      return Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.85,
        ),
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: isDialog
              ? BorderRadius.circular(16)
              : const BorderRadius.vertical(top: Radius.circular(20)),
          boxShadow: isDialog
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.15),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ]
              : null,
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // ─── Header ──────────────────────────────────────────
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: const Color(0xFFDBEAFE),
                              ),
                            ),
                            child: const Icon(
                              Icons.history,
                              color: Color(0xFF2563EB),
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Maintenance history',
                                  style: outfitMedium(
                                    fontSize: 13,
                                    color: const Color(0xFF2563EB),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  freshProgramme.name,
                                  style: outfitBold(
                                    fontSize: 17,
                                    color: theme.MprimaryText,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        Icons.close,
                        color: theme.MsecondaryText,
                        size: 20,
                      ),
                      onPressed: () => Navigator.of(ctx).pop(),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // ─── Service History Summary (Matching Web) ───────────────────
                () {
                  int sentCount = 0;
                  int viewedCount = 0;
                  int bookingCount = 0;

                  if (hasReminders) {
                    for (var r in reminders) {
                      final st = (r['lifecycleStatus'] ?? '')
                          .toString()
                          .toLowerCase();
                      if (st == 'sent') sentCount++;
                      final v = r['view'];
                      if (v is Map && ((v['count'] ?? 0) as num) > 0)
                        viewedCount++;
                      final b = r['booking'];
                      if (b is Map &&
                          (b['submittedAt'] != null ||
                              b['enquiryId'] != null)) {
                        bookingCount++;
                      }
                    }
                  } else {
                    final now = DateTime.now();
                    final today = DateTime(now.year, now.month, now.day);
                    for (int i = 0; i < occurrences.length; i++) {
                      final sDate = occurrences[i];
                      final sndDate = _calculateSendDate(sDate, freshProgramme);
                      final sndDay = DateTime(
                        sndDate.year,
                        sndDate.month,
                        sndDate.day,
                      );
                      final isSkp = freshProgramme.isServiceSkipped(
                        DateFormat('yyyy-MM-dd').format(sDate),
                      );
                      final h = controller.getExecutionHistory(
                        freshProgramme,
                        serviceDate: sDate,
                        sendDate: sndDate,
                        cycleIndex: i,
                      );

                      final bool itemSent =
                          !isSkp &&
                          ((h != null &&
                                  (h['sent'] == true ||
                                      h['status'] == 'sent' ||
                                      h['status'] == 'delivered' ||
                                      h['status'] == 'completed' ||
                                      h['status'] == 'processed' ||
                                      h['delivered'] == true ||
                                      h['isSent'] == true)) ||
                              (sndDay.isBefore(today) ||
                                  sndDay.isAtSameMomentAs(today)));

                      if (itemSent) sentCount++;
                      if (h != null &&
                          (h['viewed'] == true ||
                              h['opened'] == true ||
                              h['isViewed'] == true)) {
                        viewedCount++;
                      }
                      if (h != null &&
                          (h['bookingRequested'] == true ||
                              h['booked'] == true ||
                              h['isBooked'] == true)) {
                        bookingCount++;
                      }
                    }
                  }

                  return Row(
                    children: [
                      Icon(
                        Icons.history,
                        size: 15,
                        color: theme.MsecondaryText,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Service history',
                        style: outfitBold(
                          fontSize: 13,
                          color: theme.MprimaryText,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '$totalItemCount cycles · $sentCount sent · $viewedCount viewed · $bookingCount bookings requested',
                          style: outfitRegular(
                            fontSize: 12,
                            color: theme.MsecondaryText,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  );
                }(),
                const SizedBox(height: 14),

                // ─── Occurrence Cycles List ─────────────────────────
                if (totalItemCount == 0)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 36),
                    alignment: Alignment.center,
                    child: Text(
                      'No scheduled maintenance history found.',
                      style: outfitRegular(
                        fontSize: 13,
                        color: theme.MsecondaryText,
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const BouncingScrollPhysics(),
                      itemCount: totalItemCount,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        DateTime serviceDate;
                        DateTime sendDate;
                        bool isSent = false;
                        bool isCancelled = false;
                        bool isSkipped = false;
                        String? cancelReason;
                        String? sentDateStr;
                        bool isViewed = false;
                        bool isBookingRequested = false;
                        String messageType = _maintenanceMessageLabel(
                          freshProgramme.rawData['messageSource'],
                          fallbackToCustom: freshProgramme.notes.isNotEmpty,
                        );
                        final List<String> channelBadges = [];

                        if (hasReminders) {
                          final rem = reminders[index];
                          serviceDate =
                              parseDate(rem['dueDate']) ?? DateTime.now();
                          sendDate =
                              parseDate(rem['sendAt']) ??
                              _calculateSendDate(serviceDate, freshProgramme);

                          final status = (rem['lifecycleStatus'] ?? '')
                              .toString()
                              .toLowerCase()
                              .trim();
                          isCancelled = status == 'cancelled';
                          isSent = status == 'sent';
                          isSkipped =
                              status == 'skipped' ||
                              freshProgramme.isServiceSkipped(
                                DateFormat('yyyy-MM-dd').format(serviceDate),
                              );
                          cancelReason =
                              rem['cancelReason']?.toString() ??
                              rem['cancelledReason']?.toString();

                          final v = rem['view'];
                          if (v is Map && ((v['count'] ?? 0) as num) > 0) {
                            isViewed = true;
                          }

                          final b = rem['booking'];
                          if (b is Map &&
                              (b['submittedAt'] != null ||
                                  b['enquiryId'] != null)) {
                            isBookingRequested = true;
                          }

                          messageType = _maintenanceMessageLabel(
                            rem['messageSource'] ??
                                freshProgramme.rawData['messageSource'],
                            fallbackToCustom: freshProgramme.notes.isNotEmpty,
                          );

                          // Channels from reminder document
                          final ch = rem['channels'];
                          if (ch is Map) {
                            final email = ch['email'];
                            final sms = ch['sms'];
                            final emailStatus = email is Map
                                ? (email['status'] ??
                                      (email['enabled'] == true
                                          ? 'pending'
                                          : 'skipped'))
                                : null;
                            final smsStatus = sms is Map
                                ? (sms['status'] ??
                                      (sms['enabled'] == true
                                          ? 'pending'
                                          : 'skipped'))
                                : null;

                            if (isSent) {
                              if (emailStatus == 'sent')
                                channelBadges.add('Email Sent');
                              else if (emailStatus == 'skipped')
                                channelBadges.add('Email Skipped');
                              if (smsStatus == 'sent')
                                channelBadges.add('SMS Sent');
                              else if (smsStatus == 'skipped')
                                channelBadges.add('SMS Skipped');
                            } else {
                              if (emailStatus == 'skipped' &&
                                  smsStatus == 'skipped') {
                                channelBadges.add('Email & SMS Skipped');
                              } else if (smsStatus == 'skipped') {
                                channelBadges.add('SMS Skipped');
                              } else if (emailStatus == 'skipped') {
                                channelBadges.add('Email Skipped');
                              }
                            }
                          } else {
                            if (!freshProgramme.smsEnabled &&
                                !freshProgramme.emailEnabled) {
                              channelBadges.add('Email & SMS Skipped');
                            } else if (!freshProgramme.smsEnabled) {
                              channelBadges.add('SMS Skipped');
                            } else if (!freshProgramme.emailEnabled) {
                              channelBadges.add('Email Skipped');
                            }
                          }
                        } else {
                          // Fallback to calculated occurrences
                          serviceDate = occurrences[index];
                          sendDate = _calculateSendDate(
                            serviceDate,
                            freshProgramme,
                          );
                          final dateKey = DateFormat(
                            'yyyy-MM-dd',
                          ).format(serviceDate);
                          isSkipped = freshProgramme.isServiceSkipped(dateKey);
                          final execHistory = controller.getExecutionHistory(
                            freshProgramme,
                            dateStr: dateKey,
                            serviceDate: serviceDate,
                            sendDate: sendDate,
                            cycleIndex: index,
                          );

                          final now = DateTime.now();
                          final today = DateTime(now.year, now.month, now.day);
                          final sendDay = DateTime(
                            sendDate.year,
                            sendDate.month,
                            sendDate.day,
                          );

                          isSent =
                              !isSkipped &&
                              ((execHistory != null &&
                                      (execHistory['sent'] == true ||
                                          execHistory['status'] == 'sent' ||
                                          execHistory['status'] ==
                                              'delivered' ||
                                          execHistory['status'] ==
                                              'completed' ||
                                          execHistory['status'] ==
                                              'processed' ||
                                          execHistory['delivered'] == true ||
                                          execHistory['isSent'] == true)) ||
                                  (sendDay.isBefore(today) ||
                                      sendDay.isAtSameMomentAs(today)));

                          sentDateStr = execHistory != null
                              ? (execHistory['sentAt'] ??
                                        execHistory['sentDate'])
                                    ?.toString()
                              : null;
                          isViewed =
                              execHistory != null &&
                              (execHistory['viewed'] == true ||
                                  execHistory['opened'] == true);
                          isBookingRequested =
                              execHistory != null &&
                              (execHistory['bookingRequested'] == true ||
                                  execHistory['booked'] == true);

                          if (isSent) {
                            if (freshProgramme.emailEnabled)
                              channelBadges.add('Email Sent');
                            else
                              channelBadges.add('Email Skipped');
                            if (freshProgramme.smsEnabled)
                              channelBadges.add('SMS Sent');
                            else
                              channelBadges.add('SMS Skipped');
                          } else {
                            if (!freshProgramme.smsEnabled &&
                                !freshProgramme.emailEnabled) {
                              channelBadges.add('Email & SMS Skipped');
                            } else if (!freshProgramme.smsEnabled) {
                              channelBadges.add('SMS Skipped');
                            } else if (!freshProgramme.emailEnabled) {
                              channelBadges.add('Email Skipped');
                            }
                          }
                        }

                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: theme.isDarkMode
                                ? Colors.white.withValues(alpha: 0.04)
                                : const Color(0xFFFFFFFF),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: theme.isDarkMode
                                  ? Colors.white.withValues(alpha: 0.08)
                                  : const Color(0xFFF3F4F6),
                            ),
                            boxShadow: theme.isDarkMode
                                ? null
                                : [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.02,
                                      ),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1),
                                    ),
                                  ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Top Row: Service date & Send date / status pill badge (Responsive layout to avoid truncation)
                              LayoutBuilder(
                                builder: (context, constraints) {
                                  final isCompact = constraints.maxWidth < 420;

                                  final badgeWidget = Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSent
                                          ? (theme.isDarkMode
                                                ? const Color(
                                                    0xFF064E3B,
                                                  ).withValues(alpha: 0.6)
                                                : const Color(0xFFDCFCE7))
                                          : isCancelled
                                          ? (theme.isDarkMode
                                                ? Colors.white.withValues(
                                                    alpha: 0.08,
                                                  )
                                                : const Color(0xFFF3F4F6))
                                          : isSkipped
                                          ? const Color(0xFFFEF3C7)
                                          : (theme.isDarkMode
                                                ? Colors.white.withValues(
                                                    alpha: 0.08,
                                                  )
                                                : const Color(0xFFF3F4F6)),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      isSent
                                          ? 'Sent'
                                          : isCancelled
                                          ? 'Cancelled'
                                          : isSkipped
                                          ? 'Skipped'
                                          : 'Not sent yet',
                                      style: outfitMedium(
                                        fontSize: 11,
                                        color: isSent
                                            ? (theme.isDarkMode
                                                  ? const Color(0xFF6EE7B7)
                                                  : const Color(0xFF15803D))
                                            : isCancelled
                                            ? (theme.isDarkMode
                                                  ? const Color(0xFF9CA3AF)
                                                  : const Color(0xFF6B7280))
                                            : isSkipped
                                            ? const Color(0xFFB45309)
                                            : (theme.isDarkMode
                                                  ? const Color(0xFFD1D5DB)
                                                  : const Color(0xFF4B5563)),
                                      ),
                                    ),
                                  );

                                  if (isCompact) {
                                    return Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                '${DateFormat('d MMM yyyy').format(serviceDate)} service',
                                                style: outfitBold(
                                                  fontSize: 14,
                                                  color: theme.MprimaryText,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Text(
                                                'Send date ${DateFormat('d MMM yyyy').format(sendDate)}',
                                                style: outfitRegular(
                                                  fontSize: 12,
                                                  color: theme.MsecondaryText,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        badgeWidget,
                                      ],
                                    );
                                  } else {
                                    return Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(
                                          '${DateFormat('d MMM yyyy').format(serviceDate)} service',
                                          style: outfitBold(
                                            fontSize: 14,
                                            color: theme.MprimaryText,
                                          ),
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              'Send date ${DateFormat('d MMM yyyy').format(sendDate)}',
                                              style: outfitRegular(
                                                fontSize: 12,
                                                color: theme.MsecondaryText,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            badgeWidget,
                                          ],
                                        ),
                                      ],
                                    );
                                  }
                                },
                              ),
                              const SizedBox(height: 12),
                              // Middle Row: Sent, Viewed, Booking requested with icons
                              Wrap(
                                spacing: 20,
                                runSpacing: 8,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.near_me_outlined,
                                        size: 15,
                                        color: theme.MsecondaryText,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Sent: ${isSent ? (sentDateStr ?? 'Yes') : (isCancelled ? 'No (cancelled)' : (isSkipped ? 'No (skipped)' : 'No (not sent yet)'))}',
                                        style: outfitRegular(
                                          fontSize: 12,
                                          color: theme.MsecondaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.visibility_outlined,
                                        size: 15,
                                        color: theme.MsecondaryText,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Viewed: ${isViewed ? 'Yes' : 'No'}',
                                        style: outfitRegular(
                                          fontSize: 12,
                                          color: theme.MsecondaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.person_outline,
                                        size: 15,
                                        color: theme.MsecondaryText,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        'Booking requested: ${isBookingRequested ? 'Yes' : 'No'}',
                                        style: outfitRegular(
                                          fontSize: 12,
                                          color: theme.MsecondaryText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              // Bottom Row: Message type, Channels & Cancel reason (Matching Web)
                              Wrap(
                                spacing: 16,
                                runSpacing: 6,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    'Message: $messageType',
                                    style: outfitRegular(
                                      fontSize: 12,
                                      color: theme.MsecondaryText,
                                    ),
                                  ),
                                  ...channelBadges.map(
                                    (b) => Text(
                                      b,
                                      style: outfitRegular(
                                        fontSize: 12,
                                        color: theme.MsecondaryText,
                                      ),
                                    ),
                                  ),
                                  if (isCancelled &&
                                      cancelReason != null &&
                                      cancelReason.isNotEmpty)
                                    Text(
                                      'Cancelled: $cancelReason',
                                      style: outfitRegular(
                                        fontSize: 12,
                                        color: theme.MsecondaryText,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    });
  }

  DateTime _calculateSendDate(
    DateTime serviceDate,
    MaintenanceProgrammeModel programme,
  ) {
    int daysBefore;
    if (programme.leadTimeUnit == 'weeks') {
      daysBefore = programme.leadTimeValue * 7;
    } else {
      daysBefore = programme.leadTimeValue;
    }
    if (daysBefore <= 0) daysBefore = 30;
    return serviceDate.subtract(Duration(days: daysBefore));
  }

  void _confirmDelete(BuildContext context, String id) {
    final theme = ThemeConfig(context);
    Get.dialog(
      AlertDialog(
        backgroundColor: theme.McardBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Delete Programme',
          style: outfitBold(fontSize: 18, color: theme.MprimaryText),
        ),
        content: Text(
          'Are you sure you want to remove this maintenance programme?',
          style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              'Cancel',
              style: outfitMedium(fontSize: 14, color: theme.MsecondaryText),
            ),
          ),
          TextButton(
            onPressed: () {
              Get.back();
              controller.deleteProgramme(id);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showAddProgrammeModal(
    BuildContext context,
    ThemeConfig theme, {
    MaintenanceProgrammeModel? programmeToEdit,
  }) {
    final isEditing = programmeToEdit != null;
    final nameController = TextEditingController(
      text: programmeToEdit?.name ?? '',
    );
    final customMessageController = TextEditingController(
      text: programmeToEdit?.notes ?? '',
    );
    final leadTimeController = TextEditingController(
      text: '${programmeToEdit?.leadTimeValue ?? 4}',
    );

    String messageSource =
        (programmeToEdit?.rawData['messageSource'] ??
        (programmeToEdit != null && programmeToEdit.notes.isNotEmpty
            ? 'custom'
            : 'template'));
    String? selectedTemplateId = programmeToEdit?.rawData['templateId'];
    DateTime? selectedStartDate = programmeToEdit?.dueDate;
    String repeatPreset = programmeToEdit?.repeatPreset ?? 'months-3';
    int customValue = 1;
    String customUnit = 'months';
    final raw = programmeToEdit?.rawData;
    if (raw != null &&
        raw['recurrence'] is Map &&
        raw['recurrence']['customInterval'] is Map) {
      customValue =
          (raw['recurrence']['customInterval']['value'] as num?)?.toInt() ?? 1;
      customUnit = (raw['recurrence']['customInterval']['unit'] ?? 'months')
          .toString()
          .toLowerCase()
          .trim();
    }
    String endCondition =
        (raw != null &&
            raw['recurrence'] is Map &&
            raw['recurrence']['endDate'] != null)
        ? 'date'
        : 'never';
    DateTime? selectedEndDate =
        (raw != null &&
            raw['recurrence'] is Map &&
            raw['recurrence']['endDate'] != null)
        ? DateTime.tryParse(raw['recurrence']['endDate'].toString())
        : null;
    String leadTimeUnit = programmeToEdit?.leadTimeUnit ?? 'weeks';
    bool emailEnabled = programmeToEdit?.emailEnabled ?? true;
    bool smsEnabled = programmeToEdit?.smsEnabled ?? false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final mediaQuery = MediaQuery.of(ctx);
            final bottomInset = mediaQuery.viewInsets.bottom;

            final isCustom = messageSource == 'custom';

            final leadVal = int.tryParse(leadTimeController.text.trim()) ?? 0;
            final daysBefore = leadTimeUnit == 'weeks' ? leadVal * 7 : leadVal;
            final DateTime? firstReminderDate = selectedStartDate?.subtract(
              Duration(days: daysBefore),
            );
            final bool isFirstReminderPast;
            if (firstReminderDate != null) {
              final now = DateTime.now();
              final today = DateTime(now.year, now.month, now.day);
              final reminderDay = DateTime(
                firstReminderDate.year,
                firstReminderDate.month,
                firstReminderDate.day,
              );
              isFirstReminderPast = reminderDay.isBefore(today);
            } else {
              isFirstReminderPast = false;
            }

            return Container(
              constraints: BoxConstraints(
                maxHeight: mediaQuery.size.height * 0.9,
              ),
              decoration: BoxDecoration(
                color: theme.McardBackground,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    20,
                    20,
                    bottomInset > 0 ? bottomInset + 16 : 24,
                  ),
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Header (Matching Web) ──────────────────────────
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: theme.isDarkMode
                                    ? const Color(
                                        0xFF1E3A8A,
                                      ).withValues(alpha: 0.35)
                                    : const Color(0xFFEFF6FF),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.build_rounded,
                                size: 20,
                                color: Color(0xFF2563EB),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isEditing
                                        ? 'Edit maintenance programme'
                                        : 'Add maintenance programme',
                                    style: outfitBold(
                                      fontSize: 17,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Set the reminder schedule and delivery details.',
                                    style: outfitRegular(
                                      fontSize: 12,
                                      color: theme.MsecondaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTap: () => Navigator.of(ctx).pop(),
                              behavior: HitTestBehavior.opaque,
                              child: Padding(
                                padding: const EdgeInsets.all(4),
                                child: Icon(
                                  Icons.close,
                                  size: 20,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // ── Field 1: Reminder name ─────────────────────────
                        Text(
                          'Reminder name',
                          style: outfitMedium(
                            fontSize: 13,
                            color: theme.MprimaryText,
                          ),
                        ),
                        const SizedBox(height: 6),
                        TextField(
                          controller: nameController,
                          style: TextStyle(
                            color: theme.MprimaryText,
                            fontSize: 14,
                          ),
                          decoration: InputDecoration(
                            hintText: 'e.g. Annual Alarm Service',
                            hintStyle: TextStyle(
                              color: theme.MsecondaryText.withValues(
                                alpha: 0.6,
                              ),
                              fontSize: 14,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: theme.MstrokeColor),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: theme.MstrokeColor),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(
                                color: theme.isDarkMode
                                    ? const Color(0xFF60A5FA)
                                    : const Color(0xFF2563EB),
                                width: 1.5,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'What the customer sees on their reminder page and in your notifications. This is separate from the saved template name.',
                          style: outfitRegular(
                            fontSize: 12,
                            color: theme.MsecondaryText,
                          ),
                        ),
                        const SizedBox(height: 18),

                        // ── Field 2: Reminder message ──────────────────────
                        Text(
                          'Reminder message',
                          style: outfitMedium(
                            fontSize: 13,
                            color: theme.MprimaryText,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () {
                                setModalState(() => messageSource = 'template');
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: messageSource == 'template'
                                      ? (theme.isDarkMode
                                            ? const Color(
                                                0xFF1E3A8A,
                                              ).withValues(alpha: 0.4)
                                            : const Color(0xFFEFF6FF))
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: messageSource == 'template'
                                        ? const Color(0xFF2563EB)
                                        : theme.MstrokeColor,
                                  ),
                                ),
                                child: Text(
                                  'Saved template',
                                  style: outfitMedium(
                                    fontSize: 13,
                                    color: messageSource == 'template'
                                        ? const Color(0xFF2563EB)
                                        : theme.MprimaryText,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () {
                                setModalState(() => messageSource = 'custom');
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: messageSource == 'custom'
                                      ? (theme.isDarkMode
                                            ? const Color(
                                                0xFF1E3A8A,
                                              ).withValues(alpha: 0.4)
                                            : const Color(0xFFEFF6FF))
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: messageSource == 'custom'
                                        ? const Color(0xFF2563EB)
                                        : theme.MstrokeColor,
                                  ),
                                ),
                                child: Text(
                                  'Custom message',
                                  style: outfitMedium(
                                    fontSize: 13,
                                    color: messageSource == 'custom'
                                        ? const Color(0xFF2563EB)
                                        : theme.MprimaryText,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),

                        if (!isCustom) ...[
                          // Saved template dropdown
                          Text(
                            'Saved template',
                            style: outfitMedium(
                              fontSize: 13,
                              color: theme.MprimaryText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            initialValue: selectedTemplateId,
                            dropdownColor: theme.McardBackground,
                            style: TextStyle(
                              color: theme.MprimaryText,
                              fontSize: 14,
                            ),
                            hint: Text(
                              'Select a message',
                              style: TextStyle(
                                color: theme.MsecondaryText,
                                fontSize: 14,
                              ),
                            ),
                            decoration: InputDecoration(
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                  color: theme.MstrokeColor,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                  color: theme.MstrokeColor,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                  color: theme.isDarkMode
                                      ? const Color(0xFF60A5FA)
                                      : const Color(0xFF2563EB),
                                  width: 1.5,
                                ),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                            ),
                            items: [
                              DropdownMenuItem<String>(
                                value: null,
                                child: Text(
                                  'Select a message',
                                  style: TextStyle(color: theme.MsecondaryText),
                                ),
                              ),
                              ...controller.templates.map((tpl) {
                                return DropdownMenuItem<String>(
                                  value: tpl['id'] as String?,
                                  child: Text(
                                    tpl['name'] as String? ?? 'Template',
                                    style: TextStyle(color: theme.MprimaryText),
                                  ),
                                );
                              }),
                            ],
                            onChanged: (val) {
                              setModalState(() => selectedTemplateId = val);
                            },
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'The wording is snapshotted per service cycle, so editing a template later will not rewrite reminders already scheduled.',
                            style: outfitRegular(
                              fontSize: 12,
                              color: theme.MsecondaryText,
                            ),
                          ),
                          const SizedBox(height: 4),
                          RichText(
                            text: TextSpan(
                              style: outfitRegular(
                                fontSize: 12,
                                color: theme.MsecondaryText,
                              ),
                              children: const [
                                TextSpan(text: 'Manage templates in '),
                                TextSpan(
                                  text: 'Settings.',
                                  style: TextStyle(
                                    color: Color(0xFF2563EB),
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          // Custom message field
                          Text(
                            'Message',
                            style: outfitMedium(
                              fontSize: 13,
                              color: theme.MprimaryText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: customMessageController,
                            maxLines: 4,
                            maxLength: 5000,
                            onChanged: (_) => setModalState(() {}),
                            style: TextStyle(
                              color: theme.MprimaryText,
                              fontSize: 14,
                            ),
                            decoration: InputDecoration(
                              hintText:
                                  'e.g. Your annual boiler service is due. Reply to this message or use the link to book.',
                              hintStyle: TextStyle(
                                color: theme.MsecondaryText.withValues(
                                  alpha: 0.6,
                                ),
                                fontSize: 14,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                  color: theme.MstrokeColor,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                  color: theme.MstrokeColor,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                  color: theme.isDarkMode
                                      ? const Color(0xFF60A5FA)
                                      : const Color(0xFF2563EB),
                                  width: 1.5,
                                ),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                            ),
                          ),
                          Text(
                            '${customMessageController.text.length}/5000 characters. Shown on the customer\'s secure reminder page. Email and SMS stay short and link to that page rather than repeating this text.',
                            style: outfitRegular(
                              fontSize: 12,
                              color: theme.MsecondaryText,
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),

                        // ── Field 3: First service due date ────────────────
                        Text(
                          'First service due date',
                          style: outfitMedium(
                            fontSize: 13,
                            color: theme.MprimaryText,
                          ),
                        ),
                        const SizedBox(height: 6),
                        GestureDetector(
                          onTap: () async {
                            final initial = selectedStartDate ?? DateTime.now();
                            final first = DateTime(2000);
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: initial.isBefore(first)
                                  ? first
                                  : initial,
                              firstDate: first,
                              lastDate: DateTime.now().add(
                                const Duration(days: 365 * 10),
                              ),
                            );
                            if (picked != null) {
                              setModalState(() => selectedStartDate = picked);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(color: theme.MstrokeColor),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.calendar_today_outlined,
                                      size: 16,
                                      color: theme.MsecondaryText,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      selectedStartDate != null
                                          ? DateFormat(
                                              'd MMMM yyyy',
                                            ).format(selectedStartDate!)
                                          : 'Select date',
                                      style: outfitRegular(
                                        fontSize: 14,
                                        color: selectedStartDate != null
                                            ? theme.MprimaryText
                                            : theme.MsecondaryText,
                                      ),
                                    ),
                                  ],
                                ),
                                Icon(
                                  Icons.keyboard_arrow_down,
                                  size: 18,
                                  color: theme.MsecondaryText,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 18),

                        // ── Field 4: Repeat ────────────────────────────────
                        Text(
                          'Repeat',
                          style: outfitMedium(
                            fontSize: 13,
                            color: theme.MprimaryText,
                          ),
                        ),
                        const SizedBox(height: 6),
                        DropdownButtonFormField<String>(
                          initialValue: repeatPreset,
                          dropdownColor: theme.McardBackground,
                          style: TextStyle(
                            color: theme.MprimaryText,
                            fontSize: 14,
                          ),
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: theme.MstrokeColor),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: theme.MstrokeColor),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(
                                color: theme.isDarkMode
                                    ? const Color(0xFF60A5FA)
                                    : const Color(0xFF2563EB),
                                width: 1.5,
                              ),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                          ),
                          items: const [
                            DropdownMenuItem(
                              value: 'months-3',
                              child: Text('Every 3 months'),
                            ),
                            DropdownMenuItem(
                              value: 'months-6',
                              child: Text('Every 6 months'),
                            ),
                            DropdownMenuItem(
                              value: 'months-12',
                              child: Text('Every 12 months'),
                            ),
                            DropdownMenuItem(
                              value: 'years-2',
                              child: Text('Every 2 years'),
                            ),
                            DropdownMenuItem(
                              value: 'custom',
                              child: Text('Custom'),
                            ),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setModalState(() => repeatPreset = val);
                            }
                          },
                        ),
                        if (repeatPreset == 'custom') ...[
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Repeat every',
                                      style: outfitMedium(
                                        fontSize: 12,
                                        color: theme.MsecondaryText,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    TextFormField(
                                      initialValue: '$customValue',
                                      keyboardType: TextInputType.number,
                                      style: TextStyle(
                                        color: theme.MprimaryText,
                                        fontSize: 14,
                                      ),
                                      decoration: InputDecoration(
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          borderSide: BorderSide(
                                            color: theme.MstrokeColor,
                                          ),
                                        ),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 10,
                                            ),
                                      ),
                                      onChanged: (val) {
                                        customValue = int.tryParse(val) ?? 1;
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Period',
                                      style: outfitMedium(
                                        fontSize: 12,
                                        color: theme.MsecondaryText,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    DropdownButtonFormField<String>(
                                      initialValue: customUnit,
                                      dropdownColor: theme.McardBackground,
                                      style: TextStyle(
                                        color: theme.MprimaryText,
                                        fontSize: 14,
                                      ),
                                      decoration: InputDecoration(
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          borderSide: BorderSide(
                                            color: theme.MstrokeColor,
                                          ),
                                        ),
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 10,
                                            ),
                                      ),
                                      items: const [
                                        DropdownMenuItem(
                                          value: 'days',
                                          child: Text('Days'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'weeks',
                                          child: Text('Weeks'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'months',
                                          child: Text('Months'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'years',
                                          child: Text('Years'),
                                        ),
                                      ],
                                      onChanged: (val) {
                                        if (val != null) {
                                          setModalState(() => customUnit = val);
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 18),

                        // ── Field 5: Reminder Ends ─────────────────────────
                        Text(
                          'Reminder Ends',
                          style: outfitMedium(
                            fontSize: 13,
                            color: theme.MprimaryText,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () {
                                setModalState(() => endCondition = 'never');
                              },
                              behavior: HitTestBehavior.opaque,
                              child: Row(
                                children: [
                                  Container(
                                    width: 18,
                                    height: 18,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: endCondition == 'never'
                                            ? const Color(0xFF2563EB)
                                            : theme.MstrokeColor,
                                        width: 2,
                                      ),
                                    ),
                                    child: endCondition == 'never'
                                        ? Center(
                                            child: Container(
                                              width: 8,
                                              height: 8,
                                              decoration: const BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: Color(0xFF2563EB),
                                              ),
                                            ),
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Never',
                                    style: outfitRegular(
                                      fontSize: 14,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 28),
                            GestureDetector(
                              onTap: () {
                                setModalState(() => endCondition = 'date');
                              },
                              behavior: HitTestBehavior.opaque,
                              child: Row(
                                children: [
                                  Container(
                                    width: 18,
                                    height: 18,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: endCondition == 'date'
                                            ? const Color(0xFF2563EB)
                                            : theme.MstrokeColor,
                                        width: 2,
                                      ),
                                    ),
                                    child: endCondition == 'date'
                                        ? Center(
                                            child: Container(
                                              width: 8,
                                              height: 8,
                                              decoration: const BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: Color(0xFF2563EB),
                                              ),
                                            ),
                                          )
                                        : null,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'On date',
                                    style: outfitRegular(
                                      fontSize: 14,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        if (endCondition == 'date') ...[
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: () async {
                              final picked = await showDatePicker(
                                context: context,
                                initialDate:
                                    selectedEndDate ??
                                    (selectedStartDate ?? DateTime.now()).add(
                                      const Duration(days: 365),
                                    ),
                                firstDate: selectedStartDate ?? DateTime.now(),
                                lastDate: DateTime.now().add(
                                  const Duration(days: 365 * 10),
                                ),
                              );
                              if (picked != null) {
                                setModalState(() => selectedEndDate = picked);
                              }
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(color: theme.MstrokeColor),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    selectedEndDate != null
                                        ? DateFormat(
                                            'd MMMM yyyy',
                                          ).format(selectedEndDate!)
                                        : 'Select end date',
                                    style: outfitRegular(
                                      fontSize: 14,
                                      color: selectedEndDate != null
                                          ? theme.MprimaryText
                                          : theme.MsecondaryText,
                                    ),
                                  ),
                                  Icon(
                                    Icons.calendar_today_outlined,
                                    size: 16,
                                    color: theme.MsecondaryText,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 18),

                        // ── Field 6: Send reminder ─────────────────────────
                        Text(
                          'Send reminder',
                          style: outfitMedium(
                            fontSize: 13,
                            color: theme.MprimaryText,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            SizedBox(
                              width: 80,
                              child: TextField(
                                controller: leadTimeController,
                                keyboardType: TextInputType.number,
                                onChanged: (_) {
                                  setModalState(() {});
                                },
                                style: TextStyle(
                                  color: theme.MprimaryText,
                                  fontSize: 14,
                                ),
                                decoration: InputDecoration(
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(
                                      color: theme.MstrokeColor,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(
                                      color: theme.MstrokeColor,
                                    ),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: leadTimeUnit,
                                dropdownColor: theme.McardBackground,
                                style: TextStyle(
                                  color: theme.MprimaryText,
                                  fontSize: 14,
                                ),
                                decoration: InputDecoration(
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(
                                      color: theme.MstrokeColor,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(10),
                                    borderSide: BorderSide(
                                      color: theme.MstrokeColor,
                                    ),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 12,
                                  ),
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 'weeks',
                                    child: Text('Weeks before service'),
                                  ),
                                  DropdownMenuItem(
                                    value: 'days',
                                    child: Text('Days before service'),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val != null) {
                                    setModalState(() => leadTimeUnit = val);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),

                        // ── Field 7: Send via ──────────────────────────────
                        Text(
                          'Send via',
                          style: outfitMedium(
                            fontSize: 13,
                            color: theme.MprimaryText,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            GestureDetector(
                              onTap: () {
                                setModalState(
                                  () => emailEnabled = !emailEnabled,
                                );
                              },
                              behavior: HitTestBehavior.opaque,
                              child: Row(
                                children: [
                                  Checkbox(
                                    value: emailEnabled,
                                    activeColor: const Color(0xFF2563EB),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    onChanged: (val) {
                                      setModalState(
                                        () => emailEnabled = val ?? false,
                                      );
                                    },
                                  ),
                                  Icon(
                                    Icons.email_outlined,
                                    size: 16,
                                    color: theme.MsecondaryText,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'Email',
                                    style: outfitRegular(
                                      fontSize: 14,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 24),
                            GestureDetector(
                              onTap: () {
                                setModalState(() => smsEnabled = !smsEnabled);
                              },
                              behavior: HitTestBehavior.opaque,
                              child: Row(
                                children: [
                                  Checkbox(
                                    value: smsEnabled,
                                    activeColor: const Color(0xFF2563EB),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    onChanged: (val) {
                                      setModalState(
                                        () => smsEnabled = val ?? false,
                                      );
                                    },
                                  ),
                                  Icon(
                                    Icons.chat_bubble_outline,
                                    size: 16,
                                    color: theme.MsecondaryText,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    'SMS',
                                    style: outfitRegular(
                                      fontSize: 14,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        // ── Past Reminder Date Warning (Matching Web) ──────
                        if (isFirstReminderPast &&
                            firstReminderDate != null) ...[
                          const SizedBox(height: 16),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: theme.isDarkMode
                                  ? const Color(
                                      0xFF78350F,
                                    ).withValues(alpha: 0.25)
                                  : const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: theme.isDarkMode
                                    ? const Color(
                                        0xFFB45309,
                                      ).withValues(alpha: 0.4)
                                    : const Color(0xFFFDE68A),
                              ),
                            ),
                            child: Text(
                              'The first reminder date (${DateFormat('d MMM yyyy').format(firstReminderDate)}) has already passed. It will be sent as soon as possible after you save.',
                              style: outfitRegular(
                                fontSize: 13,
                                color: theme.isDarkMode
                                    ? const Color(0xFFFDE68A)
                                    : const Color(0xFF92400E),
                                height: 1.4,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),

                        // ── Submit Button (Matching Web) ───────────────────
                        SizedBox(
                          width: double.infinity,
                          child: Obx(() {
                            return ElevatedButton(
                              onPressed: controller.isSaving.value
                                  ? null
                                  : () async {
                                      final name = nameController.text.trim();
                                      if (name.isEmpty) {
                                        Get.snackbar(
                                          'Error',
                                          'Please enter a reminder name',
                                        );
                                        return;
                                      }

                                      if (messageSource == 'custom' &&
                                          customMessageController.text
                                              .trim()
                                              .isEmpty) {
                                        Get.snackbar(
                                          'Error',
                                          'Please enter a custom message',
                                        );
                                        return;
                                      }

                                      if (messageSource == 'template' &&
                                          (selectedTemplateId == null ||
                                              selectedTemplateId!.isEmpty)) {
                                        if (controller.templates.isNotEmpty) {
                                          Get.snackbar(
                                            'Error',
                                            'Please select a template',
                                          );
                                          return;
                                        }
                                      }

                                      if (selectedStartDate == null) {
                                        Get.snackbar(
                                          'Error',
                                          'Please choose the first service due date',
                                        );
                                        return;
                                      }

                                      if (!emailEnabled && !smsEnabled) {
                                        Get.snackbar(
                                          'Error',
                                          'Please enable at least Email or SMS',
                                        );
                                        return;
                                      }

                                      final leadVal =
                                          int.tryParse(
                                            leadTimeController.text.trim(),
                                          ) ??
                                          4;

                                      final nav = Navigator.of(ctx);
                                      FocusScope.of(context).unfocus();

                                      final bool success;
                                      if (isEditing) {
                                        success = await controller
                                            .updateProgramme(
                                              id: programmeToEdit.id,
                                              reminderName: name,
                                              messageSource: messageSource,
                                              templateId: selectedTemplateId,
                                              customMessage:
                                                  customMessageController.text
                                                      .trim(),
                                              startDate: selectedStartDate!,
                                              repeatPreset: repeatPreset,
                                              customValue: customValue,
                                              customUnit: customUnit,
                                              endCondition: endCondition,
                                              endDate: selectedEndDate,
                                              leadTimeValue: leadVal,
                                              leadTimeUnit: leadTimeUnit,
                                              emailEnabled: emailEnabled,
                                              smsEnabled: smsEnabled,
                                            );
                                      } else {
                                        success = await controller
                                            .createProgramme(
                                              reminderName: name,
                                              messageSource: messageSource,
                                              templateId: selectedTemplateId,
                                              customMessage:
                                                  customMessageController.text
                                                      .trim(),
                                              startDate: selectedStartDate!,
                                              repeatPreset: repeatPreset,
                                              customValue: customValue,
                                              customUnit: customUnit,
                                              endCondition: endCondition,
                                              endDate: selectedEndDate,
                                              leadTimeValue: leadVal,
                                              leadTimeUnit: leadTimeUnit,
                                              emailEnabled: emailEnabled,
                                              smsEnabled: smsEnabled,
                                            );
                                      }

                                      if (success) {
                                        if (nav.canPop()) {
                                          nav.pop();
                                        } else if (ctx.mounted &&
                                            Navigator.of(ctx).canPop()) {
                                          Navigator.of(ctx).pop();
                                        } else if (context.mounted &&
                                            Navigator.of(context).canPop()) {
                                          Navigator.of(context).pop();
                                        } else {
                                          Get.back();
                                        }
                                      }
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF2563EB),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                elevation: 0,
                              ),
                              child: controller.isSaving.value
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      isEditing
                                          ? 'Save changes'
                                          : 'Create maintenance programme',
                                      style: outfitMedium(
                                        fontSize: 15,
                                        color: Colors.white,
                                      ),
                                    ),
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
