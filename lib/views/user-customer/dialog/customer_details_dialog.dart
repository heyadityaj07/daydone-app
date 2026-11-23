import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../configure/color.dart';
import '../../../configure/frontfamily.dart';
import '../../../configure/theme_helper.dart';
import '../../../model/customer_model.dart';
import '../../../model/enquiry_model.dart';
import '../../../offlinedata/sharepreferencedata.dart';
import '../../../routes/routes.dart';

class CustomerDetailsDialog extends StatefulWidget {
  final Customer customer;
  final EnquiryModel? enquiry;

  const CustomerDetailsDialog({
    super.key,
    required this.customer,
    this.enquiry,
  });

  @override
  State<CustomerDetailsDialog> createState() => _CustomerDetailsDialogState();
}

class _CustomerDetailsDialogState extends State<CustomerDetailsDialog> {
  int _activeTabIndex = 0; // 0: Details, 1: Maintenance
  late Future<List<Map<String, dynamic>>> _recentJobsFuture;
  late Future<Map<String, dynamic>> _maintenanceSummaryFuture;

  @override
  void initState() {
    super.initState();
    _recentJobsFuture = _fetchRecentJobs();
    _maintenanceSummaryFuture = _fetchMaintenanceSummary();
  }

  Future<List<Map<String, dynamic>>> _fetchRecentJobs() async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return [];

    try {
      final snap = await FirebaseFirestore.instance
          .collection('jobs')
          .where('tenantId', isEqualTo: tenantId)
          .where('customerId', isEqualTo: widget.customer.id)
          .limit(20)
          .get();

      final list = snap.docs.map((doc) {
        final data = doc.data();

        // Check if job is a site visit
        final bool isSiteVisit =
            data['isSiteVisit'] == true ||
            data['jobKind'] == 'site_visit' ||
            data['jobType'] == 'site_visit' ||
            data['type'] == 'site_visit' ||
            (data['status']?.toString().toLowerCase() == 'site visit') ||
            (data['title']?.toString().toLowerCase() == 'site visit');

        final String rawJobId = (data['jobId'] ?? '').toString().trim();
        final String rawTitle = (data['title'] ?? '').toString().trim();
        final String rawName = (data['name'] ?? '').toString().trim();
        final String rawRef = (data['jobReference'] ?? '').toString().trim();

        // Mirrors Web React: {job.jobId || job.title || job.name || (isSiteVisit ? 'Site Visit' : 'Unnamed Job')}
        String resolvedTitle;
        if (isSiteVisit) {
          if (rawTitle.isNotEmpty && rawTitle.toLowerCase() == 'site visit') {
            resolvedTitle = 'Site Visit';
          } else if (rawJobId.isNotEmpty &&
              rawJobId.toLowerCase() != 'site visit') {
            resolvedTitle = rawJobId;
          } else if (rawRef.isNotEmpty &&
              !rawRef.startsWith('JOB-') &&
              rawRef.toLowerCase() != 'site visit') {
            resolvedTitle = rawRef;
          } else if (rawTitle.isNotEmpty && rawTitle != 'Job') {
            resolvedTitle = rawTitle;
          } else {
            resolvedTitle = 'Site Visit';
          }
        } else {
          if (rawJobId.isNotEmpty) {
            resolvedTitle = rawJobId;
          } else if (rawTitle.isNotEmpty) {
            resolvedTitle = rawTitle;
          } else if (rawName.isNotEmpty) {
            resolvedTitle = rawName;
          } else if (rawRef.isNotEmpty) {
            resolvedTitle = rawRef;
          } else {
            resolvedTitle = 'Unnamed Job';
          }
        }

        return {
          'id': doc.id,
          'title': resolvedTitle,
          'status': (data['status'] ?? 'Pending').toString().trim(),
          'createdAt': data['createdAt'] is Timestamp
              ? (data['createdAt'] as Timestamp).toDate()
              : (data['scheduledAt'] is Timestamp
                    ? (data['scheduledAt'] as Timestamp).toDate()
                    : null),
        };
      }).toList();

      // Sort by createdAt descending in memory (mirrors web's orderBy('createdAt', 'desc'))
      list.sort((a, b) {
        final aDate = a['createdAt'] as DateTime?;
        final bDate = b['createdAt'] as DateTime?;
        if (aDate == null && bDate == null) return 0;
        if (aDate == null) return 1;
        if (bDate == null) return -1;
        return bDate.compareTo(aDate);
      });

      // Limit to 3 items, matching Web's limit(3)
      return list.take(3).toList();
    } catch (e) {
      debugPrint('Error fetching recent jobs: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>> _fetchMaintenanceSummary() async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      return {'count': 0, 'active': 0, 'booking': null};
    }

    int count = 0;
    int active = 0;
    Map<String, dynamic>? booking;

    // Check if enquiry has a maintenance reminder preference
    if (widget.enquiry != null) {
      try {
        final enqDoc = await FirebaseFirestore.instance
            .collection('enquiries')
            .doc(widget.enquiry!.id)
            .get();
        if (enqDoc.exists && enqDoc.data()?['maintenance'] != null) {
          booking = Map<String, dynamic>.from(enqDoc.data()!['maintenance']);
        }
      } catch (e) {
        debugPrint('Error fetching enquiry maintenance: $e');
      }
    }

    try {
      var snap = await FirebaseFirestore.instance
          .collection('customerMaintenanceConfigurations')
          .where('customerId', isEqualTo: widget.customer.id)
          .get();

      if (snap.docs.isEmpty) {
        snap = await FirebaseFirestore.instance
            .collection('maintenanceConfigurations')
            .where('customerId', isEqualTo: widget.customer.id)
            .get();
      }

      count = snap.docs.length;
      active = snap.docs.where((d) => d.data()['enabled'] == true).length;
    } catch (_) {
      try {
        final snap = await FirebaseFirestore.instance
            .collection('maintenanceReminders')
            .where('customerId', isEqualTo: widget.customer.id)
            .get();
        count = snap.docs.length;
        active = snap.docs
            .where((d) => d.data()['status'] != 'archived')
            .length;
      } catch (_) {}
    }

    return {'count': count, 'active': active, 'booking': booking};
  }

  void _callNumber(String phone) async {
    if (phone.isEmpty) return;
    final uri = Uri.parse('tel:$phone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  void _sendEmail(String email) async {
    if (email.isEmpty) return;
    final uri = Uri.parse('mailto:$email');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  Widget _buildStatusBadge(String rawStatus, ThemeConfig theme) {
    final status = rawStatus.isEmpty ? 'Pending' : rawStatus;
    final lower = status.toLowerCase();

    Color bgColor;
    Color textColor;

    if (lower == 'completed') {
      bgColor = theme.isDarkMode
          ? const Color(0xFF064E3B)
          : const Color(0xFFDCFCE7);
      textColor = theme.isDarkMode
          ? const Color(0xFF6EE7B7)
          : const Color(0xFF15803D);
    } else if (lower == 'scheduled') {
      bgColor = theme.isDarkMode
          ? const Color(0xFF1E3A8A)
          : const Color(0xFFDBEAFE);
      textColor = theme.isDarkMode
          ? const Color(0xFF93C5FD)
          : const Color(0xFF1D4ED8);
    } else if (lower == 'waiting') {
      bgColor = theme.isDarkMode
          ? const Color(0xFF581C87)
          : const Color(0xFFF3E8FF);
      textColor = theme.isDarkMode
          ? const Color(0xFFD8B4FE)
          : const Color(0xFF7E22CE);
    } else {
      // Default: e.g. 'created', 'pending'
      bgColor = theme.isDarkMode
          ? Colors.white.withValues(alpha: 0.1)
          : const Color(0xFFF3F4F6);
      textColor = theme.isDarkMode ? Colors.white70 : const Color(0xFF4B5563);
    }

    final String label = status[0].toUpperCase() + status.substring(1);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(label, style: outfitMedium(fontSize: 12, color: textColor)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final customer = widget.customer;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(
          maxWidth: 520,
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 24,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── Header ───────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 20, 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Customer Details',
                    style: outfitBold(fontSize: 22, color: theme.MprimaryText),
                  ),
                  GestureDetector(
                    onTap: () => Get.back(),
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
            ),

            // ─── Tabs: Details | Maintenance ──────────────────────────
            Container(
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: theme.isDarkMode
                        ? darkStrokeColor
                        : const Color(0xFFE5E7EB),
                    width: 1,
                  ),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  _buildTabItem(label: 'Details', index: 0, theme: theme),
                  const SizedBox(width: 8),
                  _buildTabItem(label: 'Maintenance', index: 1, theme: theme),
                ],
              ),
            ),

            // ─── Scrollable Tab Content ───────────────────────────────
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: _activeTabIndex == 0
                    ? _buildDetailsTab(theme, customer)
                    : _buildMaintenanceTab(theme),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabItem({
    required String label,
    required int index,
    required ThemeConfig theme,
  }) {
    final bool isActive = _activeTabIndex == index;
    final Color activeColor = theme.isDarkMode
        ? const Color(0xFF60A5FA)
        : const Color(0xFF2563EB);
    return GestureDetector(
      onTap: () {
        setState(() {
          _activeTabIndex = index;
          if (index == 1) {
            _maintenanceSummaryFuture = _fetchMaintenanceSummary();
          }
        });
      },
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isActive ? activeColor : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontFamily: 'Outfit',
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isActive ? activeColor : theme.MsecondaryText,
          ),
        ),
      ),
    );
  }

  Widget _buildDetailsTab(ThemeConfig theme, Customer customer) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Name
        Text(
          customer.name,
          style: outfitBold(fontSize: 18, color: theme.MprimaryText),
        ),
        const SizedBox(height: 4),

        // Email
        if (customer.email.isNotEmpty)
          GestureDetector(
            onTap: () => _sendEmail(customer.email),
            child: Text(
              customer.email,
              style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
            ),
          ),
        const SizedBox(height: 12),

        // Phone Row
        if (customer.phone.isNotEmpty)
          GestureDetector(
            onTap: () => _callNumber(customer.phone),
            child: Row(
              children: [
                Icon(
                  Icons.phone_outlined,
                  size: 16,
                  color: theme.MsecondaryText,
                ),
                const SizedBox(width: 8),
                Text(
                  customer.phone,
                  style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
                ),
              ],
            ),
          ),

        // Address Row
        if (customer.location.isNotEmpty) ...[
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: theme.MsecondaryText,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  customer.location,
                  style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
                ),
              ),
            ],
          ),
        ],

        const SizedBox(height: 16),

        // ─── Stats Card ───────────────────────────────────────────
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: theme.isDarkMode
                ? darkSecondaryBackground
                : const Color(0xFFF9FAFB),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: theme.isDarkMode
                  ? darkStrokeColor
                  : const Color(0xFFF3F4F6),
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  // Status
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Status',
                          style: outfitRegular(
                            fontSize: 12,
                            color: theme.MsecondaryText,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          customer.status,
                          style: outfitBold(
                            fontSize: 15,
                            color: customer.status.toLowerCase() == 'active'
                                ? const Color(0xFF16A34A)
                                : theme.MprimaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Active Jobs
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Active Jobs',
                          style: outfitRegular(
                            fontSize: 12,
                            color: theme.MsecondaryText,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${customer.activeJobs}',
                          style: outfitBold(
                            fontSize: 15,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  // VAT Exempt
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'VAT Exempt',
                          style: outfitRegular(
                            fontSize: 12,
                            color: theme.MsecondaryText,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          customer.vatExempt ? 'Yes' : 'No',
                          style: outfitBold(
                            fontSize: 15,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // ─── Customer Notes (if present) ─────────────────────────
        if (customer.notes.trim().isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Notes',
            style: outfitTextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: theme.MprimaryText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            customer.notes.trim(),
            style: outfitRegular(fontSize: 13, color: theme.MsecondaryText),
          ),
        ],

        const SizedBox(height: 20),
        Divider(
          color: theme.isDarkMode ? darkStrokeColor : const Color(0xFFE5E7EB),
          height: 1,
        ),
        const SizedBox(height: 18),

        // ─── Recent Jobs ──────────────────────────────────────────
        Text(
          'Recent Jobs',
          style: outfitTextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: theme.MprimaryText,
          ),
        ),
        const SizedBox(height: 12),

        FutureBuilder<List<Map<String, dynamic>>>(
          future: _recentJobsFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Loading recent jobs...',
                  style: outfitRegular(
                    fontSize: 13,
                    color: theme.MsecondaryText,
                  ),
                ),
              );
            }

            final jobs = snapshot.data ?? [];
            if (jobs.isEmpty) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  'No recent jobs found',
                  style: outfitRegular(
                    fontSize: 13,
                    color: theme.MsecondaryText,
                  ),
                ),
              );
            }

            return Column(
              children: jobs.asMap().entries.map((entry) {
                final int idx = entry.key;
                final Map<String, dynamic> job = entry.value;
                final String title = job['title'] ?? 'Job';
                final String rawStatus = job['status'] ?? 'Pending';
                final bool isLast = idx == jobs.length - 1;

                return Container(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: isLast
                            ? Colors.transparent
                            : (theme.isDarkMode
                                  ? Colors.white10
                                  : const Color(0xFFF9FAFB)),
                        width: 1,
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: outfitMedium(
                            fontSize: 14,
                            color: theme.MprimaryText,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 12),
                      _buildStatusBadge(rawStatus, theme),
                    ],
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  Widget _buildMaintenanceTab(ThemeConfig theme) {
    return FutureBuilder<Map<String, dynamic>>(
      future: _maintenanceSummaryFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          );
        }

        final data =
            snapshot.data ?? {'count': 0, 'active': 0, 'booking': null};
        final int count = data['count'] ?? 0;
        final int active = data['active'] ?? 0;
        final Map<String, dynamic>? booking = data['booking'];

        final cardBg = theme.isDarkMode
            ? const Color(0xFF1E293B).withValues(alpha: 0.8)
            : const Color(0xFFEFF6FF);
        final cardBorder = theme.isDarkMode
            ? const Color(0xFF3B82F6).withValues(alpha: 0.3)
            : const Color(0xFFDBEAFE);
        final titleColor = theme.isDarkMode
            ? const Color(0xFF93C5FD)
            : const Color(0xFF1E3A8A);
        final countColor = theme.isDarkMode
            ? Colors.white
            : const Color(0xFF1E3A8A);
        final descColor = theme.isDarkMode
            ? const Color(0xFF94A3B8)
            : const Color(0xFF1E40AF);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Maintenance programmes card matching web
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: cardBorder),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Maintenance programmes',
                    style: outfitBold(fontSize: 15, color: titleColor),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$count programme${count == 1 ? '' : 's'} · $active active',
                    style: outfitMedium(fontSize: 14, color: countColor),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Manage schedules, upcoming services, reminders and history on the dedicated page.',
                    style: outfitRegular(fontSize: 13, color: descColor),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      Get.back();
                      Get.toNamed(
                        Routes.customerMaintenance,
                        arguments: {
                          'customer': widget.customer,
                          'enquiry': widget.enquiry,
                        },
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      count == 0
                          ? 'Set up Maintenance Reminders'
                          : 'View Maintenance',
                      style: outfitMedium(fontSize: 13, color: Colors.white),
                    ),
                  ),
                ],
              ),
            ),

            // If enquiry has a specific booking preference
            if (booking != null) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.isDarkMode
                      ? darkSecondaryBackground
                      : const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: theme.isDarkMode
                        ? darkStrokeColor
                        : const Color(0xFFE5E7EB),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Service Reminder Booking',
                      style: outfitBold(
                        fontSize: 14,
                        color: theme.MprimaryText,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (booking['reminderName'] != null)
                      Text(
                        'Reminder: ${booking['reminderName']}',
                        style: outfitRegular(
                          fontSize: 13,
                          color: theme.MsecondaryText,
                        ),
                      ),
                    if (booking['dueDate'] != null)
                      Text(
                        'Due Date: ${booking['dueDate']}',
                        style: outfitRegular(
                          fontSize: 13,
                          color: theme.MsecondaryText,
                        ),
                      ),
                    if (booking['preferredDate'] != null)
                      Text(
                        'Customer Preferred: ${booking['preferredDate']} (${booking['preferredTime'] ?? 'Anytime'})',
                        style: outfitRegular(
                          fontSize: 13,
                          color: theme.MsecondaryText,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        );
      },
    );
  }
}
