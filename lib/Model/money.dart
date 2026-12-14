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

/// A line item as priced (quantity × unit price) and the VAT rate on it: 0
/// when VAT is off or the customer is exempt.
typedef PricedLine = ({double amount, double vatRate});

class JobTotals {
  /// Ex VAT, before the discount.
  final double subtotal;

  /// The overall discount, ex VAT.
  final double discount;

  /// VAT on what is left after the discount.
  final double vat;

  const JobTotals(this.subtotal, this.discount, this.vat);

  double get total => subtotal - discount + vat;
}

/// Mirrors the web's `calculateJobVATBreakdown`: the overall discount comes off
/// the prices as entered (with or without VAT in them), then VAT is worked out
/// on what is left.
JobTotals jobTotals(
  Iterable<PricedLine> lines, {
  required bool pricesIncludeVAT,
  String? discountType,
  double discountValue = 0,
}) {
  double entered = 0, net = 0, vat = 0;
  for (final line in lines) {
    entered += line.amount;
    if (line.vatRate <= 0) {
      net += line.amount;
    } else if (pricesIncludeVAT) {
      final lineNet = line.amount / (1 + line.vatRate / 100);
      net += lineNet;
      vat += line.amount - lineNet;
    } else {
      net += line.amount;
      vat += line.amount * line.vatRate / 100;
    }
  }

  double off = 0;
  if (discountValue > 0 && entered > 0) {
    if (discountType == 'percent' || discountType == 'percentage') {
      off = entered * discountValue.clamp(0, 100) / 100;
    } else if (discountType == 'fixed') {
      off = discountValue.clamp(0, entered).toDouble();
    }
  }
  final share = off > 0 ? off / entered : 0.0;
  return JobTotals(net, net * share, vat * (1 - share));
}

/// [jobTotals] for a job document and its line items, as the Invoice Hub holds
/// them.
JobTotals totalsForJob({
  required Map<String, dynamic> job,
  required List<Map<String, dynamic>> tasks,
  Map? tenantVat,
}) {
  final snapshot = job['vatSnapshot'] is Map ? job['vatSnapshot'] as Map : {};
  final vatEnabled =
      (job['vatEnabled'] ?? snapshot['enabled'] ?? tenantVat?['enabled']) ==
      true;
  final exempt =
      job['customerVatExempt'] == true || job['vatExempt'] == true;
  final pricesIncludeVAT =
      (job['pricesIncludeVAT'] ??
          snapshot['pricesIncludeVAT'] ??
          tenantVat?['pricesIncludeVAT']) ==
      true;
  final defaultRate = _amount(
    job['vatRate'] ??
        snapshot['defaultRate'] ??
        tenantVat?['defaultRate'] ??
        20,
  );
  final chargesVat = vatEnabled && !exempt;

  if (tasks.isEmpty) {
    // The stored amount is what the customer pays, so the discount and VAT are
    // already in it.
    final stored = _amount(
      job['renderAmount'] ?? job['totalAmount'] ?? job['amount'],
    );
    return jobTotals([
      (amount: stored, vatRate: chargesVat ? defaultRate : 0),
    ], pricesIncludeVAT: true);
  }

  return jobTotals(
    tasks.map((task) {
      final rate = task['vatRate'] ?? task['vat'] ?? task['vat_rate'];
      return (
        amount:
            _amount(task['qty'] ?? task['quantity'] ?? 1) *
            _amount(task['price']),
        vatRate: !chargesVat
            ? 0.0
            : (rate == null || '$rate'.trim().isEmpty
                  ? defaultRate
                  : _amount(rate)),
      );
    }),
    pricesIncludeVAT: pricesIncludeVAT,
    discountType: job['discountType']?.toString(),
    discountValue: _amount(job['discountValue']),
  );
}
