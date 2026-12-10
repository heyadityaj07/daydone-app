/// Whole pence, so floating-point residue is never shown or chased as money
/// owed. Matches the backend's `calculateRemaining`.
double outstandingAmount(num total, num paid) {
  final pence = ((total - paid) * 100).round();
  return pence > 0 ? pence / 100 : 0.0;
}

/// True when at least one penny is owed.
bool isOutstanding(num amount) => (amount * 100).round() >= 1;

/// `paymentStatus` for a job. Matches the backend's `deriveJobPaymentState`.
String paymentStatusFor(num total, num paid) {
  if (total > 0 && paid > 0 && outstandingAmount(total, paid) == 0) {
    return 'paid';
  }
  return paid > 0 ? 'partial' : 'pending';
}

/// Id of the deposit revenue record, shared with the web so a resend from
/// either client reuses it.
String depositRecordId(String jobId, [String? combinedInvoiceId]) =>
    combinedInvoiceId == null
    ? 'deposit_$jobId'
    : 'deposit_${combinedInvoiceId}_$jobId';

/// Deposit percentage of a job's `paymentTerms`. Matches the backend's
/// `getDepositPercentage`: only `deposit_N` is a deposit (`net_30` is not).
double depositPercentageFor(dynamic terms) {
  final match = RegExp(r'^deposit_([1-9]\d?|100)$').firstMatch('$terms');
  return match == null ? 0 : double.parse(match.group(1)!);
}

double _amount(dynamic value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

/// What the web's per-job Send asks for (`handleDirectSend`): the persisted
/// invoice's gross, else the job total or deposit. Payments are not deducted.
double directSendAmount({
  required Map<String, dynamic> job,
  Map<String, dynamic>? invoice,
}) {
  final total = _amount(job['totalAmount']);
  final financials = invoice?['financials'];
  final double amount;
  if (financials is Map) {
    amount =
        _amount(financials['totalNet']) + _amount(financials['totalVAT']);
  } else {
    final isCompleted =
        '${job['status']}'.trim().toLowerCase() == 'completed';
    amount = isCompleted
        ? total
        : total * depositPercentageFor(job['paymentTerms']) / 100;
  }
  return amount != 0 ? amount : total;
}
