import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/job_details_controller.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/views/job/bottom_sheet/DeleteJobBottomSheet.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class RecurringJobsTabView extends StatefulWidget {
  const RecurringJobsTabView({super.key});

  @override
  State<RecurringJobsTabView> createState() => _RecurringJobsTabViewState();
}

class _RecurringJobsTabViewState extends State<RecurringJobsTabView> {
  final TextEditingController _searchController = TextEditingController();
  final RxString _query = ''.obs;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Helper to resolve employee name from ID
  String _resolveEmployeeName(String empId, JobDetailsController c) {
    if (empId.isEmpty) return 'Unknown';

    // Check standard employees list
    for (final emp in c.employees) {
      if (emp['id'] == empId) {
        return (emp['name'] ??
                emp['displayName'] ??
                emp['firstName'] ??
                'Unknown')
            .toString();
      }
    }

    // Fallback: Check if it's the current logged-in user
    final currentUserId = AppPreferences.getUserId();
    if (currentUserId != null && currentUserId == empId) {
      final name = AppPreferences.getDisplayName();
      if (name != null && name.isNotEmpty) return name;
    }

    // Fallback: Check tenant owner
    if (c.tenantData.isNotEmpty) {
      final ownerId = c.tenantData['ownerId']?.toString();
      if (ownerId == empId) {
        return (c.tenantData['ownerName'] ?? 'Owner').toString();
      }
    }

    // Final fallback, just use ID
    return empId;
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.find<JobDetailsController>();
    final theme = ThemeConfig(context);

    return Obx(() {
      if (c.recurringJobsLoading.value && c.recurringSeriesJobs.isEmpty) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.all(32.0),
            child: CircularProgressIndicator(),
          ),
        );
      }

      final query = _query.value.toLowerCase().trim();
      final allJobs = c.recurringSeriesJobs;
      final filtered = query.isEmpty
          ? allJobs.toList()
          : allJobs.where((j) {
              final dateStr = j.scheduledAt != null
                  ? DateFormat(
                      'd MMM yyyy',
                    ).format(j.scheduledAt!).toLowerCase()
                  : '';
              final timeStr = j.scheduledAt != null
                  ? DateFormat('HH:mm').format(j.scheduledAt!).toLowerCase()
                  : '';

              final statusStr = j.status.replaceAll('_', ' ').toLowerCase();

              // Map assigned IDs to names for searching
              final assignedNames = (j.assignedEmployees ?? [])
                  .map(
                    (empId) =>
                        _resolveEmployeeName(empId.toString(), c).toLowerCase(),
                  )
                  .toList();

              return j.jobReference.toLowerCase().contains(query) ||
                  statusStr.contains(query) ||
                  dateStr.contains(query) ||
                  timeStr.contains(query) ||
                  j.title.toLowerCase().contains(query) ||
                  j.id.toLowerCase().contains(query) ||
                  assignedNames.any((name) => name.contains(query));
            }).toList();

      return SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header Card ──────────────────────────────────────────────────
            Container(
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
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.repeat,
                          color: primary,
                          size: 18,
                        ),
                      ),
                      12.width,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Recurring Jobs',
                              style: AppStyle.tx14W4001111.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: theme.MprimaryText,
                              ),
                            ),
                            4.height,
                            Text(
                              'All occurrences in this recurring series.',
                              style: AppStyle.tx14W4001111.copyWith(
                                fontSize: 13,
                                color: theme.MsecondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (c.recurringJobsLoading.value)
                        const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: primary,
                          ),
                        ),
                    ],
                  ),
                  14.height,
                  // ── Search Bar ─────────────────────────────────────────
                  TextField(
                    controller: _searchController,
                    onChanged: (v) => _query.value = v,
                    style: TextStyle(color: theme.MprimaryText, fontSize: 14),
                    decoration: InputDecoration(
                      hintText:
                          'Search by date, job reference, status, or employee...',
                      hintStyle: TextStyle(
                        color: theme.MsecondaryText,
                        fontSize: 13,
                      ),
                      prefixIcon: Icon(
                        Icons.search,
                        color: theme.MsecondaryText,
                        size: 20,
                      ),
                      suffixIcon: Obx(
                        () => _query.value.isNotEmpty
                            ? GestureDetector(
                                onTap: () {
                                  _searchController.clear();
                                  _query.value = '';
                                },
                                child: Icon(
                                  Icons.close,
                                  color: theme.MsecondaryText,
                                  size: 18,
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      filled: true,
                      fillColor: theme.MprimaryBackground,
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
                        borderSide: const BorderSide(
                          color: primary,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            16.height,

            // ── Job List ──────────────────────────────────────────────────
            if (filtered.isEmpty)
              _EmptyState(theme: theme, hasQuery: query.isNotEmpty)
            else
              ...filtered.asMap().entries.map((entry) {
                final job = entry.value;
                // Map employee IDs to their real names for the avatars
                final employeeNames = (job.assignedEmployees ?? [])
                    .map((e) => _resolveEmployeeName(e.toString(), c))
                    .toList();

                return _RecurringJobRow(
                  job: job,
                  employeeNames: employeeNames,
                  isCurrentJob: job.id == c.jobId.value,
                  theme: theme,
                  isLast: entry.key == filtered.length - 1,
                  onDelete: () => _confirmDelete(context, job, c, theme),
                );
              }),
          ],
        ),
      );
    });
  }

  void _confirmDelete(
    BuildContext context,
    HomeJobModel job,
    JobDetailsController c,
    ThemeConfig theme,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DeleteJobBottomSheet(
        jobName: job.jobReference.isNotEmpty ? job.jobReference : job.title,
        isRecurring: true, // It's part of a series
        onConfirm: () async {
          // Single occurrence deletion
          try {
            await c.deleteJobById(job.id);
            c.recurringSeriesJobs.removeWhere((j) => j.id == job.id);
            // If the user deleted the currently active job, pop back to jobs list
            if (job.id == c.jobId.value) {
              Get.until((route) => route.settings.name == Routes.mainNav);
            }
          } catch (e) {
            debugPrint('Delete occurrence error: $e');
          }
        },
        onConfirmSeries: () async {
          Get.back(); // Dismiss current bottom sheet
          c.deleteJob(
            job,
          ); // Triggers the controller's deletion flow which handles full series cleanup
        },
      ),
    );
  }
}

// ── Individual Row ─────────────────────────────────────────────────────────────
class _RecurringJobRow extends StatelessWidget {
  final HomeJobModel job;
  final List<String> employeeNames;
  final bool isCurrentJob;
  final ThemeConfig theme;
  final bool isLast;
  final VoidCallback onDelete;

  const _RecurringJobRow({
    required this.job,
    required this.employeeNames,
    required this.isCurrentJob,
    required this.theme,
    required this.isLast,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final status = job.status.toLowerCase();

    // Formatting: e.g. "18 Sept 2026 02:10"
    final dateLabel = job.scheduledAt != null
        ? DateFormat('d MMM yyyy').format(job.scheduledAt!)
        : 'No date';
    final timeLabel = job.scheduledAt != null
        ? DateFormat('HH:mm').format(job.scheduledAt!)
        : '';

    return GestureDetector(
      onTap: () {
        if (!isCurrentJob && job.id.isNotEmpty) {
          // Seamlessly load the new occurrence in the current screen
          final c = Get.find<JobDetailsController>();
          c.fetchJobDetails(job.id);
          c.selectedTab.value = 'Details';
        }
      },
      child: Container(
        margin: EdgeInsets.only(bottom: isLast ? 0 : 8),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isCurrentJob
              ? primary.withValues(alpha: 0.06)
              : theme.McardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isCurrentJob
                ? primary.withValues(alpha: 0.3)
                : theme.MstrokeColor,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Row with Date, Time, and Job Reference Pill
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        '$dateLabel $timeLabel'.trim(),
                        style: AppStyle.tx14W4001111.copyWith(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: theme.MprimaryText,
                        ),
                      ),
                      if (job.jobReference.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: theme.isDarkMode
                                ? Colors.white.withValues(alpha: 0.1)
                                : Colors.black.withValues(alpha: 0.05),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            job.jobReference,
                            style: AppStyle.tx14W4001111.copyWith(
                              fontSize: 11,
                              color: theme.MsecondaryText,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (employeeNames.isNotEmpty) ...[
                    8.height,
                    _EmployeeAvatars(names: employeeNames),
                  ],
                ],
              ),
            ),
            8.width,
            // Badges & Actions
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _StatusBadge(status: status),
                    if (isCurrentJob) ...[4.width, _CurrentBadge()],
                  ],
                ),
                8.height,
                GestureDetector(
                  onTap: onDelete,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.red.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(
                      Icons.delete_outline,
                      color: Colors.red,
                      size: 16,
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
}

// ── Overlapping Employee Avatars ──────────────────────────────────────────────
class _EmployeeAvatars extends StatelessWidget {
  final List<String> names;
  const _EmployeeAvatars({required this.names});

  String _initials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }

  Color _avatarColor(String name) {
    const colors = [
      Color(0xFF6366F1),
      Color(0xFF22D3EE),
      Color(0xFF10B981),
      Color(0xFFF59E0B),
      Color(0xFFEF4444),
      Color(0xFF8B5CF6),
    ];
    return colors[name.hashCode.abs() % colors.length];
  }

  @override
  Widget build(BuildContext context) {
    final maxToShow = 3;
    final showPlusBadge = names.length > maxToShow;
    final displayNames = names.take(maxToShow).toList();
    final remaining = names.length - maxToShow;

    // We use a Stack to achieve the overlapping effect
    final avatarSize = 24.0;
    final overlap = 6.0;

    int totalItems = displayNames.length + (showPlusBadge ? 1 : 0);
    double containerWidth =
        (totalItems * avatarSize) - ((totalItems - 1) * overlap);

    return SizedBox(
      height: avatarSize,
      width: containerWidth,
      child: Stack(
        children: [
          for (int i = 0; i < displayNames.length; i++)
            Positioned(
              left: i * (avatarSize - overlap),
              child: Container(
                width: avatarSize,
                height: avatarSize,
                decoration: BoxDecoration(
                  color: _avatarColor(displayNames[i]),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                alignment: Alignment.center,
                child: Text(
                  _initials(displayNames[i]),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          if (showPlusBadge)
            Positioned(
              left: displayNames.length * (avatarSize - overlap),
              child: Container(
                width: avatarSize,
                height: avatarSize,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 1.5),
                ),
                alignment: Alignment.center,
                child: Text(
                  '+$remaining',
                  style: const TextStyle(
                    color: Colors.black87,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Status Badge ──────────────────────────────────────────────────────────────
class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color textColor;
    String label;

    switch (status) {
      case 'completed':
      case 'complete':
        bg = const Color(0xFFDCFCE7);
        textColor = const Color(0xFF15803D);
        label = 'Completed';
        break;
      case 'cancelled':
        bg = const Color(0xFFFEE2E2);
        textColor = const Color(0xFFDC2626);
        label = 'Cancelled';
        break;
      case 'in_progress':
      case 'in progress':
        bg = const Color(0xFFFEF3C7);
        textColor = const Color(0xFFD97706);
        label = 'In Progress';
        break;
      case 'waiting':
        bg = const Color(0xFFEDE9FE);
        textColor = const Color(0xFF7C3AED);
        label = 'Waiting';
        break;
      case 'scheduled':
        bg = const Color(0xFFDBEAFE);
        textColor = const Color(0xFF1D4ED8);
        label = 'Scheduled';
        break;
      case 'created':
      default:
        bg = const Color(0xFFF1F5F9);
        textColor = const Color(0xFF64748B);
        final displayStatus = status.replaceAll('_', ' ');
        label = displayStatus.isNotEmpty
            ? '${displayStatus[0].toUpperCase()}${displayStatus.substring(1)}'
            : 'Unknown';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: textColor,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// ── Current Badge ─────────────────────────────────────────────────────────────
class _CurrentBadge extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF1D4ED8),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Text(
        'Current',
        style: TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

// ── Empty State ───────────────────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final ThemeConfig theme;
  final bool hasQuery;
  const _EmptyState({required this.theme, required this.hasQuery});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.repeat, color: primary, size: 32),
            ),
            16.height,
            Text(
              hasQuery
                  ? 'No occurrences match your search'
                  : 'No occurrences found',
              style: AppStyle.tx14W4001111.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: theme.MprimaryText,
              ),
            ),
            8.height,
            Text(
              hasQuery
                  ? 'Try a different search term.'
                  : 'There are no other jobs in this recurring series.',
              textAlign: TextAlign.center,
              style: AppStyle.tx14W4001111.copyWith(
                color: theme.MsecondaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
