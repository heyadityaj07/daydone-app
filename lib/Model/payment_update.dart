/// Changes to a job's payments. Each takes the job as it is on the server now,
/// so a payment that arrived meanwhile (from Xero or Stripe) is kept.
library;

import 'money.dart';

class PaymentUpdateException implements Exception {
  final String message;
  PaymentUpdateException(this.message);

  @override
  String toString() => message;
}

double _number(dynamic value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

List<dynamic> _records(Map<String, dynamic> job) =>
    job['paymentRecords'] is List
    ? List<dynamic>.from(job['paymentRecords'] as List)
    : <dynamic>[];

double confirmedTotal(List<dynamic> records) => records
    .whereType<Map>()
    .where((r) => r['status'] == 'verified' || r['status'] == 'succeeded')
    .fold(0.0, (sum, r) => sum + _number(r['amount']));

/// Status and balance always come from the job's stored total, never from
/// line items on screen, which may be unsaved or not yet loaded.
Map<String, dynamic> _paymentFields(
  Map<String, dynamic> job,
  List<dynamic> records,
) {
  final total = _number(job['totalAmount']);
  final paid = confirmedTotal(records);
  return {
    'paymentRecords': records,
    'amountPaid': paid,
    'remainingAmount': outstandingAmount(total, paid),
    'paymentStatus': paymentStatusFor(total, paid),
  };
}

/// Adds a manual payment, refusing one larger than what is still owed.
Map<String, dynamic> addPayment(
  Map<String, dynamic> job,
  Map<String, dynamic> record,
) {
  final records = _records(job);
  final id = record['paymentRecordId'];
  if (records.whereType<Map>().any((r) => r['paymentRecordId'] == id)) {
    throw PaymentUpdateException('This payment has already been recorded.');
  }
  final remaining = outstandingAmount(
    _number(job['totalAmount']),
    confirmedTotal(records),
  );
  if (_number(record['amount']) > remaining + 0.005) {
    throw PaymentUpdateException(
      'Payment amount cannot exceed remaining balance of £${remaining.toStringAsFixed(2)}',
    );
  }
  return _paymentFields(job, [...records, record]);
}

/// [addPayment] that is safe to repeat: if an earlier attempt saved the record
/// but its reply was lost, it is not added or refused a second time.
Map<String, dynamic> addPaymentOnce(
  Map<String, dynamic> job,
  Map<String, dynamic> record,
) {
  final records = _records(job);
  final id = record['paymentRecordId'];
  return records.whereType<Map>().any((r) => r['paymentRecordId'] == id)
      ? _paymentFields(job, records)
      : addPayment(job, record);
}

/// The position of the pending payment [target] refers to, or -1.
int findPendingPayment(List<dynamic> records, Map<String, dynamic> target) {
  final id = target['paymentRecordId']?.toString() ?? '';
  return records.indexWhere(
    (r) =>
        r is Map &&
        r['status'] == 'pending_verification' &&
        (id.isNotEmpty
            ? r['paymentRecordId'] == id
            : r['createdAt'] == target['createdAt'] &&
                  r['amount'] == target['amount']),
  );
}

/// The position of the pending payment a notification is about, or -1.
///
/// A record id is authoritative: if it is not pending, nothing else is tried.
/// Older notifications have only a position, which must still hold a pending
/// payment of the notified amount.
int findNotifiedPayment(
  List<dynamic> records, {
  String? paymentRecordId,
  int? paymentRecordIndex,
  required num amount,
}) {
  final id = paymentRecordId ?? '';
  if (id.isNotEmpty) {
    return findPendingPayment(records, {'paymentRecordId': id});
  }
  final index = paymentRecordIndex ?? -1;
  if (index < 0 || index >= records.length) return -1;
  final record = records[index];
  return record is Map &&
          record['status'] == 'pending_verification' &&
          (_number(record['amount']) - amount).abs() < 0.005
      ? index
      : -1;
}

/// The status now of the payment a notification is about, or null when that
/// payment can no longer be identified.
String? notifiedPaymentStatus(
  List<dynamic> records, {
  String? paymentRecordId,
  int? paymentRecordIndex,
  required num amount,
}) {
  final id = paymentRecordId ?? '';
  final index = paymentRecordIndex ?? -1;
  final Object? record = id.isNotEmpty
      ? records
            .whereType<Map>()
            .where((r) => r['paymentRecordId'] == id)
            .firstOrNull
      : (index >= 0 && index < records.length ? records[index] : null);
  if (record is! Map) return null;
  if (id.isEmpty && (_number(record['amount']) - amount).abs() >= 0.005) {
    return null;
  }
  return record['status']?.toString();
}

/// Approves or rejects the pending payment at [index]. Status and totals come
/// from every confirmed payment, as on the web.
Map<String, dynamic> decidePayment(
  Map<String, dynamic> job, {
  required int index,
  required bool approve,
  required String userId,
  required Object decidedAt,
  String? rejectionReason,
  String? newRecordId,
}) {
  final records = _records(job);
  if (index < 0 ||
      index >= records.length ||
      records[index] is! Map ||
      records[index]['status'] != 'pending_verification') {
    throw PaymentUpdateException(
      'This payment has changed or was already handled. Refresh and try again.',
    );
  }
  final record = Map<String, dynamic>.from(records[index] as Map);
  final reason = rejectionReason?.trim() ?? '';
  records[index] = {
    ...record,
    if ((record['paymentRecordId']?.toString() ?? '').isEmpty &&
        newRecordId != null)
      'paymentRecordId': newRecordId,
    'status': approve ? 'verified' : 'rejected',
    approve ? 'verifiedAt' : 'rejectedAt': decidedAt,
    approve ? 'verifiedBy' : 'rejectedBy': userId,
    if (!approve && reason.isNotEmpty) 'rejectionReason': reason,
  };
  return {..._paymentFields(job, records), 'customerPaidAt': null};
}

/// The invoice a manual payment belongs to. Matches the web's
/// `calculatePaymentDueState`: it is a deposit payment until the deposit is
/// covered.
String paymentStageFor({
  required num total,
  required num paid,
  required dynamic terms,
}) {
  final percentage = depositPercentageFor(terms);
  if (percentage <= 0) return 'full';
  if (outstandingAmount(total, paid) == 0) return 'final';
  return total * percentage / 100 - paid > 1e-6 ? 'deposit' : 'final';
}

/// A job edit must not write these: the copy being edited may be older than a
/// payment or accounting sync recorded since it was opened.
Map<String, dynamic> withoutServerOwnedFields(Map<String, dynamic> job) =>
    Map<String, dynamic>.from(job)..removeWhere(
      (key, _) => const {
        'paymentRecords',
        'paymentStatus',
        'amountPaid',
        'remainingAmount',
        'accountingSync',
      }.contains(key),
    );
