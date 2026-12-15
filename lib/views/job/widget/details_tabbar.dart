import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/interactive_tour_controller.dart';
import 'package:day_done/controller/owner/job/job_details_controller.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/views/job/widget/tab_view/audit_tab_view.dart';
import 'package:day_done/views/job/widget/tab_view/details_tab_view.dart';
import 'package:day_done/views/job/widget/tab_view/documents_tab_view.dart';
import 'package:day_done/views/job/widget/tab_view/expenses_tab_view.dart';
import 'package:day_done/views/job/widget/tab_view/job_notes_tab_view.dart';
import 'package:day_done/views/job/widget/tab_view/job_service_tab_view.dart';
import 'package:day_done/views/job/widget/tab_view/payment_tab_view.dart';
import 'package:day_done/views/job/widget/tab_view/photos_tab_view.dart';
import 'package:day_done/views/job/widget/tab_view/quote_tab_view.dart';
import 'package:day_done/views/job/widget/tab_view/recurring_jobs_tab_view.dart';
import 'package:day_done/views/job/widget/tab_view/report_tab_view.dart';
import 'package:day_done/views/job/widget/tab_view/todo_tab_view.dart';
import 'package:day_done/views/job/widget/tab_view/waste_management_tab_view.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class DetailsTabBar extends StatelessWidget {
  const DetailsTabBar({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<JobDetailsController>();
    final theme = ThemeConfig(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Obx(() {
          if (!controller.isSendingInvoice.value) {
            return const SizedBox.shrink();
          }
          final isSiteVisit = controller.jobData.value?.isSiteVisit == true;
          final bannerColor = isSiteVisit ? const Color(0xFF9333EA) : primary;
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: bannerColor.withValues(alpha: 0.10),
            child: Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: bannerColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Sending invoice to customer...',
                    style: AppStyle.tx14W4001111.copyWith(
                      color: bannerColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
        Obx(() {
          final isSiteVisit = controller.jobData.value?.isSiteVisit == true;
          final List<String> tabs;
          if (isSiteVisit) {
            tabs = [
              'Details',
              'Quote Prep',
              'To-Do',
              'Photos',
              'Site Visit Notes',
              'Documents',
            ];
          } else {
            tabs = ['Details'];
            if (controller.isRecurringInstance) {
              tabs.add('Recurring Jobs');
            }
            tabs.addAll([
              'Description',
              'Pricing',
              'Payment',
              'To-Do',
              'Report',
              'Photos',
              'Job Notes',
              'Documents',
            ]);
            if (controller.jobData.value?.requiresWasteManagement == true) {
              tabs.add('Waste Management');
            }
            tabs.add('Expenses');
            // Last and read-only: published Job Cards, never employees.
            final role = AppPreferences.getRole()?.toLowerCase();
            final job = controller.jobData.value;
            if ((role == 'owner' || role == 'manager') &&
                job != null &&
                !controller.isLegacyDraft) {
              tabs.add('Audit');
            }
          }

          if (!tabs.contains(controller.selectedTab.value)) {
            if (controller.selectedTab.value == 'Quote Prep' &&
                tabs.contains('Pricing')) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                controller.selectedTab.value = 'Pricing';
              });
            } else if (controller.selectedTab.value == 'Site Visit Notes' &&
                tabs.contains('Job Notes')) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                controller.selectedTab.value = 'Job Notes';
              });
            } else if (controller.selectedTab.value == 'Pricing' &&
                tabs.contains('Quote Prep')) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                controller.selectedTab.value = 'Quote Prep';
              });
            } else if (controller.selectedTab.value == 'Job Notes' &&
                tabs.contains('Site Visit Notes')) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                controller.selectedTab.value = 'Site Visit Notes';
              });
            } else if (tabs.isNotEmpty) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                controller.selectedTab.value = tabs.first;
              });
            }
          }

          return Container(
            color: theme.MprimaryBackground,
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: tabs.map((tab) {
                  final isSelected = controller.selectedTab.value == tab;
                  final job = controller.jobData.value;

                  String displayLabel = tab;
                  int count = 0;

                  if (tab == 'Photos') {
                    count =
                        controller.generalPhotos.length +
                        controller.beforePhotos.length +
                        controller.afterPhotos.length;
                  } else if (tab == 'Job Notes' || tab == 'Site Visit Notes') {
                    final hasNotes =
                        (job?.customerNotes ?? '')
                            .toString()
                            .trim()
                            .isNotEmpty ||
                        (job?.internalNotes ?? '')
                            .toString()
                            .trim()
                            .isNotEmpty ||
                        (job?.siteVisitNotes ?? '')
                            .toString()
                            .trim()
                            .isNotEmpty;
                    if (hasNotes) count = 1;
                  } else if (tab == 'Documents') {
                    count = controller.documents.length;
                  } else if (tab == 'Expenses') {
                    count = controller.expenses.length;
                  }

                  if (count > 0) {
                    if (tab == 'Job Notes' || tab == 'Site Visit Notes') {
                      displayLabel = '$tab •';
                    } else {
                      displayLabel = '$tab ($count)';
                    }
                  }

                  Key? tabKey;
                  if (Get.isRegistered<InteractiveTourController>()) {
                    if (tab == 'Pricing')
                      tabKey = InteractiveTourController.to.quoteTabKey;
                    if (tab == 'Details')
                      tabKey = InteractiveTourController.to.detailsTabKey;
                  }
                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        controller.selectedTab.value = tab;
                        if (Get.isRegistered<InteractiveTourController>() &&
                            InteractiveTourController.to.isActive.value) {
                          if (tab == 'Pricing' &&
                              InteractiveTourController.to.currentStep.value ==
                                  InteractiveTourStep.quoteTab) {
                            InteractiveTourController.to.advanceTo(
                              InteractiveTourStep.addLineItem,
                            );
                          } else if (tab == 'Details' &&
                              InteractiveTourController.to.currentStep.value ==
                                  InteractiveTourStep.detailsTab) {
                            InteractiveTourController.to.advanceTo(
                              InteractiveTourStep.ownerSelection,
                            );
                          }
                        }
                      },
                      child: Container(
                        key: tabKey,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? (isSiteVisit
                                    ? const Color(0xFF9333EA)
                                    : primary)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(20),
                          border: isSelected
                              ? null
                              : Border.all(color: theme.MstrokeColor),
                        ),
                        child: Text(
                          displayLabel,
                          style: AppStyle.tx14W4001111.copyWith(
                            fontWeight: isSelected
                                ? FontWeight.w500
                                : FontWeight.w400,
                            color: isSelected
                                ? Colors.white
                                : theme.MsecondaryText,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          );
        }),

        // ── Job Locked Banner ────────────────────────────────
        Obx(() {
          if (controller.isJobLocked) {
            return _Banner(
              theme: theme,
              icon: Icons.info_outline,
              title: 'Job Locked',
              message:
                  'This job is completed with full payment received and cannot be edited. Changes have been disabled to maintain financial records integrity. Options in the Payment tab may still be available.',
              color: theme.errorText,
              bg: theme.errorBg,
            );
          }
          return const SizedBox.shrink();
        }),

        // ── Legacy Draft Banner ────────────────────────
        Obx(() {
          if (controller.isLegacyDraft) {
            return _LegacyDraftBanner(
              theme: theme,
              onConvert: controller.convertLegacyDraft,
              isConverting: controller.isConverting.value,
            );
          }
          return const SizedBox.shrink();
        }),

        // ── Recurring Instance Banner ────────────────────────
        Obx(() {
          if (controller.isRecurringInstance) {
            final seriesId = controller.jobData.value?.seriesId ?? '';
            final idText = seriesId.isNotEmpty ? ' (ID: $seriesId)' : '';
            return _Banner(
              theme: theme,
              icon: Icons.info_outline,
              title: 'Recurring Job Instance',
              message:
                  'This job is part of a recurring series$idText. Changes to this instance will not affect other occurrences in the series. Use the Recurring Jobs tab to open another date.',
              bg: theme.isDarkMode
                  ? const Color(0xFF172554)
                  : const Color(0xFFEFF6FF),
              borderColor: theme.isDarkMode
                  ? const Color(0xFF1E3A8A)
                  : const Color(0xFFBFDBFE),
              iconBgColor: theme.isDarkMode
                  ? const Color(0xFF1E40AF)
                  : const Color(0xFFDBEAFE),
              iconColor: theme.isDarkMode
                  ? const Color(0xFF60A5FA)
                  : const Color(0xFF3B82F6),
              titleColor: theme.isDarkMode
                  ? const Color(0xFFDBEAFE)
                  : const Color(0xFF1E3A8A),
              color: theme.isDarkMode
                  ? const Color(0xFF93C5FD)
                  : const Color(0xFF1D4ED8),
            );
          }
          return const SizedBox.shrink();
        }),

        // ── Site Visit Mode Banner ────────────────────────
        Obx(() {
          final isSiteVisit = controller.jobData.value?.isSiteVisit == true;
          if (isSiteVisit) {
            return _SiteVisitModeBanner(theme: theme);
          }
          return const SizedBox.shrink();
        }),

        // Active tab content view
        Expanded(
          child: Obx(() {
            final activeTab = controller.selectedTab.value;
            switch (activeTab) {
              case 'Details':
                return const DetailsTabView();
              case 'Description':
                return const JobServiceTabView();
              case 'Quote Prep':
              case 'Pricing':
                return const QuoteTabView();
              case 'Payment':
              case 'Record Payment':
                return const PaymentTabView();
              case 'To-Do':
                return const TodoTabView();
              case 'Report':
                return const ReportTabView();
              case 'Photos':
                return PhotoTabView();
              case 'Site Visit Notes':
              case 'Job Notes':
                return const JobNotesTabView();
              case 'Documents':
                return const DocumentsTabView();
              case 'Recurring Jobs':
                return const RecurringJobsTabView();
              case 'Waste Management':
                return const WasteManagementTabView();
              case 'Expenses':
                return const ExpensesTabView();
              case 'Audit':
                final jobId = controller.jobData.value?.id;
                if (jobId == null) return const SizedBox.shrink();
                return AuditTabView(key: ValueKey(jobId), jobId: jobId);
              default:
                return _buildPlaceholderTab(activeTab, theme);
            }
          }),
        ),
      ],
    );
  }

  Widget _buildPlaceholderTab(String tabName, ThemeConfig theme) {
    String title = "$tabName Unavailable";
    String subtitle = "This tab is currently under development or empty.";

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(20),
      child: DottedBorder(
        options: RoundedRectDottedBorderOptions(
          color: theme.MstrokeColor,
          strokeWidth: 1,
          dashPattern: const [6, 4],
          radius: const Radius.circular(12),
          padding: EdgeInsets.zero,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 20),
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.description_outlined,
                  color: primary,
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: AppStyle.tx14W4001111.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: theme.MprimaryText,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                style: AppStyle.tx14W4001111.copyWith(
                  color: theme.MsecondaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Reusable info banner ─────────────────────────────────────────────────────
class _Banner extends StatelessWidget {
  final ThemeConfig theme;
  final IconData icon;
  final String title;
  final String message;
  final Color color;
  final Color bg;
  final Color? borderColor;
  final Color? iconBgColor;
  final Color? iconColor;
  final Color? titleColor;

  const _Banner({
    required this.theme,
    required this.icon,
    required this.title,
    required this.message,
    required this.color,
    required this.bg,
    this.borderColor,
    this.iconBgColor,
    this.iconColor,
    this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor ?? color.withValues(alpha: 0.3)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (iconBgColor != null)
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: iconBgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: iconColor ?? color, size: 16),
            )
          else
            Icon(icon, color: iconColor ?? color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: titleColor ?? color,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  message,
                  style: TextStyle(color: color, fontSize: 12, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LegacyDraftBanner extends StatelessWidget {
  final ThemeConfig theme;
  final VoidCallback onConvert;
  final bool isConverting;

  const _LegacyDraftBanner({
    required this.theme,
    required this.onConvert,
    required this.isConverting,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = theme.isDarkMode;
    final bg = isDark ? const Color(0xFF451A03) : const Color(0xFFFFFBEB);
    final borderColor = isDark
        ? const Color(0xFF78350F)
        : const Color(0xFFFDE68A);
    final iconBgColor = isDark
        ? const Color(0xFF78350F)
        : const Color(0xFFFEF3C7);
    final iconColor = isDark
        ? const Color(0xFFF59E0B)
        : const Color(0xFFD97706);
    final titleColor = isDark
        ? const Color(0xFFFEF3C7)
        : const Color(0xFF78350F);
    final messageColor = isDark
        ? const Color(0xFFFDE68A)
        : const Color(0xFF92400E);
    final listTextColor = isDark
        ? const Color(0xFFFCD34D)
        : const Color(0xFFB45309);
    final listBulletColor = isDark
        ? const Color(0xFFF59E0B)
        : const Color(0xFFF59E0B);
    final buttonBgColor = isDark
        ? const Color(0xFFD97706)
        : const Color(0xFFD97706);
    final buttonTextColor = Colors.white;

    const items = [
      "Customer",
      "Property / Address",
      "Job Reference",
      "Work Order Number",
      "Line Items",
      "Assigned Employees",
      "Schedule",
      "Recurring Settings",
      "Quote & Payment Settings",
      "Waste Management Settings",
      "Description",
      "Internal Notes",
      "Tags",
    ];

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: iconBgColor,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.warning_amber_rounded,
              color: iconColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Legacy Draft',
                  style: TextStyle(
                    color: titleColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'This draft was created in a previous workflow. Legacy drafts are read-only. Converting creates a modern Job Card where you can continue working.',
                  style: TextStyle(
                    color: messageColor,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 4),
                Theme(
                  data: Theme.of(
                    context,
                  ).copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    childrenPadding: const EdgeInsets.only(top: 8),
                    title: Text(
                      'The following will be preserved',
                      style: TextStyle(
                        color: messageColor,
                        fontWeight: FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                    children: [
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        children: items.map((item) {
                          return Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '•',
                                style: TextStyle(
                                  color: listBulletColor,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                item,
                                style: TextStyle(
                                  color: listTextColor,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                RichText(
                  text: TextSpan(
                    style: TextStyle(color: listTextColor, fontSize: 12),
                    children: const [
                      TextSpan(text: 'The converted Job Card will start in '),
                      TextSpan(
                        text: 'Created',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      TextSpan(text: ' status.'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: ElevatedButton(
                    onPressed: isConverting ? null : onConvert,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: buttonBgColor,
                      foregroundColor: buttonTextColor,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(
                        vertical: 12,
                        horizontal: 20,
                      ),
                    ),
                    child: isConverting
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Continue in New Job Card',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SiteVisitModeBanner extends StatefulWidget {
  final ThemeConfig theme;
  const _SiteVisitModeBanner({required this.theme});

  @override
  State<_SiteVisitModeBanner> createState() => _SiteVisitModeBannerState();
}

class _SiteVisitModeBannerState extends State<_SiteVisitModeBanner> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      child: InkWell(
        onTap: () {
          setState(() {
            _isExpanded = !_isExpanded;
          });
        },
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: theme.isDarkMode
                ? const Color(0xFF3B0764).withValues(alpha: 0.25)
                : const Color(0xFFFAF5FF),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: theme.isDarkMode
                  ? const Color(0xFF7E22CE)
                  : const Color(0xFFD8B4FE),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.info_outline,
                  color: Color(0xFF9333EA),
                  size: 18,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Site Visit mode',
                          style: TextStyle(
                            color: theme.isDarkMode
                                ? const Color(0xFFE9D5FF)
                                : const Color(0xFF581C87),
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              _isExpanded ? 'Read less' : 'Read more',
                              style: TextStyle(
                                color: theme.isDarkMode
                                    ? const Color(0xFFD8B4FE)
                                    : const Color(0xFF7E22CE),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 2),
                            Icon(
                              _isExpanded
                                  ? Icons.keyboard_arrow_up
                                  : Icons.keyboard_arrow_down,
                              size: 15,
                              color: theme.isDarkMode
                                  ? const Color(0xFFD8B4FE)
                                  : const Color(0xFF7E22CE),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'This card collects visit evidence (notes, photos, documents, checklists) and can hold a draft quote. The quote cannot be sent while this remains a Site Visit - use “Convert to Job Card” to unlock sending. No job reference or financial workflow is consumed until conversion.',
                      maxLines: _isExpanded ? null : 1,
                      overflow: _isExpanded
                          ? TextOverflow.visible
                          : TextOverflow.ellipsis,
                      style: TextStyle(
                        color: theme.isDarkMode
                            ? const Color(0xFFD8B4FE)
                            : const Color(0xFF6B21A8),
                        fontSize: 11.5,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
