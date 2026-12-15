import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

/// How one `jobEvents` record reads in the job's Audit tab. Mirrors web
/// `utils/jobActivityView.js`: raw event types and metadata are never shown.
/// True when the loaded history does not start at the job's creation: the job
/// pre-dates activity tracking (or was converted from a site visit), so its
/// earlier history was never recorded. Only meaningful once every page is
/// loaded. An empty history is not "partial", it has its own empty state.
bool isHistoryPartial(Iterable<Map<String, dynamic>> events) {
  var any = false;
  for (final event in events) {
    any = true;
    if (event['type'] == 'job_created') return false;
  }
  return any;
}

class JobActivityView {
  const JobActivityView({
    required this.type,
    required this.title,
    this.detail,
    this.reason,
    this.occurredAt,
    this.chips = const [],
    this.paymentRecordId,
  });

  final String type;
  final String title;
  final String? detail;
  final String? reason;
  final DateTime? occurredAt;
  final List<String> chips;

  /// Set only for a customer-reported payment.
  final String? paymentRecordId;

  String get timeLabel =>
      occurredAt == null ? '' : DateFormat('HH:mm').format(occurredAt!);

  /// "Today", "Yesterday", a date, or "Earlier" when there is no timestamp.
  String dateHeading([DateTime? now]) {
    final at = occurredAt;
    if (at == null) return 'Earlier';
    final today = now ?? DateTime.now();
    bool isDay(int offset) {
      // Calendar arithmetic, so a 23 or 25 hour day does not shift the date.
      final day = DateTime(today.year, today.month, today.day + offset);
      return at.year == day.year && at.month == day.month && at.day == day.day;
    }

    if (isDay(0)) return 'Today';
    if (isDay(-1)) return 'Yesterday';
    return DateFormat('d MMM yyyy').format(at);
  }

  factory JobActivityView.fromEvent(
    Map<String, dynamic> event, {
    List<Map<String, dynamic>> employees = const [],
  }) {
    final type = '${event['type'] ?? ''}';
    final actor = _map(event['actor']);
    final metadata = _map(event['metadata']);
    final byCustomer = actor['type'] == 'customer';
    final isPayment = type == 'payment_received' || type == 'payment_reported';

    String title = 'Activity recorded';
    String? detail;
    switch (type) {
      case 'job_created':
        title = 'Job created';
      case 'quote_sent':
        title = 'Quote sent';
      case 'quote_viewed':
        title = 'Quote viewed';
        detail = 'Recorded view of the quotation link';
      case 'quote_accepted':
        title = byCustomer ? 'Customer accepted the quote' : 'Quote accepted';
      case 'quote_declined':
        title = byCustomer ? 'Customer declined the quote' : 'Quote declined';
      case 'job_scheduled':
        title = 'Job scheduled';
      case 'job_confirmation_sent':
        title = 'Booking confirmation sent';
      case 'deposit_invoice_sent':
        title = 'Deposit invoice sent';
      case 'payment_reported':
        title = 'Customer reported payment';
        detail = 'Awaiting owner verification';
      case 'payment_received':
        title = 'Payment received';
      case 'todo_completed':
        title = 'To-Do completed';
        final todo = metadata['todoTitle'];
        if (todo is String && todo.trim().isNotEmpty) detail = todo;
      case 'job_ready_for_review':
        title = 'Job ready for review';
        detail = 'All To-Dos are done';
      case 'job_completed':
        title = 'Job completed';
      case 'final_invoice_sent':
        title = 'Final invoice sent';
      case 'invoice_viewed':
        title = 'Customer viewed the invoice';
    }

    final channel = type == 'payment_received'
        ? null
        : _channels[event['channel']];
    final amount = isPayment || type.endsWith('_invoice_sent')
        ? _money(metadata['amount'])
        : null;
    final chips = <String?>[
      // A customer's action already says so in its title.
      byCustomer ? null : _actorLabel(actor, employees),
      channel,
      isPayment ? _methods[metadata['paymentMethod']] : null,
      type == 'payment_received' && metadata['invoiceType'] == 'deposit'
          ? 'Partial payment'
          : null,
      amount,
    ].whereType<String>().toList();

    final reason = metadata['reason'];
    final recordId = metadata['paymentRecordId'];
    return JobActivityView(
      type: type,
      title: title,
      detail: detail,
      reason: type == 'quote_declined' && reason is String && reason.isNotEmpty
          ? reason
          : null,
      occurredAt: _date(event['occurredAt'] ?? event['createdAt']),
      chips: chips,
      paymentRecordId:
          type == 'payment_reported' &&
              recordId is String &&
              recordId.isNotEmpty
          ? recordId
          : null,
    );
  }

  static const _channels = {
    'email': 'Email',
    'sms': 'SMS',
    'online': 'Online',
    'manual': 'Manual',
  };

  static const _methods = {
    'cash': 'Cash',
    'bank_transfer': 'Bank transfer',
    'online_payment': 'Online payment',
    'card': 'Card',
    'manual': 'Manual',
  };

  static const _actors = {
    'owner': 'Owner',
    'manager': 'Manager',
    'employee': 'Employee',
    'user': 'Team member',
  };

  static Map<String, dynamic> _map(Object? value) =>
      value is Map ? Map<String, dynamic>.from(value) : const {};

  static String? _actorLabel(
    Map<String, dynamic> actor,
    List<Map<String, dynamic>> employees,
  ) {
    final uid = actor['uid'];
    if (uid != null) {
      for (final employee in employees) {
        if (employee['id'] != uid) continue;
        final name = '${employee['fullName'] ?? employee['name'] ?? ''}';
        if (name.isNotEmpty) return name;
      }
    }
    return _actors[actor['type']];
  }

  static String? _money(Object? amount) {
    final value = amount is num ? amount : num.tryParse('${amount ?? ''}');
    if (value == null || !value.isFinite) return null;
    // DayDone is a UK product and every amount is in pounds. Never follow the
    // event's currency code or the device locale, either can render `$`.
    return NumberFormat.currency(
      locale: 'en_GB',
      symbol: '£',
      decimalDigits: 2,
    ).format(value);
  }

  static DateTime? _date(Object? value) {
    if (value is Timestamp) return value.toDate().toLocal();
    if (value is DateTime) return value.toLocal();
    return null;
  }
}
