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

    // Rows in display order: a date heading, then that day's events. The rail
    // is one unbroken line behind every row, so it reads as a single timeline.
    final rows = <_RailRow>[];
    String? heading;
    for (final doc in _docs) {
      final view = JobActivityView.fromEvent(doc.data(), employees: employees);
      if (view.dateHeading() != heading) {
        heading = view.dateHeading();
        rows.add(_RailRow.heading(heading, theme));
      }
      final payment = canReview && view.paymentRecordId != null
          ? pending.firstWhereOrNull(
              (p) => p['paymentRecordId'] == view.paymentRecordId,
            )
          : null;
      rows.add(
        _RailRow.event(
          _AuditEntry(
            view: view,
            theme: theme,
            onReview: payment == null ? null : () => _review(payment),
          ),
          view,
        ),
      );
    }
    final entries = <Widget>[
      for (var i = 0; i < rows.length; i++)
        rows[i].build(theme, isLast: i == rows.length - 1 && !_hasMore),
    ];

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'A read-only history of important events for this job.',
          style: muted,
        ),
        const SizedBox(height: 16),
        ...entries,
        if (_docs.isEmpty && !_failed) _EmptyActivity(theme: theme),
        if (!_failed &&
            !_hasMore &&
            isHistoryPartial(_docs.map((doc) => doc.data())))
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.history_toggle_off,
                  size: 14,
                  color: theme.MdisabledText,
                ),
                const SizedBox(width: 6),
                Text(
                  'Earlier history for this job was not recorded.',
                  style: muted.copyWith(
                    fontSize: 11.5,
                    color: theme.MdisabledText,
                  ),
                ),
              ],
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

const _amber = Color(0xFFD97706);
const _green = Color(0xFF16A34A);
const _blue = Color(0xFF2563EB);
const _violet = Color(0xFF7C3AED);

/// Marker icon and colour for an event type.
(IconData, Color) _markerFor(String type) => switch (type) {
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

/// One row of the timeline: a rail on the left and content on the right.
class _RailRow {
  _RailRow.event(this.content, JobActivityView view)
    : headingText = null,
      type = view.type;
  _RailRow.heading(String text, ThemeConfig theme)
    : headingText = text,
      type = null,
      content = null;

  final Widget? content;
  final String? headingText;
  final String? type;

  static const _railWidth = 40.0;
  static const _marker = 32.0;

  Widget build(ThemeConfig theme, {required bool isLast}) {
    final line = Container(width: 2, color: theme.MstrokeColor);
    if (headingText != null) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              width: _railWidth,
              child: Column(
                children: [
                  const SizedBox(height: 4),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: theme.MprimaryBackground,
                      border: Border.all(color: theme.MsecondaryText, width: 2),
                    ),
                  ),
                  Expanded(child: line),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(
                headingText!.toUpperCase(),
                style: TextStyle(
                  fontSize: 11.5,
                  letterSpacing: 0.8,
                  fontWeight: FontWeight.w700,
                  color: theme.MsecondaryText,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final (icon, tone) = _markerFor(type ?? '');
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: _railWidth,
            child: Column(
              children: [
                Container(
                  width: _marker,
                  height: _marker,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Color.alphaBlend(
                      tone.withValues(alpha: theme.isDarkMode ? 0.18 : 0.12),
                      theme.MprimaryBackground,
                    ),
                    border: Border.all(color: tone.withValues(alpha: 0.45)),
                  ),
                  child: Icon(icon, size: 16, color: tone),
                ),
                if (!isLast) Expanded(child: line),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: content,
            ),
          ),
        ],
      ),
    );
  }
}

class _AuditEntry extends StatelessWidget {
  const _AuditEntry({required this.view, required this.theme, this.onReview});

  final JobActivityView view;
  final ThemeConfig theme;
  final VoidCallback? onReview;

  @override
  Widget build(BuildContext context) {
    final muted = TextStyle(fontSize: 12, color: theme.MsecondaryText);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
      ),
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
                    fontSize: 14,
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
            const SizedBox(height: 3),
            Text(view.detail!, style: muted),
          ],
          if (view.reason != null) ...[
            const SizedBox(height: 8),
            ExpandableText(view.reason!, style: muted, maxLines: 3),
          ],
          if (view.chips.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final chip in view.chips)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: theme.MprimaryBackground,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: theme.MstrokeColor),
                    ),
                    child: Text(
                      chip,
                      style: muted.copyWith(color: theme.MprimaryText),
                    ),
                  ),
              ],
            ),
          ],
          if (onReview != null) ...[
            const SizedBox(height: 4),
            TextButton.icon(
              onPressed: onReview,
              icon: const Icon(Icons.arrow_forward, size: 14),
              iconAlignment: IconAlignment.end,
              label: const Text('Review payment'),
              style: TextButton.styleFrom(
                foregroundColor: _amber,
                padding: EdgeInsets.zero,
                minimumSize: const Size(0, 32),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Shown for a job with no recorded activity, typically one created before
/// activity tracking was introduced.
class _EmptyActivity extends StatelessWidget {
  const _EmptyActivity({required this.theme});

  final ThemeConfig theme;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 24),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: theme.MprimaryBackground,
              border: Border.all(color: theme.MstrokeColor),
            ),
            child: Icon(
              Icons.timeline,
              size: 24,
              color: theme.MsecondaryText,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'No activity recorded for this job',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: theme.MprimaryText,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Jobs created before activity tracking was introduced have no '
            'history. Quotes, invoices, payments and scheduling will appear '
            'here as they happen.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              height: 1.4,
              color: theme.MsecondaryText,
            ),
          ),
        ],
      ),
    );
  }
}
