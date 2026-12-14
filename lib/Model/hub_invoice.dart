/// The figures on an Invoice Hub preview or PDF, worked out as the web does.
library;

import 'package:day_done/model/money.dart';

double _amount(dynamic value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

class InvoiceFigures {
  /// Ex VAT, before the discount.
  final double subtotal;
  final double discount;
  final double vat;
  final double total;
  final double paid;
  final double due;

  const InvoiceFigures({
    required this.subtotal,
    required this.discount,
    required this.vat,
    required this.total,
    required this.paid,
    required this.due,
  });
}

/// [jobs] pairs each job with its line items. A [persisted] invoice that has
/// recorded totals wins over a fresh calculation, so an invoice already sent
/// reads the same as the customer's copy. A deposit invoice carries only its
/// share (`renderAmount` out of `totalAmount`) of each figure.
InvoiceFigures hubInvoiceFigures({
  required List<({Map<String, dynamic> job, List<Map<String, dynamic>> tasks})>
  jobs,
  Map? tenantVat,
  Map<String, dynamic>? persisted,
}) {
  double subtotal = 0, discount = 0, vat = 0, paid = 0;
  for (final (:job, :tasks) in jobs) {
    final totals = totalsForJob(job: job, tasks: tasks, tenantVat: tenantVat);
    final jobTotal = _amount(job['totalAmount']);
    final deposit = _amount(job['renderAmount']);
    // Without line items the stored deposit amount is already the share.
    final share =
        job['renderType'] == 'deposit' && deposit > 0 && jobTotal > 0
        ? (tasks.isEmpty ? 1.0 : deposit / jobTotal)
        : 1.0;
    subtotal += totals.subtotal * share;
    discount += totals.discount * share;
    vat += totals.vat * share;
    paid += _amount(job['paidAmount']);
  }

  final financials = persisted?['financials'];
  if (financials is Map && financials['totalNet'] != null) {
    final snapshot = financials['discountSnapshot'];
    final off = snapshot is Map ? _amount(snapshot['discountAmount']) : 0.0;
    final net = _amount(financials['totalNet']);
    final recordedVat = _amount(financials['totalVAT']);
    final total = net + recordedVat;
    final recordedPaid = financials['amountPaid'] != null
        ? _amount(financials['amountPaid'])
        : paid;
    return InvoiceFigures(
      subtotal: net + off,
      discount: off,
      vat: recordedVat,
      total: total,
      paid: recordedPaid,
      due: financials['amountDue'] != null
          ? _amount(financials['amountDue'])
          : outstandingAmount(total, recordedPaid),
    );
  }

  final total = subtotal - discount + vat;
  return InvoiceFigures(
    subtotal: subtotal,
    discount: discount,
    vat: vat,
    total: total,
    paid: paid,
    due: outstandingAmount(total, paid),
  );
}
