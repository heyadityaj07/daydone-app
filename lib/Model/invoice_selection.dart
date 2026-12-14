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

/// The combined invoice covering exactly [jobIds]. Matches the web's
/// `selectPersistedInvoice` for several jobs.
Map<String, dynamic>? selectCombinedInvoice(
  List<Map<String, dynamic>> invoices,
  Set<String> jobIds,
  String customerId,
) {
  final matches = invoices.where((i) {
    final covered = i['jobIds'];
    final customer = '${i['customerId'] ?? ''}';
    return covered is List &&
        covered.length == jobIds.length &&
        covered.toSet().containsAll(jobIds) &&
        establishedInvoiceType(i) == 'full' &&
        (customer.isEmpty || customerId.isEmpty || customer == customerId);
  }).toList();
  for (final invoice in matches) {
    if ((invoice['invoiceNumber']?.toString().trim() ?? '').isNotEmpty) {
      return invoice;
    }
  }
  return matches.isEmpty ? null : matches.first;
}
