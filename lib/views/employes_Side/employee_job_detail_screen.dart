import 'package:day_done/model/schedule_clash.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/employees_side/emp_nav_controller.dart';
import 'package:day_done/controller/employees_side/employee_job_detail_controller.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/views/employes_Side/employee_job_notes_tab.dart';
import 'package:day_done/views/job/widget/tab_view/manage_categories_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class EmployeeJobDetailScreen extends StatefulWidget {
  const EmployeeJobDetailScreen({super.key});

  @override
  State<EmployeeJobDetailScreen> createState() =>
      _EmployeeJobDetailScreenState();
}

class _EmployeeJobDetailScreenState extends State<EmployeeJobDetailScreen> {
  late final EmployeeJobDetailController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = Get.find<EmployeeJobDetailController>();
  }

  Color _statusColor(String status, bool isOverdue) {
    if (isOverdue) return Colors.red;
    switch (status.toLowerCase()) {
      case 'completed':
      case 'completed_payment':
        return Colors.green;
      case 'in_progress':
      case 'in progress':
        return Colors.orange;
      case 'scheduled':
      case 'confirmed':
        return primaryTheme;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      body: Obx(() {
        final job = _ctrl.jobData.value;

        if (_ctrl.isLoading.value && job == null) {
          return Scaffold(
            backgroundColor: theme.MprimaryBackground,
            appBar: AppBar(
              backgroundColor: theme.MprimaryBackground,
              elevation: 0,
              leading: IconButton(
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: theme.MprimaryText,
                ),
                onPressed: () => Get.back(),
              ),
              title: Text(
                'Job Details',
                style: outfitMedium(fontSize: 18, color: theme.MprimaryText),
              ),
            ),
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        if (job == null) {
          return Scaffold(
            backgroundColor: theme.MprimaryBackground,
            appBar: AppBar(
              backgroundColor: theme.MprimaryBackground,
              elevation: 0,
              leading: IconButton(
                icon: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: theme.MprimaryText,
                ),
                onPressed: () => Get.back(),
              ),
              title: Text(
                'Job Details',
                style: outfitMedium(fontSize: 18, color: theme.MprimaryText),
              ),
            ),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.work_off_outlined,
                    size: 56,
                    color: theme.MsecondaryText,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Job not found',
                    style: outfitMedium(
                      fontSize: 16,
                      color: theme.MsecondaryText,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextButton.icon(
                    onPressed: () => Get.back(),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Go Back'),
                  ),
                ],
              ),
            ),
          );
        }

        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final isOverdue =
            job.scheduledAt != null &&
            job.scheduledAt!.isBefore(today) &&
            ![
              'completed',
              'completed_payment',
              'cancelled',
              'skipped',
            ].contains(job.status.toLowerCase());
        final statusColor = _statusColor(job.status, isOverdue);

        return Column(
          children: [
            // ── Header ────────────────────────────────────────────────
            _buildHeader(context, job, statusColor, theme),

            Expanded(
              child: _EmployeeJobTabs(
                key: ValueKey(job.isSiteVisit),
                job: job,
                ctrl: _ctrl,
                theme: theme,
              ),
            ),
          ],
        );
      }),
    );
  }

  // ── AppBar ──────────────────────────────────────────────────────────────────
  Widget _buildHeader(
    BuildContext context,
    HomeJobModel job,
    Color statusColor,
    ThemeConfig theme,
  ) {
    final isSiteVisit = job.isSiteVisit;
    final typeColor = isSiteVisit ? const Color(0xFF9333EA) : primary;
    final typeBackground = isSiteVisit
        ? (theme.isDarkMode ? const Color(0xFF581C87) : const Color(0xFFF3E8FF))
        : (theme.isDarkMode
              ? const Color(0xFF1E3A8A)
              : primary.withValues(alpha: 0.1));
    final typeBorder = isSiteVisit
        ? (theme.isDarkMode ? const Color(0xFF8B5CF6) : const Color(0xFFD8B4FE))
        : (theme.isDarkMode
              ? const Color(0xFF3B82F6)
              : primary.withValues(alpha: 0.25));
    final typeTextColor = isSiteVisit
        ? (theme.isDarkMode ? const Color(0xFFE9D5FF) : typeColor)
        : (theme.isDarkMode ? const Color(0xFF93C5FD) : typeColor);

    return SafeArea(
      bottom: false,
      child: Container(
        color: theme.McardBackground,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: () => Get.back(),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      border: Border.all(color: theme.MstrokeColor),
                      borderRadius: BorderRadius.circular(10),
                      color: theme.MprimaryBackground,
                    ),
                    child: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 16,
                      color: theme.MprimaryText,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Icon(Icons.description_outlined, color: typeColor, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isSiteVisit
                        ? 'Site Visit'
                        : (job.jobReference.isNotEmpty
                              ? job.jobReference
                              : job.jobid),
                    style: outfitBold(fontSize: 20, color: theme.MprimaryText),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: typeBackground,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: typeBorder),
                  ),
                  child: Text(
                    isSiteVisit ? 'Site Visit' : 'Job Card',
                    style: outfitMedium(fontSize: 11, color: typeTextColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 46),
              child: Row(
                children: [
                  Icon(
                    Icons.person_outline,
                    size: 14,
                    color: theme.MsecondaryText,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      job.customerName,
                      style: outfitRegular(
                        fontSize: 13,
                        color: theme.MsecondaryText,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      job.status.replaceAll('_', ' ').capitalizeFirst ?? '',
                      style: outfitMedium(fontSize: 12, color: statusColor),
                    ),
                  ),
                ],
              ),
            ),
            Obx(() {
              final navCtrl = Get.find<EmoNavController>();
              if (!navCtrl.showCertificatesTab) return const SizedBox.shrink();

              return Padding(
                padding: const EdgeInsets.only(top: 14),
                child: SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Get.back();
                      navCtrl.changeIndex(3);
                    },
                    icon: const Icon(Icons.description_outlined, size: 18),
                    label: Text(
                      'Add Certificate',
                      style: outfitMedium(fontSize: 14, color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: typeColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  void _showCertificateFeatureNotAvailable(
    BuildContext context,
    ThemeConfig theme,
  ) {
    showDialog(
      context: context,
      builder: (context) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          backgroundColor: theme.McardBackground,
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.cancel_outlined,
                    color: Colors.red,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Feature Not Available',
                  style: outfitBold(fontSize: 20, color: theme.MprimaryText),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'The certificate management feature is not enabled for your account.',
                  style: outfitRegular(
                    fontSize: 14,
                    color: theme.MsecondaryText,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.blue.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.security_outlined,
                        color: Colors.blue,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Want to use certificates?',
                              style: outfitMedium(
                                fontSize: 13,
                                color: Colors.blue.shade700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Contact your administrator or our support team to enable this feature for your account.',
                              style: outfitRegular(
                                fontSize: 12,
                                color: Colors.blue.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: () => Get.back(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primaryTheme,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: Text('Go Back', style: outfitMedium(fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Need help? Contact support at support@daydone.co.uk',
                  style: outfitRegular(
                    fontSize: 11,
                    color: theme.MsecondaryText,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _EmployeeJobTabs extends StatefulWidget {
  final HomeJobModel job;
  final EmployeeJobDetailController ctrl;
  final ThemeConfig theme;

  const _EmployeeJobTabs({
    super.key,
    required this.job,
    required this.ctrl,
    required this.theme,
  });

  @override
  State<_EmployeeJobTabs> createState() => _EmployeeJobTabsState();
}

class _EmployeeJobTabsState extends State<_EmployeeJobTabs>
    with SingleTickerProviderStateMixin {
  static const _jobTabs = [
    'Details',
    'Description',
    'To-Do',
    'Job Notes',
    'Photos',
    'Documents',
    'Expenses',
  ];
  static const _siteVisitTabs = [
    'Details',
    'To-Do',
    'Site Visit Notes',
    'Photos',
    'Documents',
  ];

  late final List<String> _tabs;
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabs = widget.job.isSiteVisit ? _siteVisitTabs : _jobTabs;
    final selectedIndex = _tabs.indexOf(widget.ctrl.selectedTab.value);
    _tabController = TabController(
      length: _tabs.length,
      vsync: this,
      initialIndex: selectedIndex < 0 ? 0 : selectedIndex,
    );
    if (selectedIndex < 0) {
      widget.ctrl.selectedTab.value = _tabs[_tabController.index];
    }
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        widget.ctrl.selectedTab.value = _tabs[_tabController.index];
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final job = widget.job;
    final theme = widget.theme;
    final ctrl = widget.ctrl;
    final accentColor = job.isSiteVisit
        ? const Color(0xFF9333EA)
        : primaryTheme;
    return Column(
      children: [
        Container(
          color: theme.McardBackground,
          child: TabBar(
            controller: _tabController,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelColor: accentColor,
            unselectedLabelColor: theme.MsecondaryText,
            indicatorColor: accentColor,
            indicatorWeight: 2.5,
            labelStyle: outfitMedium(fontSize: 14),
            unselectedLabelStyle: outfitRegular(fontSize: 14),
            tabs: _tabs.map((tab) => Tab(text: tab)).toList(),
          ),
        ),
        Container(height: 1, color: theme.MstrokeColor),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _DetailsTab(job: job, theme: theme, ctrl: ctrl),
              if (job.isSiteVisit) ...[
                _TodoTab(ctrl: ctrl, theme: theme),
                EmployeeJobNotesTab(job: job, isSiteVisit: true),
                _PhotosTab(ctrl: ctrl, theme: theme),
                _DocumentsTab(ctrl: ctrl, job: job, theme: theme),
              ] else ...[
                _ServiceTab(job: job, theme: theme),
                _TodoTab(ctrl: ctrl, theme: theme),
                EmployeeJobNotesTab(job: job),
                _PhotosTab(ctrl: ctrl, theme: theme),
                _DocumentsTab(ctrl: ctrl, job: job, theme: theme),
                _ExpensesTab(ctrl: ctrl, theme: theme, job: job),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Details Tab
// ═══════════════════════════════════════════════════════════════════════════════
class _DetailsTab extends StatelessWidget {
  final HomeJobModel job;
  final ThemeConfig theme;
  final EmployeeJobDetailController ctrl;

  const _DetailsTab({
    required this.job,
    required this.theme,
    required this.ctrl,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = theme.isDarkMode;
    final accentColor = job.isSiteVisit
        ? const Color(0xFF9333EA)
        : primaryTheme;
    final scheduled = job.effectiveScheduledDate;
    final dateStr = scheduled != null
        ? DateFormat('d MMM yyyy').format(scheduled)
        : '—';
    final timeStr = scheduled != null
        ? (job.noTimeRequired
              ? '—'
              : [
                  DateFormat('HH:mm').format(scheduled),
                  if (minutesOfDay(job.scheduledEndTime) != null)
                    job.scheduledEndTime,
                ].join(' – '))
        : '—';
    final location = job.propertyAddress.isNotEmpty
        ? job.propertyAddress
        : job.customerAddress;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _card(
            icon: Icons.calendar_month_outlined,
            title: 'Schedule',
            accentColor: accentColor,
            theme: theme,
            isDark: isDark,
            child: Column(
              children: [
                _infoRow('Date', dateStr, theme),
                const SizedBox(height: 10),
                _infoRow('Time', timeStr, theme),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _card(
            icon: Icons.location_on_outlined,
            title: 'Location',
            accentColor: accentColor,
            theme: theme,
            isDark: isDark,
            child: Text(
              location.isNotEmpty ? location : 'No location set',
              style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
            ),
          ),
          const SizedBox(height: 12),

          // ── Customer Details ──────────────────────────────────────
          _card(
            icon: Icons.person_outline,
            title: 'Customer Details',
            accentColor: accentColor,
            theme: theme,
            isDark: isDark,
            child: Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: accentColor.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.person_outline,
                          color: accentColor,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Name',
                              style: outfitRegular(
                                fontSize: 11,
                                color: theme.MsecondaryText,
                              ),
                            ),
                            Text(
                              job.customerName,
                              style: outfitMedium(
                                fontSize: 14,
                                color: theme.MprimaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.phone_outlined,
                          color: Colors.green,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Phone',
                              style: outfitRegular(
                                fontSize: 11,
                                color: theme.MsecondaryText,
                              ),
                            ),
                            Obx(() {
                              final phone = ctrl.customerPhone.value;
                              return Text(
                                phone.isNotEmpty ? phone : '—',
                                style: outfitMedium(
                                  fontSize: 14,
                                  color: theme.MprimaryText,
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // ── Description ───────────────────────────────────────────
          if (job.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            _card(
              icon: Icons.notes_outlined,
              title: 'Job Description',
              accentColor: accentColor,
              theme: theme,
              isDark: isDark,
              child: Text(
                job.description,
                style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value, ThemeConfig theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: outfitRegular(fontSize: 13, color: theme.MsecondaryText),
        ),
        Text(
          value,
          style: outfitMedium(fontSize: 13, color: theme.MprimaryText),
        ),
      ],
    );
  }

  Widget _avatarChip(String uid, ThemeConfig theme) {
    final initials = uid.length >= 2
        ? uid.substring(0, 2).toUpperCase()
        : uid.toUpperCase();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: primaryTheme.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: primaryTheme.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 10,
            backgroundColor: primaryTheme.withValues(alpha: 0.25),
            child: Text(
              initials,
              style: outfitBold(fontSize: 8, color: primaryTheme),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            uid.length > 12 ? '${uid.substring(0, 12)}...' : uid,
            style: outfitMedium(fontSize: 12, color: primaryTheme),
          ),
        ],
      ),
    );
  }

  Widget _card({
    required IconData icon,
    required String title,
    required Color accentColor,
    required ThemeConfig theme,
    required bool isDark,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accentColor),
              const SizedBox(width: 8),
              Text(
                title,
                style: outfitBold(fontSize: 15, color: theme.MprimaryText),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Tasks Tab
// ═══════════════════════════════════════════════════════════════════════════════
class _TasksTab extends StatelessWidget {
  final EmployeeJobDetailController ctrl;
  final HomeJobModel job;
  final ThemeConfig theme;

  const _TasksTab({required this.ctrl, required this.job, required this.theme});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Obx(() {
        final tasks = ctrl.myTasks;

        if (tasks.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 60),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.task_outlined,
                    size: 56,
                    color: theme.MsecondaryText.withValues(alpha: 0.3),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No tasks assigned to you',
                    style: outfitMedium(
                      fontSize: 15,
                      color: theme.MsecondaryText,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        final completed = tasks.where((t) => t['completed'] == true).length;
        final total = tasks.length;
        final progress = total > 0 ? completed / total : 0.0;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.McardBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: theme.MstrokeColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Task Progress',
                        style: outfitMedium(
                          fontSize: 14,
                          color: theme.MsecondaryText,
                        ),
                      ),
                      Text(
                        '$completed / $total Completed',
                        style: outfitBold(
                          fontSize: 14,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: theme.MstrokeColor,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        completed == total && total > 0
                            ? Colors.green
                            : primaryTheme,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Column(
              children: tasks.map((task) {
                final isDone = task['completed'] == true;
                final name = task['name']?.toString() ?? 'Task';
                final desc = task['description']?.toString() ?? '';
                final priceRaw = task['price'];
                final double price = priceRaw is num
                    ? priceRaw.toDouble()
                    : 0.0;
                final taskId =
                    task['id']?.toString() ?? task['name']?.toString() ?? '';
                final isUpdating = ctrl.updatingTasks[taskId] == true;

                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.McardBackground,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: theme.MstrokeColor),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: outfitBold(
                                fontSize: 16,
                                color: isDone
                                    ? theme.MsecondaryText
                                    : theme.MprimaryText,
                              ),
                            ),
                            if (desc.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                desc,
                                style: outfitRegular(
                                  fontSize: 13,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                            ],
                            // if (price > 0) ...[
                            //   const SizedBox(height: 6),
                            //   Text(
                            //     '£${price.toStringAsFixed(2)}',
                            //     style: outfitMedium(
                            //       fontSize: 13,
                            //       color: Colors.blue.shade600,
                            //     ),
                            //   ),
                            // ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      if (isDone) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Completed',
                            style: outfitMedium(
                              fontSize: 12,
                              color: Colors.green.shade700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (isUpdating)
                        const Padding(
                          padding: EdgeInsets.only(top: 8.0, right: 8.0),
                          child: SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        )
                      else
                        SizedBox(
                          height: 38,
                          child: isDone
                              ? OutlinedButton.icon(
                                  onPressed: () =>
                                      ctrl.updateTaskStatus(taskId, !isDone),
                                  icon: Icon(
                                    Icons.undo_rounded,
                                    size: 14,
                                    color: theme.MsecondaryText,
                                  ),
                                  label: Text(
                                    'Undo',
                                    style: outfitMedium(
                                      fontSize: 12,
                                      color: theme.MsecondaryText,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: theme.MsecondaryText,
                                    side: BorderSide(color: theme.MstrokeColor),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                  ),
                                )
                              : ElevatedButton.icon(
                                  onPressed: () =>
                                      ctrl.updateTaskStatus(taskId, !isDone),
                                  icon: const Icon(
                                    Icons.check_circle_outline_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                  label: Text(
                                    'Complete Task',
                                    style: outfitBold(
                                      fontSize: 13,
                                      color: Colors.white,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: primary,
                                    foregroundColor: Colors.white,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                    ),
                                  ),
                                ),
                        ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        );
      }),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// To-Do Tab
// ═══════════════════════════════════════════════════════════════════════════════
class _TodoTab extends StatelessWidget {
  final EmployeeJobDetailController ctrl;
  final ThemeConfig theme;

  const _TodoTab({required this.ctrl, required this.theme});

  void _showSkipDialog(
    BuildContext context,
    String todoId,
    EmployeeJobDetailController ctrl,
    ThemeConfig theme,
  ) {
    final TextEditingController reasonCtrl = TextEditingController();
    String? errorMessage;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return AlertDialog(
            backgroundColor: theme.McardBackground,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Text(
              "Skip this To-Do task",
              style: outfitBold(fontSize: 18, color: theme.MprimaryText),
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "This task will be marked as skipped and won't count toward completion.",
                  style: outfitRegular(
                    fontSize: 14,
                    color: theme.MsecondaryText,
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: reasonCtrl,
                  maxLines: 2,
                  style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
                  onChanged: (val) {
                    if (errorMessage != null && val.trim().isNotEmpty) {
                      setDialogState(() {
                        errorMessage = null;
                      });
                    }
                  },
                  decoration: InputDecoration(
                    hintText: "Reason for skipping (required)...",
                    hintStyle: outfitRegular(
                      fontSize: 14,
                      color: theme.MdisabledText,
                    ),
                    errorText: errorMessage,
                    errorStyle: outfitRegular(fontSize: 12, color: Colors.red),
                    filled: true,
                    fillColor: theme.MprimaryBackground,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: theme.MstrokeColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: errorMessage != null
                            ? Colors.red
                            : theme.MstrokeColor,
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: errorMessage != null ? Colors.red : Colors.blue,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(
                  "Cancel",
                  style: outfitMedium(
                    fontSize: 14,
                    color: theme.MsecondaryText,
                  ),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  final reason = reasonCtrl.text.trim();
                  if (reason.isEmpty) {
                    setDialogState(() {
                      errorMessage = "Reason is required to skip this task";
                    });
                    return;
                  }
                  Navigator.pop(ctx);
                  ctrl.updateTodoStatus(todoId, 'skipped', reason: reason);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: Text(
                  "Skip Todo",
                  style: outfitMedium(fontSize: 14, color: Colors.white),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  String _formatDateTime(dynamic completedAt) {
    if (completedAt == null) return '';
    DateTime? d;
    if (completedAt is Timestamp) {
      d = completedAt.toDate();
    } else if (completedAt is DateTime) {
      d = completedAt;
    } else if (completedAt is String) {
      d = DateTime.tryParse(completedAt);
    }
    if (d == null) return '';
    return DateFormat('dd/MM/yyyy, HH:mm').format(d);
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Obx(() {
        final assigned = ctrl.assignedTodos;

        if (assigned.isEmpty) {
          return Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(vertical: 40),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: theme.McardBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: theme.MstrokeColor),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.access_time_rounded,
                    color: Colors.blue,
                    size: 24,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'No tasks assigned to you',
                  style: outfitRegular(
                    fontSize: 14,
                    color: theme.MsecondaryText,
                  ),
                ),
              ],
            ),
          );
        }

        final total = assigned.length;
        final completedCount = assigned
            .where(
              (t) =>
                  t['completedAt'] != null ||
                  t['completed'] == true ||
                  t['status'] == 'completed',
            )
            .length;
        final skippedCount = assigned
            .where(
              (t) =>
                  t['skippedAt'] != null ||
                  t['skipped'] == true ||
                  t['status'] == 'skipped',
            )
            .length;
        final doneCount = completedCount + skippedCount;
        final progress = total > 0 ? doneCount / total : 0.0;
        final pct = total > 0 ? ((completedCount / total) * 100).round() : 0;

        return Column(
          children: [
            // ── Progress Card ─────────────────────────────────────────────
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.McardBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: theme.MstrokeColor),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Task Progress',
                        style: outfitMedium(
                          fontSize: 14,
                          color: theme.MsecondaryText,
                        ),
                      ),
                      Text(
                        '$completedCount/$total Completed ($pct%)',
                        style: outfitTextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 7,
                      backgroundColor: theme.MstrokeColor,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Color(0xFF22C55E),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ── Todo Items List ───────────────────────────────────────────
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: theme.McardBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: theme.MstrokeColor),
              ),
              child: Column(
                children: assigned.asMap().entries.map((entry) {
                  final index = entry.key;
                  final todo = entry.value;
                  final isLast = index == assigned.length - 1;

                  final todoId = todo['id']?.toString() ?? '';
                  final isCompleted =
                      todo['completedAt'] != null ||
                      todo['completed'] == true ||
                      todo['status'] == 'completed';
                  final isSkipped =
                      todo['skippedAt'] != null ||
                      todo['skipped'] == true ||
                      todo['status'] == 'skipped';
                  final isUpdating = ctrl.updatingTodoIds.contains(todoId);
                  String title =
                      todo['title']?.toString() ??
                      todo['text']?.toString() ??
                      '';
                  String desc =
                      todo['description']?.toString() ??
                      todo['notes']?.toString() ??
                      '';
                  if (desc.isEmpty && title.contains('\n')) {
                    final firstNewline = title.indexOf('\n');
                    desc = title.substring(firstNewline).trim();
                    title = title.substring(0, firstNewline).trim();
                  } else if (title.contains('\n')) {
                    final firstNewline = title.indexOf('\n');
                    title = title.substring(0, firstNewline).trim();
                  }
                  String trimmedDesc = '';
                  if (desc.isNotEmpty) {
                    final clean = desc.replaceAll(RegExp(r'\s+'), ' ').trim();
                    const int maxChars = 90;
                    if (clean.length > maxChars) {
                      int cut = maxChars;
                      final lastSpace = clean.lastIndexOf(' ', maxChars);
                      if (lastSpace > (maxChars * 0.7).toInt()) {
                        cut = lastSpace;
                      }
                      trimmedDesc = '${clean.substring(0, cut).trimRight()}...';
                    } else {
                      trimmedDesc = clean;
                    }
                  }
                  final skipReason =
                      todo['skipReason']?.toString() ??
                      todo['skippedReason']?.toString() ??
                      '';

                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Tick box
                            GestureDetector(
                              onTap: isUpdating
                                  ? null
                                  : () {
                                      if (isCompleted) {
                                        ctrl.updateTodoStatus(
                                          todoId,
                                          'pending',
                                        );
                                      } else {
                                        ctrl.updateTodoStatus(
                                          todoId,
                                          'completed',
                                        );
                                      }
                                    },
                              behavior: HitTestBehavior.opaque,
                              child: isUpdating
                                  ? const SizedBox(
                                      width: 22,
                                      height: 22,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: primaryTheme,
                                      ),
                                    )
                                  : AnimatedContainer(
                                      duration: const Duration(
                                        milliseconds: 180,
                                      ),
                                      width: 22,
                                      height: 22,
                                      decoration: BoxDecoration(
                                        color: isCompleted
                                            ? primaryTheme
                                            : Colors.transparent,
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: isCompleted
                                              ? primaryTheme
                                              : isSkipped
                                              ? Colors.orange
                                              : theme.MstrokeColor,
                                          width: 1.5,
                                        ),
                                      ),
                                      child: isCompleted
                                          ? const Icon(
                                              Icons.check,
                                              color: Colors.white,
                                              size: 15,
                                            )
                                          : isSkipped
                                          ? const Icon(
                                              Icons.skip_next_rounded,
                                              color: Colors.orange,
                                              size: 14,
                                            )
                                          : null,
                                    ),
                            ),
                            const SizedBox(width: 14),

                            // Title & Description
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: outfitMedium(
                                      fontSize: 14,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                  if (trimmedDesc.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      trimmedDesc,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: outfitRegular(
                                        fontSize: 12,
                                        color: theme.MsecondaryText,
                                      ),
                                    ),
                                  ],
                                  if (isSkipped && skipReason.isNotEmpty) ...[
                                    const SizedBox(height: 3),
                                    Text(
                                      'Reason: "$skipReason"',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontStyle: FontStyle.italic,
                                        color: Colors.orange.shade700,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),

                            // Status Badge (Completed ✓ or Skipped)
                            if (isCompleted)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE8F8EE),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: const Color(0xFFB7EBCE),
                                    width: 0.5,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Completed',
                                      style: outfitTextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF16A34A),
                                      ),
                                    ),
                                    const SizedBox(width: 3),
                                    const Icon(
                                      Icons.check,
                                      size: 12,
                                      color: Color(0xFF16A34A),
                                    ),
                                  ],
                                ),
                              )
                            else if (isSkipped)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF7ED),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: const Color(0xFFFED7AA),
                                    width: 0.5,
                                  ),
                                ),
                                child: Text(
                                  'Skipped',
                                  style: outfitTextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFFEA580C),
                                  ),
                                ),
                              ),

                            const SizedBox(width: 4),

                            // 3-dots action menu
                            Theme(
                              data: Theme.of(context).copyWith(
                                popupMenuTheme: PopupMenuThemeData(
                                  color: theme.McardBackground,
                                  surfaceTintColor: Colors.transparent,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(color: theme.MstrokeColor),
                                  ),
                                ),
                              ),
                              child: PopupMenuButton<String>(
                                icon: Icon(
                                  Icons.more_horiz_rounded,
                                  color: theme.MsecondaryText,
                                  size: 20,
                                ),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                                splashRadius: 18,
                                onSelected: (value) {
                                  if (value == 'skip') {
                                    _showSkipDialog(
                                      context,
                                      todoId,
                                      ctrl,
                                      theme,
                                    );
                                  } else if (value == 'complete') {
                                    ctrl.updateTodoStatus(todoId, 'completed');
                                  } else if (value == 'pending') {
                                    ctrl.updateTodoStatus(todoId, 'pending');
                                  }
                                },
                                itemBuilder: (context) {
                                  final List<PopupMenuEntry<String>> items = [];
                                  if (!isCompleted) {
                                    items.add(
                                      PopupMenuItem(
                                        value: 'complete',
                                        height: 38,
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons
                                                  .check_circle_outline_rounded,
                                              size: 16,
                                              color: Color(0xFF16A34A),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Mark Completed',
                                              style: outfitMedium(
                                                fontSize: 13,
                                                color: theme.MprimaryText,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  } else {
                                    items.add(
                                      PopupMenuItem(
                                        value: 'pending',
                                        height: 38,
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.replay_rounded,
                                              size: 16,
                                              color: theme.MsecondaryText,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Mark Pending',
                                              style: outfitMedium(
                                                fontSize: 13,
                                                color: theme.MprimaryText,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }

                                  if (!isSkipped) {
                                    items.add(
                                      PopupMenuItem(
                                        value: 'skip',
                                        height: 38,
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons.skip_next_rounded,
                                              size: 16,
                                              color: Color(0xFFEA580C),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Skip Task',
                                              style: outfitMedium(
                                                fontSize: 13,
                                                color: theme.MprimaryText,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  } else {
                                    items.add(
                                      PopupMenuItem(
                                        value: 'pending',
                                        height: 38,
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.replay_rounded,
                                              size: 16,
                                              color: theme.MsecondaryText,
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              'Unskip (Pending)',
                                              style: outfitMedium(
                                                fontSize: 13,
                                                color: theme.MprimaryText,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  }
                                  return items;
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!isLast)
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: theme.MstrokeColor,
                        ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        );
      }),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Photos Tab
// ═══════════════════════════════════════════════════════════════════════════════
class _PhotosTab extends StatelessWidget {
  final EmployeeJobDetailController ctrl;
  final ThemeConfig theme;

  const _PhotosTab({required this.ctrl, required this.theme});

  void _showImagePickerOptions(BuildContext context, String type) {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Upload Photo',
                style: outfitBold(fontSize: 18, color: theme.MprimaryText),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: primaryTheme,
                ),
                title: Text('Camera', style: outfitMedium(fontSize: 15)),
                onTap: () {
                  Get.back();
                  ctrl.pickAndUploadPhoto(type, ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.image_outlined, color: primaryTheme),
                title: Text('Gallery', style: outfitMedium(fontSize: 15)),
                onTap: () {
                  Get.back();
                  ctrl.pickAndUploadPhoto(type, ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          _photoSection('General Photos', 'general', Colors.blue, context),
          const SizedBox(height: 16),
          _photoSection('Before Photos', 'before', Colors.orange, context),
          const SizedBox(height: 16),
          _photoSection('After Photos', 'after', Colors.green, context),
        ],
      ),
    );
  }

  Widget _photoSection(
    String title,
    String type,
    Color color,
    BuildContext context,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Obx(() {
        final RxList<Map<String, dynamic>> list;
        if (type == 'general') {
          list = ctrl.generalPhotos;
        } else if (type == 'before') {
          list = ctrl.beforePhotos;
        } else {
          list = ctrl.afterPhotos;
        }

        final isUploading = ctrl.uploadingPhotos[type] == true;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(Icons.camera_alt_outlined, size: 18, color: color),
                    const SizedBox(width: 8),
                    Text(
                      '$title (${list.length})',
                      style: outfitBold(
                        fontSize: 15,
                        color: theme.MprimaryText,
                      ),
                    ),
                  ],
                ),
                SizedBox(
                  height: 36,
                  child: OutlinedButton.icon(
                    onPressed: isUploading
                        ? null
                        : () => _showImagePickerOptions(context, type),
                    icon: isUploading
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: primaryTheme,
                            ),
                          )
                        : Icon(Icons.upload, size: 14, color: color),
                    label: Text(
                      isUploading ? 'Uploading...' : 'Upload',
                      style: outfitMedium(fontSize: 12, color: color),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: color,
                      side: BorderSide(color: color.withValues(alpha: 0.3)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (list.isEmpty && !isUploading)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(
                  child: Text(
                    'No $type photos yet',
                    style: outfitRegular(
                      fontSize: 13,
                      color: theme.MsecondaryText,
                    ),
                  ),
                ),
              )
            else ...[
              if (isUploading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Center(
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                ),
              if (list.isNotEmpty)
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final data = list[i];
                    final url = data['url'] as String?;
                    if (url == null) return const SizedBox.shrink();
                    return GestureDetector(
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (context) => Dialog(
                            backgroundColor: Colors.black.withOpacity(0.9),
                            insetPadding: EdgeInsets.zero,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                SizedBox(
                                  width: MediaQuery.of(context).size.width,
                                  height: MediaQuery.of(context).size.height,
                                  child: InteractiveViewer(
                                    minScale: 0.5,
                                    maxScale: 4.0,
                                    child: CachedNetworkImage(
                                      imageUrl: url,
                                      fit: BoxFit.contain,
                                      placeholder: (_, __) => const Center(
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                        ),
                                      ),
                                      errorWidget: (_, __, ___) => const Icon(
                                        Icons.broken_image,
                                        color: Colors.white,
                                        size: 50,
                                      ),
                                    ),
                                  ),
                                ),
                                Positioned(
                                  top: 40,
                                  right: 20,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: Colors.black.withOpacity(0.5),
                                      shape: BoxShape.circle,
                                    ),
                                    child: IconButton(
                                      icon: const Icon(
                                        Icons.close,
                                        color: Colors.white,
                                      ),
                                      onPressed: () => Navigator.pop(context),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: CachedNetworkImage(
                          imageUrl: url,
                          fit: BoxFit.cover,
                          placeholder: (_, __) =>
                              Container(color: theme.MstrokeColor),
                          errorWidget: (_, __, ___) =>
                              const Icon(Icons.broken_image),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ],
        );
      }),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Documents Tab (Matches React component exactly)
// ═══════════════════════════════════════════════════════════════════════════════
class _DocumentsTab extends StatelessWidget {
  final EmployeeJobDetailController ctrl;
  final HomeJobModel job;
  final ThemeConfig theme;

  const _DocumentsTab({
    required this.ctrl,
    required this.job,
    required this.theme,
  });

  String _formatDate(dynamic dateish) {
    if (dateish == null) return '';
    DateTime? d;
    if (dateish is Timestamp) {
      d = dateish.toDate();
    } else if (dateish is DateTime) {
      d = dateish;
    } else if (dateish is String) {
      d = DateTime.tryParse(dateish);
    }
    if (d == null) return '';
    return DateFormat('d MMM yyyy').format(d);
  }

  void _viewDocument(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      AppSnackbar().show(
        title: 'Error',
        message: 'Could not open document',
        type: SnackType.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPublished =
        job.status.isNotEmpty && job.status.toLowerCase() != 'draft';

    if (!isPublished) {
      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.MstrokeColor),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.description_outlined,
                size: 48,
                color: Colors.grey,
              ),
              const SizedBox(height: 16),
              Text(
                'Documents are not available for draft jobs.',
                style: outfitMedium(fontSize: 14, color: theme.MsecondaryText),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Obx(() {
        final docs = ctrl.jobDocuments;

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
                  const Icon(
                    Icons.description_outlined,
                    color: primaryTheme,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Documents (${docs.length})',
                    style: outfitBold(fontSize: 16, color: theme.MprimaryText),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (docs.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.folder_open_outlined,
                          size: 56,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No documents available',
                          style: outfitBold(
                            fontSize: 16,
                            color: theme.MprimaryText,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'There are no documents uploaded for this job yet.',
                          textAlign: TextAlign.center,
                          style: outfitRegular(
                            fontSize: 13,
                            color: theme.MsecondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.85,
                  ),
                  itemCount: docs.length,
                  itemBuilder: (context, index) {
                    final doc = docs[index];
                    final fileName = doc['fileName']?.toString() ?? 'Document';
                    final url = doc['url']?.toString() ?? '';
                    final fileType = doc['fileType']?.toString() ?? '';
                    final uploadedByName =
                        doc['uploadedByName']?.toString() ?? 'Unknown';
                    final uploadedAt = doc['uploadedAt'];

                    final isImage =
                        fileType.startsWith('image/') ||
                        [
                          'jpg',
                          'jpeg',
                          'png',
                          'gif',
                        ].any((ext) => fileName.toLowerCase().endsWith(ext));

                    return Container(
                      decoration: BoxDecoration(
                        color: theme.MprimaryBackground,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.MstrokeColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: isImage
                                ? ClipRRect(
                                    borderRadius: const BorderRadius.vertical(
                                      top: Radius.circular(12),
                                    ),
                                    child: CachedNetworkImage(
                                      imageUrl: url,
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                      placeholder: (_, __) =>
                                          Container(color: theme.MstrokeColor),
                                      errorWidget: (_, __, ___) => const Icon(
                                        Icons.broken_image,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  )
                                : Container(
                                    decoration: BoxDecoration(
                                      color: theme.MstrokeColor.withValues(
                                        alpha: 0.1,
                                      ),
                                      borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(12),
                                      ),
                                    ),
                                    child: const Center(
                                      child: Icon(
                                        Icons.picture_as_pdf_outlined,
                                        size: 40,
                                        color: Colors.red,
                                      ),
                                    ),
                                  ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  fileName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: outfitMedium(
                                    fontSize: 12,
                                    color: theme.MprimaryText,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${_formatDate(uploadedAt)} • $uploadedByName',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: outfitRegular(
                                    fontSize: 10,
                                    color: theme.MsecondaryText,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Row(
                                  children: [
                                    Expanded(
                                      child: SizedBox(
                                        height: 32,
                                        child: OutlinedButton.icon(
                                          onPressed: () {
                                            if (isImage) {
                                              showDialog(
                                                context: context,
                                                builder: (context) => Dialog(
                                                  backgroundColor: Colors.black
                                                      .withOpacity(0.9),
                                                  insetPadding: EdgeInsets.zero,
                                                  child: Stack(
                                                    alignment: Alignment.center,
                                                    children: [
                                                      SizedBox(
                                                        width: MediaQuery.of(
                                                          context,
                                                        ).size.width,
                                                        height: MediaQuery.of(
                                                          context,
                                                        ).size.height,
                                                        child: InteractiveViewer(
                                                          minScale: 0.5,
                                                          maxScale: 4.0,
                                                          child: CachedNetworkImage(
                                                            imageUrl: url,
                                                            fit: BoxFit.contain,
                                                            placeholder:
                                                                (
                                                                  _,
                                                                  __,
                                                                ) => const Center(
                                                                  child: CircularProgressIndicator(
                                                                    color: Colors
                                                                        .white,
                                                                  ),
                                                                ),
                                                            errorWidget:
                                                                (
                                                                  _,
                                                                  __,
                                                                  ___,
                                                                ) => const Icon(
                                                                  Icons
                                                                      .broken_image,
                                                                  color: Colors
                                                                      .white,
                                                                  size: 50,
                                                                ),
                                                          ),
                                                        ),
                                                      ),
                                                      Positioned(
                                                        top: 40,
                                                        right: 20,
                                                        child: Container(
                                                          decoration:
                                                              BoxDecoration(
                                                                color: Colors
                                                                    .black
                                                                    .withOpacity(
                                                                      0.5,
                                                                    ),
                                                                shape: BoxShape
                                                                    .circle,
                                                              ),
                                                          child: IconButton(
                                                            icon: const Icon(
                                                              Icons.close,
                                                              color:
                                                                  Colors.white,
                                                            ),
                                                            onPressed: () =>
                                                                Navigator.pop(
                                                                  context,
                                                                ),
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              );
                                            } else {
                                              _viewDocument(url);
                                            }
                                          },
                                          icon: const Icon(
                                            Icons.visibility_outlined,
                                            size: 14,
                                          ),
                                          label: Text(
                                            'View',
                                            style: outfitMedium(
                                              fontSize: 11,
                                              color: theme.MprimaryText,
                                            ),
                                          ),
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: theme.MprimaryText,
                                            side: BorderSide(
                                              color: theme.MstrokeColor,
                                            ),
                                            shape: RoundedRectangleBorder(
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                            padding: EdgeInsets.zero,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    SizedBox(
                                      height: 32,
                                      width: 32,
                                      child: OutlinedButton(
                                        onPressed: () => _viewDocument(url),
                                        style: OutlinedButton.styleFrom(
                                          foregroundColor: primaryTheme,
                                          side: BorderSide(
                                            color: primaryTheme.withOpacity(
                                              0.3,
                                            ),
                                          ),
                                          padding: EdgeInsets.zero,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.download_outlined,
                                          size: 16,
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
                    );
                  },
                ),
            ],
          ),
        );
      }),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════════
// Expenses Tab
// ═══════════════════════════════════════════════════════════════════════════════
class _CategoryColor {
  final Color bg;
  final Color text;
  final Color border;
  const _CategoryColor({
    required this.bg,
    required this.text,
    required this.border,
  });
}

const List<_CategoryColor> _categoryColors = [
  _CategoryColor(
    bg: Color(0xFFEFF6FF),
    text: Color(0xFF1E40AF),
    border: Color(0xFFBFDBFE),
  ), // Blue
  _CategoryColor(
    bg: Color(0xFFFFF7ED),
    text: Color(0xFF9A3412),
    border: Color(0xFFFED7AA),
  ), // Amber
  _CategoryColor(
    bg: Color(0xFFFAF5FF),
    text: Color(0xFF6B21A8),
    border: Color(0xFFE9D5FF),
  ), // Purple
  _CategoryColor(
    bg: Color(0xFFF0FDFA),
    text: Color(0xFF0F766E),
    border: Color(0xFF99F6E4),
  ), // Teal
  _CategoryColor(
    bg: Color(0xFFEEF2FF),
    text: Color(0xFF3730A3),
    border: Color(0xFFC7D2FE),
  ), // Indigo
  _CategoryColor(
    bg: Color(0xFFFFF7ED),
    text: Color(0xFFC2410C),
    border: Color(0xFFFFD8A8),
  ), // Orange
  _CategoryColor(
    bg: Color(0xFFECFEFF),
    text: Color(0xFF0891B2),
    border: Color(0xFFA5F3FC),
  ), // Cyan
  _CategoryColor(
    bg: Color(0xFFFFF1F2),
    text: Color(0xFF9F1239),
    border: Color(0xFFFECDD3),
  ), // Rose
  _CategoryColor(
    bg: Color(0xFFF0FDF4),
    text: Color(0xFF166534),
    border: Color(0xFFBBF7D0),
  ), // Green
  _CategoryColor(
    bg: Color(0xFFFDF2F8),
    text: Color(0xFF9D174D),
    border: Color(0xFFFBCFE8),
  ), // Pink
];

const List<_CategoryColor> _categoryColorsDark = [
  _CategoryColor(
    bg: Color(0xFF1E3A8A),
    text: Color(0xFF93C5FD),
    border: Color(0xFF3B82F6),
  ), // Blue
  _CategoryColor(
    bg: Color(0xFF78350F),
    text: Color(0xFFFCD34D),
    border: Color(0xFFF59E0B),
  ), // Amber
  _CategoryColor(
    bg: Color(0xFF581C87),
    text: Color(0xFFC084FC),
    border: Color(0xFF8B5CF6),
  ), // Purple
  _CategoryColor(
    bg: Color(0xFF115E59),
    text: Color(0xFF5EEAD4),
    border: Color(0xFF14B8A6),
  ), // Teal
  _CategoryColor(
    bg: Color(0xFF312E81),
    text: Color(0xFFA5B4FC),
    border: Color(0xFF6366F1),
  ), // Indigo
  _CategoryColor(
    bg: Color(0xFF7C2D12),
    text: Color(0xFFFDBA74),
    border: Color(0xFFF97316),
  ), // Orange
  _CategoryColor(
    bg: Color(0xFF164E63),
    text: Color(0xFF67E8F9),
    border: Color(0xFF06B6D4),
  ), // Cyan
  _CategoryColor(
    bg: Color(0xFF881337),
    text: Color(0xFFFDA4AF),
    border: Color(0xFFF43F5E),
  ), // Rose
  _CategoryColor(
    bg: Color(0xFF064E3B),
    text: Color(0xFF86EFAC),
    border: Color(0xFF10B981),
  ), // Green
  _CategoryColor(
    bg: Color(0xFF831843),
    text: Color(0xFFFBCFE8),
    border: Color(0xFFEC4899),
  ), // Pink
];

_CategoryColor _getCategoryColor(String name, bool isDarkMode) {
  final list = isDarkMode ? _categoryColorsDark : _categoryColors;
  if (name.isEmpty) return list[0];
  int hash = 0;
  for (int i = 0; i < name.length; i++) {
    hash = name.codeUnitAt(i) + ((hash << 5) - hash);
  }
  return list[hash.abs() % list.length];
}

class _ExpensesTab extends StatefulWidget {
  final EmployeeJobDetailController ctrl;
  final ThemeConfig theme;
  final HomeJobModel job;

  const _ExpensesTab({
    required this.ctrl,
    required this.theme,
    required this.job,
  });

  @override
  State<_ExpensesTab> createState() => _ExpensesTabState();
}

class _ExpensesTabState extends State<_ExpensesTab> {
  final TextEditingController _searchCtrl = TextEditingController();
  final Map<String, bool> _expandedReceipts = {};

  @override
  void initState() {
    super.initState();
    _searchCtrl.addListener(() {
      widget.ctrl.expenseSearchQuery.value = _searchCtrl.text;
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<String> get availableCategories {
    final list = widget.ctrl.expenseCategories
        .map((c) => (c['name'] ?? '').toString())
        .toList();
    for (var cat in ['Materials', 'Labor', 'Travel', 'Equipment', 'Other']) {
      if (!list.contains(cat)) {
        list.add(cat);
      }
    }
    return list;
  }

  void _viewReceiptImage(String url, String fileName) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.95),
      builder: (ctx) {
        return Material(
          color: Colors.transparent,
          child: Stack(
            children: [
              InteractiveViewer(
                child: Center(
                  child: CachedNetworkImage(
                    imageUrl: url,
                    placeholder: (_, __) =>
                        const CircularProgressIndicator(color: Colors.white),
                    errorWidget: (_, __, ___) => const Icon(
                      Icons.broken_image,
                      color: Colors.grey,
                      size: 80,
                    ),
                  ),
                ),
              ),
              SafeArea(
                child: Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(
                            Icons.download,
                            color: Colors.white,
                            size: 28,
                          ),
                          onPressed: () async {
                            try {
                              await launchUrl(
                                Uri.parse(url),
                                mode: LaunchMode.externalApplication,
                              );
                            } catch (e) {
                              AppSnackbar().show(
                                title: 'Error',
                                message: 'Failed to download receipt',
                                type: SnackType.error,
                              );
                            }
                          },
                        ),
                        const SizedBox(width: 8),
                        IconButton(
                          icon: const Icon(
                            Icons.close,
                            color: Colors.white,
                            size: 28,
                          ),
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Positioned(
                bottom: 24,
                left: 16,
                right: 16,
                child: Center(
                  child: Text(
                    fileName,
                    style: outfitMedium(fontSize: 14, color: Colors.white),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showArchiveConfirmation(Map<String, dynamic> expense) {
    final ref = expense['expenseReference'] ?? 'this expense';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: widget.theme.McardBackground,
        title: Text(
          "Archive Expense",
          style: outfitBold(fontSize: 18, color: widget.theme.MprimaryText),
        ),
        content: Text(
          "Are you sure you want to archive $ref? It will be hidden from the expenses list.",
          style: outfitRegular(
            fontSize: 14,
            color: widget.theme.MsecondaryText,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              "Cancel",
              style: outfitRegular(
                fontSize: 14,
                color: widget.theme.MsecondaryText,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.of(ctx).pop();
              await widget.ctrl.archiveExpense(expense['id'], ref);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text(
              "Archive",
              style: outfitMedium(fontSize: 14, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _showExpenseDialog({Map<String, dynamic>? editingExpense}) {
    final bool isEditing = editingExpense != null;

    final amountController = TextEditingController(
      text: isEditing ? (editingExpense['amount'] ?? '').toString() : '',
    );
    final descController = TextEditingController(
      text: isEditing ? (editingExpense['description'] ?? '').toString() : '',
    );
    final supplierController = TextEditingController(
      text: isEditing ? (editingExpense['supplier'] ?? '').toString() : '',
    );
    final notesController = TextEditingController(
      text: isEditing ? (editingExpense['notes'] ?? '').toString() : '',
    );

    DateTime incurredAt = DateTime.now();
    if (isEditing && editingExpense['incurredAt'] != null) {
      final inc = editingExpense['incurredAt'];
      if (inc is Timestamp) {
        incurredAt = inc.toDate();
      } else if (inc is String) {
        incurredAt = DateTime.tryParse(inc) ?? DateTime.now();
      } else if (inc is DateTime) {
        incurredAt = inc;
      }
    }

    String selectedCategory = isEditing
        ? (editingExpense['categoryName'] ?? 'Materials')
        : 'Materials';

    List<Map<String, dynamic>> dialogReceipts = [];
    if (isEditing && editingExpense['receipts'] != null) {
      dialogReceipts = List<Map<String, dynamic>>.from(
        editingExpense['receipts'],
      );
    }

    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return Dialog(
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 24,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              backgroundColor: widget.theme.McardBackground,
              child: Container(
                constraints: const BoxConstraints(maxWidth: 500),
                child: SingleChildScrollView(
                  child: Form(
                    key: formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 20, 12, 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  isEditing
                                      ? 'Edit Job Expense'
                                      : 'New Job Expense',
                                  style: outfitBold(
                                    fontSize: 18,
                                    color: widget.theme.MprimaryText,
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: () => Navigator.of(ctx).pop(),
                                icon: Icon(
                                  Icons.close,
                                  color: widget.theme.MsecondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Category *",
                                style: outfitBold(
                                  fontSize: 13,
                                  color: widget.theme.MprimaryText,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: widget.theme.MstrokeColor,
                                  ),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: selectedCategory,
                                    dropdownColor: widget.theme.McardBackground,
                                    style: outfitRegular(
                                      fontSize: 14,
                                      color: widget.theme.MprimaryText,
                                    ),
                                    icon: Icon(
                                      Icons.arrow_drop_down,
                                      color: widget.theme.MsecondaryText,
                                    ),
                                    isExpanded: true,
                                    items: availableCategories.map((cat) {
                                      return DropdownMenuItem<String>(
                                        value: cat,
                                        child: Text(cat),
                                      );
                                    }).toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setDialogState(() {
                                          selectedCategory = val;
                                        });
                                      }
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                "Description *",
                                style: outfitBold(
                                  fontSize: 13,
                                  color: widget.theme.MprimaryText,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: descController,
                                style: outfitRegular(
                                  fontSize: 14,
                                  color: widget.theme.MprimaryText,
                                ),
                                validator: (v) =>
                                    (v == null || v.trim().isEmpty)
                                    ? "Description is required"
                                    : null,
                                decoration: InputDecoration(
                                  hintText: "e.g. Copper pipes, Paint brush",
                                  hintStyle: outfitRegular(
                                    fontSize: 14,
                                    color: widget.theme.MsecondaryText
                                        .withOpacity(0.5),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(
                                      color: widget.theme.MstrokeColor,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(
                                      color: primaryTheme,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "Amount (£) *",
                                          style: outfitBold(
                                            fontSize: 13,
                                            color: widget.theme.MprimaryText,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        TextFormField(
                                          controller: amountController,
                                          keyboardType:
                                              const TextInputType.numberWithOptions(
                                                decimal: true,
                                              ),
                                          inputFormatters: [
                                            FilteringTextInputFormatter.allow(
                                              RegExp(r'^\d*\.?\d*'),
                                            ),
                                          ],
                                          style: outfitRegular(
                                            fontSize: 14,
                                            color: widget.theme.MprimaryText,
                                          ),
                                          validator: (v) {
                                            if (v == null || v.trim().isEmpty)
                                              return "Required";
                                            if (double.tryParse(v) == null)
                                              return "Invalid";
                                            return null;
                                          },
                                          decoration: InputDecoration(
                                            hintText: "0.00",
                                            hintStyle: outfitRegular(
                                              fontSize: 14,
                                              color: widget.theme.MsecondaryText
                                                  .withOpacity(0.5),
                                            ),
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 10,
                                                ),
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              borderSide: BorderSide(
                                                color:
                                                    widget.theme.MstrokeColor,
                                              ),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              borderSide: const BorderSide(
                                                color: primaryTheme,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "Supplier",
                                          style: outfitBold(
                                            fontSize: 13,
                                            color: widget.theme.MprimaryText,
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        TextFormField(
                                          controller: supplierController,
                                          style: outfitRegular(
                                            fontSize: 14,
                                            color: widget.theme.MprimaryText,
                                          ),
                                          decoration: InputDecoration(
                                            hintText: "e.g. Screwfix",
                                            hintStyle: outfitRegular(
                                              fontSize: 14,
                                              color: widget.theme.MsecondaryText
                                                  .withOpacity(0.5),
                                            ),
                                            contentPadding:
                                                const EdgeInsets.symmetric(
                                                  horizontal: 12,
                                                  vertical: 10,
                                                ),
                                            enabledBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              borderSide: BorderSide(
                                                color:
                                                    widget.theme.MstrokeColor,
                                              ),
                                            ),
                                            focusedBorder: OutlineInputBorder(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              borderSide: const BorderSide(
                                                color: primaryTheme,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                "Date Incurred *",
                                style: outfitBold(
                                  fontSize: 13,
                                  color: widget.theme.MprimaryText,
                                ),
                              ),
                              const SizedBox(height: 8),
                              GestureDetector(
                                onTap: () async {
                                  final selectedDate = await showDatePicker(
                                    context: context,
                                    initialDate: incurredAt,
                                    firstDate: DateTime(2000),
                                    lastDate: DateTime(2100),
                                  );
                                  if (selectedDate != null) {
                                    setDialogState(() {
                                      incurredAt = selectedDate;
                                    });
                                  }
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: widget.theme.MstrokeColor,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        DateFormat(
                                          'dd MMM yyyy',
                                        ).format(incurredAt),
                                        style: outfitRegular(
                                          fontSize: 14,
                                          color: widget.theme.MprimaryText,
                                        ),
                                      ),
                                      Icon(
                                        Icons.calendar_today,
                                        color: widget.theme.MsecondaryText,
                                        size: 18,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                "Notes",
                                style: outfitBold(
                                  fontSize: 13,
                                  color: widget.theme.MprimaryText,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                controller: notesController,
                                maxLines: 2,
                                style: outfitRegular(
                                  fontSize: 14,
                                  color: widget.theme.MprimaryText,
                                ),
                                decoration: InputDecoration(
                                  hintText: "Optional notes",
                                  hintStyle: outfitRegular(
                                    fontSize: 14,
                                    color: widget.theme.MsecondaryText
                                        .withOpacity(0.5),
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: BorderSide(
                                      color: widget.theme.MstrokeColor,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(8),
                                    borderSide: const BorderSide(
                                      color: primaryTheme,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                "Receipt Attachments",
                                style: outfitBold(
                                  fontSize: 13,
                                  color: widget.theme.MprimaryText,
                                ),
                              ),
                              const SizedBox(height: 8),
                              if (dialogReceipts.isNotEmpty) ...[
                                ListView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: dialogReceipts.length,
                                  itemBuilder: (ctx, idx) {
                                    final r = dialogReceipts[idx];
                                    final fName =
                                        r['fileName']?.toString() ?? 'Receipt';
                                    final isPdf =
                                        fName.toLowerCase().endsWith('.pdf') ||
                                        r['fileType'] == 'application/pdf';
                                    return Container(
                                      margin: const EdgeInsets.symmetric(
                                        vertical: 4,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: widget.theme.MprimaryBackground,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: widget.theme.MstrokeColor,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            isPdf
                                                ? Icons.picture_as_pdf
                                                : Icons.insert_drive_file,
                                            color: isPdf
                                                ? Colors.red
                                                : widget.theme.MsecondaryText,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              fName,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: outfitRegular(
                                                fontSize: 13,
                                                color:
                                                    widget.theme.MprimaryText,
                                              ),
                                            ),
                                          ),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.delete_outline,
                                              color: Colors.red,
                                              size: 20,
                                            ),
                                            onPressed: () {
                                              setDialogState(() {
                                                dialogReceipts.removeAt(idx);
                                              });
                                            },
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                                const SizedBox(height: 8),
                              ],
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: () async {
                                    final fileMap = await widget.ctrl
                                        .pickReceiptFile();
                                    if (fileMap != null) {
                                      setDialogState(() {
                                        dialogReceipts.add(fileMap);
                                      });
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.attach_file,
                                    size: 16,
                                    color: primaryTheme,
                                  ),
                                  label: Text(
                                    "Attach Receipt File",
                                    style: outfitMedium(
                                      fontSize: 13,
                                      color: primaryTheme,
                                    ),
                                  ),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: primaryTheme,
                                    side: const BorderSide(color: primaryTheme),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 10,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Divider(height: 1),
                        Padding(
                          padding: const EdgeInsets.all(16),
                          child: Obx(() {
                            final saving = widget.ctrl.isExpensesLoading.value;
                            return Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton(
                                  onPressed: saving
                                      ? null
                                      : () => Navigator.of(ctx).pop(),
                                  child: Text(
                                    "Cancel",
                                    style: outfitRegular(
                                      fontSize: 14,
                                      color: widget.theme.MsecondaryText,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                ElevatedButton(
                                  onPressed: saving
                                      ? null
                                      : () async {
                                          if (formKey.currentState
                                                  ?.validate() ??
                                              false) {
                                            final amt =
                                                double.tryParse(
                                                  amountController.text,
                                                ) ??
                                                0.0;
                                            final catObj = widget
                                                .ctrl
                                                .expenseCategories
                                                .firstWhereOrNull(
                                                  (c) =>
                                                      c['name'] ==
                                                      selectedCategory,
                                                );
                                            final categoryId = catObj != null
                                                ? catObj['id'].toString()
                                                : selectedCategory;

                                            await widget.ctrl.saveExpense(
                                              expenseId: isEditing
                                                  ? editingExpense['id']
                                                  : null,
                                              amount: amt,
                                              categoryId: categoryId,
                                              categoryName: selectedCategory,
                                              description: descController.text
                                                  .trim(),
                                              supplier: supplierController.text
                                                  .trim(),
                                              notes: notesController.text
                                                  .trim(),
                                              incurredAt: incurredAt,
                                              localReceipts: dialogReceipts,
                                            );
                                            if (Navigator.of(ctx).canPop()) {
                                              Navigator.of(ctx).pop();
                                            }
                                          }
                                        },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: primary,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                  ),
                                  child: saving
                                      ? const SizedBox(
                                          width: 16,
                                          height: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : Text(
                                          isEditing
                                              ? "Save Changes"
                                              : "Add Expense",
                                          style: outfitMedium(
                                            fontSize: 14,
                                            color: Colors.white,
                                          ),
                                        ),
                                ),
                              ],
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

  Widget _buildSummaryMetrics(List<Map<String, dynamic>> filtered) {
    final double jobValue = widget.job.totalAmount > 0
        ? widget.job.totalAmount.toDouble()
        : 0.0;
    final double totalExpenses = filtered.fold(
      0.0,
      (sum, exp) => sum + (double.tryParse(exp['amount'].toString()) ?? 0.0),
    );
    final double currentProfit = jobValue - totalExpenses;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: widget.theme.McardBackground,
        border: Border.all(color: widget.theme.MstrokeColor),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Expense Summary',
            style: outfitBold(fontSize: 14, color: widget.theme.MprimaryText),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Job Value',
                style: outfitRegular(
                  fontSize: 13,
                  color: widget.theme.MsecondaryText,
                ),
              ),
              Text(
                '£${jobValue.toStringAsFixed(2)}',
                style: outfitMedium(
                  fontSize: 13,
                  color: widget.theme.MprimaryText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Job Expenses',
                style: outfitRegular(
                  fontSize: 13,
                  color: widget.theme.MsecondaryText,
                ),
              ),
              Text(
                '£${totalExpenses.toStringAsFixed(2)}',
                style: outfitMedium(
                  fontSize: 13,
                  color: widget.theme.MprimaryText,
                ),
              ),
            ],
          ),
          const Divider(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Current Profit',
                style: outfitBold(
                  fontSize: 13,
                  color: widget.theme.MprimaryText,
                ),
              ),
              Text(
                '£${currentProfit.toStringAsFixed(2)}',
                style: outfitBold(
                  fontSize: 13,
                  color: currentProfit < 0
                      ? Colors.red
                      : (currentProfit > 0
                            ? Colors.green
                            : widget.theme.MprimaryText),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLegacyReceipts() {
    final receipts = widget.ctrl.legacyReceipts;
    if (receipts.isEmpty) return const SizedBox.shrink();

    final isDark = widget.theme.isDarkMode;
    final bg = isDark ? const Color(0xFF2C2517) : const Color(0xFFFFFBEB);
    final border = isDark ? const Color(0xFF45361A) : const Color(0xFFFEF3C7);
    final text = isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E);
    final subText = isDark ? const Color(0xFFF59E0B) : const Color(0xFFB45309);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bg,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Legacy Receipts', style: outfitBold(fontSize: 14, color: text)),
          const SizedBox(height: 4),
          Text(
            'Uploaded before the Expenses feature. Preserved for historical purposes.',
            style: outfitRegular(fontSize: 12, color: subText),
          ),
          const SizedBox(height: 12),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: receipts.length,
            itemBuilder: (context, index) {
              final rec = receipts[index];
              final fileName = rec['fileName']?.toString() ?? 'Receipt';
              final fileType = rec['fileType']?.toString() ?? '';
              final isImg =
                  fileType.startsWith('image/') ||
                  [
                    'jpg',
                    'jpeg',
                    'png',
                    'gif',
                  ].any((ext) => fileName.toLowerCase().endsWith(ext));
              final isPdf =
                  fileType == 'application/pdf' ||
                  fileName.toLowerCase().endsWith('.pdf');

              return Card(
                color: widget.theme.McardBackground,
                margin: const EdgeInsets.symmetric(vertical: 4),
                child: ListTile(
                  leading: isImg
                      ? GestureDetector(
                          onTap: () =>
                              _viewReceiptImage(rec['url'] ?? '', fileName),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: CachedNetworkImage(
                              imageUrl: rec['url'] ?? '',
                              width: 44,
                              height: 44,
                              fit: BoxFit.cover,
                            ),
                          ),
                        )
                      : Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.red.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Icon(
                            Icons.picture_as_pdf,
                            color: Colors.red,
                          ),
                        ),
                  title: Text(
                    fileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: outfitMedium(
                      fontSize: 13,
                      color: widget.theme.MprimaryText,
                    ),
                  ),
                  subtitle: Text(
                    widget.ctrl.formatFileSize(rec['fileSize'] ?? 0),
                    style: outfitRegular(
                      fontSize: 11,
                      color: widget.theme.MsecondaryText,
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isImg)
                        IconButton(
                          icon: const Icon(Icons.visibility_outlined, size: 20),
                          onPressed: () =>
                              _viewReceiptImage(rec['url'] ?? '', fileName),
                        ),
                      if (isPdf)
                        IconButton(
                          icon: const Icon(Icons.open_in_new, size: 20),
                          onPressed: () async {
                            try {
                              await launchUrl(
                                Uri.parse(rec['url'] ?? ''),
                                mode: LaunchMode.externalApplication,
                              );
                            } catch (_) {}
                          },
                        ),
                      IconButton(
                        icon: const Icon(Icons.download_outlined, size: 20),
                        onPressed: () async {
                          try {
                            await launchUrl(
                              Uri.parse(rec['url'] ?? ''),
                              mode: LaunchMode.externalApplication,
                            );
                          } catch (_) {}
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final expensesList = widget.ctrl.jobExpenses;
      final isLocked =
          widget.job.status.toLowerCase() == 'completed' ||
          widget.job.status.toLowerCase() == 'completed_payment';
      final filtered = widget.ctrl.filteredExpenses;

      return SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 12,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.receipt_long_outlined,
                      color: primaryTheme,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Job Expenses',
                      style: outfitBold(
                        fontSize: 16,
                        color: widget.theme.MprimaryText,
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.end,
                  children: [
                    if (!isLocked)
                      OutlinedButton.icon(
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (_) => ManageCategoriesDialog(
                              tenantId: AppPreferences.getTenantId() ?? '',
                              expenseCategories: widget.ctrl.expenseCategories,
                              expenses: widget.ctrl.jobExpenses.toList(),
                              onRefresh: () async =>
                                  await widget.ctrl.loadExpenseCategories(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.sell_outlined, size: 16),
                        label: Text(
                          'Manage Categories',
                          style: outfitMedium(
                            fontSize: 13,
                            color: widget.theme.MsecondaryText,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: widget.theme.MsecondaryText,
                          side: BorderSide(color: widget.theme.MstrokeColor),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                      ),
                    ElevatedButton.icon(
                      onPressed: isLocked ? null : () => _showExpenseDialog(),
                      icon: const Icon(Icons.add, size: 16),
                      label: Text(
                        'Add Expense',
                        style: outfitMedium(fontSize: 13, color: Colors.white),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  flex: 7,
                  child: TextField(
                    controller: _searchCtrl,
                    style: outfitRegular(
                      fontSize: 13,
                      color: widget.theme.MprimaryText,
                    ),
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.search, size: 20),
                      hintText: 'Search expenses...',
                      hintStyle: outfitRegular(
                        fontSize: 13,
                        color: widget.theme.MsecondaryText,
                      ),
                      filled: true,
                      fillColor: widget.theme.McardBackground,
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(
                          color: widget.theme.MstrokeColor,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(
                          color: primaryTheme,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 5,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: widget.theme.McardBackground,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: widget.theme.MstrokeColor),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: widget.ctrl.expenseCategoryFilter.value.isEmpty
                            ? null
                            : widget.ctrl.expenseCategoryFilter.value,
                        hint: Text(
                          'All Categories',
                          style: outfitMedium(
                            fontSize: 13,
                            color: widget.theme.MprimaryText,
                          ),
                        ),
                        dropdownColor: widget.theme.McardBackground,
                        icon: Icon(
                          Icons.arrow_drop_down,
                          color: widget.theme.MsecondaryText,
                        ),
                        isExpanded: true,
                        style: outfitMedium(
                          fontSize: 13,
                          color: widget.theme.MprimaryText,
                        ),
                        items: [
                          DropdownMenuItem<String>(
                            value: null,
                            child: Text(
                              'All Categories',
                              style: outfitMedium(
                                fontSize: 13,
                                color: widget.theme.MprimaryText,
                              ),
                            ),
                          ),
                          ...availableCategories.map((cat) {
                            return DropdownMenuItem<String>(
                              value: cat,
                              child: Text(
                                cat,
                                style: outfitMedium(
                                  fontSize: 13,
                                  color: widget.theme.MprimaryText,
                                ),
                              ),
                            );
                          }),
                        ],
                        onChanged: (val) {
                          widget.ctrl.expenseCategoryFilter.value = val ?? '';
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (widget.ctrl.isOwner.value) _buildSummaryMetrics(filtered),
            _buildLegacyReceipts(),
            if (widget.ctrl.isExpensesLoading.value)
              const Center(
                child: CircularProgressIndicator(color: primaryTheme),
              )
            else if (expensesList.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 48,
                  horizontal: 24,
                ),
                decoration: BoxDecoration(
                  color: widget.theme.McardBackground,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: widget.theme.MstrokeColor),
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        size: 56,
                        color: widget.theme.MsecondaryText.withOpacity(0.3),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No expenses yet',
                        style: outfitBold(
                          fontSize: 16,
                          color: widget.theme.MprimaryText,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'No expenses have been added to this job yet.',
                        textAlign: TextAlign.center,
                        style: outfitRegular(
                          fontSize: 13,
                          color: widget.theme.MsecondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else if (filtered.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 48,
                  horizontal: 24,
                ),
                decoration: BoxDecoration(
                  color: widget.theme.McardBackground,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: widget.theme.MstrokeColor),
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.search,
                        size: 56,
                        color: widget.theme.MsecondaryText.withOpacity(0.3),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No matching expenses',
                        style: outfitBold(
                          fontSize: 16,
                          color: widget.theme.MprimaryText,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'No expenses match your search criteria.',
                        textAlign: TextAlign.center,
                        style: outfitRegular(
                          fontSize: 13,
                          color: widget.theme.MsecondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final exp = filtered[index];
                  final color = _getCategoryColor(
                    exp['categoryName'] ?? '',
                    widget.theme.isDarkMode,
                  );
                  final receipts = List<Map<String, dynamic>>.from(
                    exp['receipts'] ?? [],
                  );
                  final isExpanded = _expandedReceipts[exp['id']] ?? false;
                  final visibleReceipts = isExpanded
                      ? receipts
                      : receipts.take(3).toList();
                  final hiddenCount = receipts.length - 3;
                  final double amt =
                      double.tryParse(exp['amount'].toString()) ?? 0.0;
                  final canEdit =
                      !isLocked &&
                      (widget.ctrl.isOwner.value ||
                          exp['createdBy'] == widget.ctrl.currentUid);

                  return Card(
                    color: widget.theme.McardBackground,
                    elevation: 0,
                    margin: const EdgeInsets.only(bottom: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: widget.theme.MstrokeColor),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Wrap(
                                      spacing: 8,
                                      runSpacing: 4,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.blue.withOpacity(0.1),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Text(
                                            exp['expenseReference'] ?? 'EXP',
                                            style: outfitMedium(
                                              fontSize: 11,
                                              color: widget.theme.isDarkMode
                                                  ? Colors.blue.shade300
                                                  : Colors.blue.shade800,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: color.bg,
                                            border: Border.all(
                                              color: color.border,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: Text(
                                            exp['categoryName'] ??
                                                'Uncategorised',
                                            style: outfitMedium(
                                              fontSize: 11,
                                              color: color.text,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      exp['description'] ?? '',
                                      style: outfitBold(
                                        fontSize: 15,
                                        color: widget.theme.MprimaryText,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Wrap(
                                      spacing: 12,
                                      runSpacing: 4,
                                      children: [
                                        if (exp['supplier'] != null &&
                                            exp['supplier']
                                                .toString()
                                                .isNotEmpty)
                                          Text(
                                            exp['supplier'],
                                            style: outfitRegular(
                                              fontSize: 12,
                                              color:
                                                  widget.theme.MsecondaryText,
                                            ),
                                          ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.calendar_today,
                                              size: 12,
                                              color:
                                                  widget.theme.MsecondaryText,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              widget.ctrl.formatIncurredDate(
                                                exp['incurredAt'],
                                              ),
                                              style: outfitRegular(
                                                fontSize: 12,
                                                color:
                                                    widget.theme.MsecondaryText,
                                              ),
                                            ),
                                          ],
                                        ),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.person_outline,
                                              size: 12,
                                              color:
                                                  widget.theme.MsecondaryText,
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              exp['createdByName'] ?? 'Unknown',
                                              style: outfitRegular(
                                                fontSize: 12,
                                                color:
                                                    widget.theme.MsecondaryText,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                    if (exp['notes'] != null &&
                                        exp['notes'].toString().isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Icon(
                                            Icons.notes,
                                            size: 14,
                                            color: widget.theme.MsecondaryText
                                                .withOpacity(0.6),
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              exp['notes'],
                                              style:
                                                  outfitRegular(
                                                    fontSize: 13,
                                                    color: widget
                                                        .theme
                                                        .MsecondaryText,
                                                  ).copyWith(
                                                    fontStyle: FontStyle.italic,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '£${amt.toStringAsFixed(2)}',
                                    style: outfitBold(
                                      fontSize: 18,
                                      color: widget.theme.MprimaryText,
                                    ),
                                  ),
                                  if (canEdit)
                                    PopupMenuButton<String>(
                                      icon: Icon(
                                        Icons.more_vert,
                                        color: widget.theme.MsecondaryText,
                                      ),
                                      color: widget.theme.McardBackground,
                                      onSelected: (action) {
                                        if (action == 'edit') {
                                          _showExpenseDialog(
                                            editingExpense: exp,
                                          );
                                        } else if (action == 'archive') {
                                          _showArchiveConfirmation(exp);
                                        }
                                      },
                                      itemBuilder: (ctx) => [
                                        PopupMenuItem(
                                          value: 'edit',
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.edit_outlined,
                                                size: 16,
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                'Edit',
                                                style: outfitRegular(
                                                  fontSize: 13,
                                                  color:
                                                      widget.theme.MprimaryText,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        if (widget.ctrl.isOwner.value)
                                          PopupMenuItem(
                                            value: 'archive',
                                            child: Row(
                                              children: [
                                                const Icon(
                                                  Icons.archive_outlined,
                                                  color: Colors.red,
                                                  size: 16,
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  'Archive',
                                                  style: outfitRegular(
                                                    fontSize: 13,
                                                    color: Colors.red,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),
                                ],
                              ),
                            ],
                          ),
                          if (receipts.isNotEmpty) ...[
                            const Divider(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                ...visibleReceipts.map((rec) {
                                  final fileName =
                                      rec['fileName']?.toString() ?? 'Receipt';
                                  final fileType =
                                      rec['fileType']?.toString() ?? '';
                                  final isImg =
                                      fileType.startsWith('image/') ||
                                      ['jpg', 'jpeg', 'png', 'gif'].any(
                                        (ext) => fileName
                                            .toLowerCase()
                                            .endsWith(ext),
                                      );
                                  final isPdf =
                                      fileType == 'application/pdf' ||
                                      fileName.toLowerCase().endsWith('.pdf');

                                  if (isImg) {
                                    return GestureDetector(
                                      onTap: () => _viewReceiptImage(
                                        rec['url'] ?? '',
                                        fileName,
                                      ),
                                      child: Container(
                                        width: 60,
                                        height: 60,
                                        decoration: BoxDecoration(
                                          border: Border.all(
                                            color: widget.theme.MstrokeColor,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                          child: CachedNetworkImage(
                                            imageUrl: rec['url'] ?? '',
                                            fit: BoxFit.cover,
                                            placeholder: (_, __) => Container(
                                              color: Colors.grey.withOpacity(
                                                0.1,
                                              ),
                                            ),
                                            errorWidget: (_, __, ___) =>
                                                const Icon(
                                                  Icons.broken_image,
                                                  size: 20,
                                                ),
                                          ),
                                        ),
                                      ),
                                    );
                                  }

                                  return Container(
                                    width: 140,
                                    height: 60,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: widget.theme.MprimaryBackground,
                                      border: Border.all(
                                        color: widget.theme.MstrokeColor,
                                      ),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          isPdf
                                              ? Icons.picture_as_pdf
                                              : Icons.insert_drive_file,
                                          color: isPdf
                                              ? Colors.red
                                              : widget.theme.MsecondaryText,
                                          size: 24,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                fileName,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: outfitMedium(
                                                  fontSize: 11,
                                                  color:
                                                      widget.theme.MprimaryText,
                                                ),
                                              ),
                                              Text(
                                                widget.ctrl.formatFileSize(
                                                  rec['fileSize'] ?? 0,
                                                ),
                                                style: outfitRegular(
                                                  fontSize: 9,
                                                  color: widget
                                                      .theme
                                                      .MsecondaryText,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        GestureDetector(
                                          onTap: () async {
                                            try {
                                              await launchUrl(
                                                Uri.parse(rec['url'] ?? ''),
                                                mode: LaunchMode
                                                    .externalApplication,
                                              );
                                            } catch (_) {}
                                          },
                                          child: Icon(
                                            Icons.download_outlined,
                                            size: 16,
                                            color: widget.theme.MsecondaryText,
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                                if (hiddenCount > 0)
                                  GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _expandedReceipts[exp['id']] = true;
                                      });
                                    },
                                    child: Container(
                                      width: 60,
                                      height: 60,
                                      decoration: BoxDecoration(
                                        color: widget.theme.MprimaryBackground,
                                        border: Border.all(
                                          color: widget.theme.MstrokeColor,
                                          style: BorderStyle.solid,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Center(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            const Icon(Icons.add, size: 16),
                                            Text(
                                              '+$hiddenCount',
                                              style: outfitMedium(fontSize: 10),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                if (isExpanded)
                                  GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _expandedReceipts[exp['id']] = false;
                                      });
                                    },
                                    child: Container(
                                      height: 60,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                      decoration: BoxDecoration(
                                        color: widget.theme.MprimaryBackground,
                                        border: Border.all(
                                          color: widget.theme.MstrokeColor,
                                        ),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Center(
                                        child: Text(
                                          'Show less',
                                          style: outfitMedium(
                                            fontSize: 11,
                                            color: widget.theme.MsecondaryText,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      );
    });
  }
}

// ── Service Tab ─────────────────────────────────────────────────────────────
class _ServiceTab extends StatelessWidget {
  final HomeJobModel job;
  final ThemeConfig theme;

  const _ServiceTab({required this.job, required this.theme});

  @override
  Widget build(BuildContext context) {
    if (!job.showDescriptionToEmployees) {
      return Center(
        child: Text(
          'Service description is hidden.',
          style: outfitMedium(fontSize: 14, color: theme.MsecondaryText),
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Icon(
              Icons.assignment_outlined,
              size: 20,
              color: theme.MprimaryText,
            ),
            const SizedBox(width: 8),
            Text(
              'Service Description',
              style: outfitMedium(fontSize: 16, color: theme.MprimaryText),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.MstrokeColor),
          ),
          child: Text(
            job.description.isNotEmpty
                ? job.description
                : 'No description provided.',
            style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
          ),
        ),
      ],
    );
  }
}
