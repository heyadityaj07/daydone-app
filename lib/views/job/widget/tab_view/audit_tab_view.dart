import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/job_details_controller.dart';
import 'package:day_done/model/job_activity.dart';
import 'package:day_done/views/job/widget/tab_view/payment_tab_view.dart';
import 'package:day_done/widget/expandable_text.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

const _pageSize = 25;

/// Read-only history of a job's important events (web's Audit tab).
class AuditTabView extends StatefulWidget {
  const AuditTabView({super.key, required this.jobId});

  final String jobId;

  @override
  State<AuditTabView> createState() => _AuditTabViewState();
}

class _AuditTabViewState extends State<AuditTabView> {
  final controller = Get.find<JobDetailsController>();
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> _docs = [];
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  bool _failed = false;

  /// Only the latest request may update the list.
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool older = false}) async {
    if (older && (_loadingMore || _docs.isEmpty)) return;
    final request = ++_request;
    setState(() {
      _failed = false;
      _loadingMore = older;
    });
    try {
      var query = FirebaseFirestore.instance
          .collection('jobEvents')
          .where('tenantId', isEqualTo: controller.tenantId)
          .where('jobId', isEqualTo: widget.jobId)
          .orderBy('occurredAt', descending: true);
      if (older) query = query.startAfterDocument(_docs.last);
      final snap = await query.limit(_pageSize).get();
      if (!mounted || request != _request) return;
      setState(() {
        if (!older) _docs.clear();
        _docs.addAll(snap.docs);
        _hasMore = snap.docs.length == _pageSize;
      });
    } catch (e) {
      debugPrint('Audit tab load failed: $e');
      if (!mounted || request != _request) return;
      setState(() => _failed = true);
    } finally {
      if (mounted && request == _request) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  /// Opens the same verification sheet as "Review & Verify" on the Payment tab.
  void _review(Map<String, dynamic> payment) {
    // This widget is gone once the tab changes, so use the navigator.
    final host = Navigator.of(context).context;
    controller.selectedTab.value = 'Payment';
    showPaymentVerificationSheet(host, controller, payment);
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    if (_loading) {
      return const Center(child: CircularProgressIndicator(color: primary));
    }
    return RefreshIndicator(
      color: primary,
      onRefresh: _load,
      child: Obx(() => _timeline(theme)),
    );
  }

  Widget _timeline(ThemeConfig theme) {
    final muted = TextStyle(fontSize: 12, color: theme.MsecondaryText);
    final pending = controller.pendingPayments;
    final employees = controller.employees.toList();
    final canReview = !controller.isJobFullyPaidAndCompleted;

    final entries = <Widget>[];
    String? heading;
    for (final doc in _docs) {
      final view = JobActivityView.fromEvent(doc.data(), employees: employees);
      if (view.dateHeading() != heading) {
        heading = view.dateHeading();
        entries.add(
          Padding(
            padding: const EdgeInsets.only(top: 8, bottom: 10),
            child: Text(
              heading.toUpperCase(),
              style: muted.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
        );
      }
      final payment = canReview && view.paymentRecordId != null
          ? pending.firstWhereOrNull(
              (p) => p['paymentRecordId'] == view.paymentRecordId,
            )
          : null;
      entries.add(
        _AuditEntry(
          view: view,
          theme: theme,
          onReview: payment == null ? null : () => _review(payment),
        ),
      );
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'A read-only history of important events for this job. Activity is '
          'recorded from when tracking was enabled.',
          style: muted,
        ),
        const SizedBox(height: 8),
        ...entries,
        if (_docs.isEmpty && !_failed)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 48),
            child: Text(
              'No activity recorded yet. Activity will appear here as events '
              'happen.',
              textAlign: TextAlign.center,
              style: muted,
            ),
          ),
        if (_failed)
          Column(
            children: [
              const SizedBox(height: 16),
              Text('Unable to load activity.', style: muted),
              TextButton(
                onPressed: () => _load(older: _docs.isNotEmpty),
                child: const Text('Try again'),
              ),
            ],
          )
        else if (_hasMore)
          Center(
            child: TextButton(
              onPressed: _loadingMore ? null : () => _load(older: true),
              child: Text(_loadingMore ? 'Loading…' : 'Load older activity'),
            ),
          ),
      ],
    );
  }
}

class _AuditEntry extends StatelessWidget {
  const _AuditEntry({required this.view, required this.theme, this.onReview});

  final JobActivityView view;
  final ThemeConfig theme;
  final VoidCallback? onReview;

  static const _amber = Color(0xFFD97706);
  static const _green = Color(0xFF16A34A);
  static const _blue = Color(0xFF2563EB);
  static const _violet = Color(0xFF7C3AED);

  (IconData, Color) get _marker => switch (view.type) {
    'job_created' => (Icons.description_outlined, _blue),
    'quote_sent' => (Icons.send_outlined, _violet),
    'quote_viewed' || 'invoice_viewed' => (Icons.visibility_outlined, _blue),
    'quote_accepted' => (Icons.check_circle_outline, _green),
    'quote_declined' => (Icons.cancel_outlined, Colors.red),
    'job_scheduled' => (Icons.calendar_today_outlined, _blue),
    'job_confirmation_sent' => (Icons.mark_email_read_outlined, _violet),
    'deposit_invoice_sent' ||
    'final_invoice_sent' => (Icons.receipt_long_outlined, _violet),
    'payment_reported' => (Icons.currency_pound, _amber),
    'payment_received' => (Icons.currency_pound, _green),
    'todo_completed' || 'job_completed' => (Icons.task_alt, _green),
    'job_ready_for_review' => (Icons.fact_check_outlined, _amber),
    _ => (Icons.timeline, Colors.grey),
  };

  @override
  Widget build(BuildContext context) {
    final (icon, tone) = _marker;
    final muted = TextStyle(fontSize: 12, color: theme.MsecondaryText);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.MstrokeColor),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: tone.withValues(alpha: 0.12),
              child: Icon(icon, size: 16, color: tone),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          view.title,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(view.timeLabel, style: muted),
                    ],
                  ),
                  if (view.detail != null) ...[
                    const SizedBox(height: 2),
                    Text(view.detail!, style: muted),
                  ],
                  if (view.reason != null) ...[
                    const SizedBox(height: 8),
                    ExpandableText(view.reason!, style: muted, maxLines: 3),
                  ],
                  if (view.chips.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final chip in view.chips)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: theme.MstrokeColor),
                            ),
                            child: Text(chip, style: muted),
                          ),
                      ],
                    ),
                  ],
                  if (onReview != null)
                    TextButton.icon(
                      onPressed: onReview,
                      icon: const Icon(Icons.arrow_forward, size: 14),
                      iconAlignment: IconAlignment.end,
                      label: const Text('Review payment'),
                      style: TextButton.styleFrom(
                        foregroundColor: _amber,
                        padding: EdgeInsets.zero,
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
