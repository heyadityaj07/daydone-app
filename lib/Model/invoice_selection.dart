/// Which persisted invoice a job's payment link refers to. Matches the web's
/// `selectPersistedInvoice` for a single job.
library;

const _typeByTitle = {
  'INVOICE': 'full',
  'DEPOSIT INVOICE': 'deposit',
  'FINAL INVOICE': 'final',
  'Combined Invoice': 'full',
};

/// `invoiceType`, else the type implied by the title, else null.
String? establishedInvoiceType(Map<String, dynamic> invoice) {
  final declared = invoice['invoiceType'];
  if (const ['full', 'deposit', 'final'].contains(declared)) {
    return declared as String;
  }
  return _typeByTitle[invoice['invoiceTitle']];
}

/// The job's invoice of [type], preferring one that has its number.
Map<String, dynamic>? selectPersistedInvoice(
  List<Map<String, dynamic>> invoices,
  String jobId,
  String type,
) {
  final matches = invoices
      .where(
        (i) =>
            i['jobId'] == jobId &&
            // A deposit revenue record is not an invoice.
            !(i['type'] == 'deposit' && i['invoiceType'] == null) &&
            establishedInvoiceType(i) == type,
      )
      .toList();
  for (final invoice in matches) {
    if ((invoice['invoiceNumber']?.toString().trim() ?? '').isNotEmpty) {
      return invoice;
    }
  }
  return matches.isEmpty ? null : matches.first;
}
