/// Owner-facing wording for manual and bulk Xero sync results, following the
/// web's `xeroSyncReport.js`.
library;

const String kXeroInvoiceNotGeneratedMessage =
    'No generated invoice found for this job. Complete the job, or generate the invoice, before syncing to Xero.';

/// Errors that mean "nothing to send yet" rather than a failed sync.
final RegExp _notReady = RegExp(
  r'none are issued and eligible|not currently supported for combined',
  caseSensitive: false,
);

/// Owner-facing wording for a failed sync call, following the web's job page.
String xeroErrorMessage(String message) {
  if (message.contains('Token refresh failed')) {
    return 'Connection expired. Please reconnect your accounting software in Profile settings';
  }
  if (message.contains('not connected')) {
    return 'Accounting software not connected. Please connect in Profile settings';
  }
  if (isXeroNotGeneratedError(message)) return kXeroInvoiceNotGeneratedMessage;
  return message;
}

/// The backend refused because no invoice has been generated yet.
bool isXeroNotGeneratedError(String message) => RegExp(
  r'not issued|none are issued and eligible',
  caseSensitive: false,
).hasMatch(message);

/// One entry of the `invoices` list returned by `syncJobToXero`.
class XeroInvoiceOutcome {
  final String invoiceType;
  final String? invoiceNumber;
  final String outcome; // synced | already_synced | skipped | failed
  final String? reason;

  XeroInvoiceOutcome({
    this.invoiceType = '',
    this.invoiceNumber,
    required this.outcome,
    this.reason,
  });

  factory XeroInvoiceOutcome.fromMap(Map<String, dynamic> map) {
    return XeroInvoiceOutcome(
      invoiceType: map['invoiceType']?.toString() ?? '',
      invoiceNumber: map['invoiceNumber']?.toString(),
      outcome: map['outcome']?.toString() ?? 'failed',
      reason: map['reason']?.toString(),
    );
  }

  String get name {
    final kind = switch (invoiceType) {
      'deposit' => 'Deposit invoice',
      'final' => 'Final invoice',
      _ => 'Invoice',
    };
    return invoiceNumber == null ? kind : '$kind $invoiceNumber';
  }

  String get text => switch (outcome) {
    'synced' => 'synced',
    'already_synced' => 'already synced',
    _ =>
      '${outcome == 'skipped' ? 'skipped' : 'failed'} (${reason ?? 'unknown error'})',
  };
}

class XeroSyncResult {
  final bool success;
  final String? invoiceId;
  final String? customerId;
  final String? status;
  final String? reason;
  final String? message;
  final bool alreadySynced;
  final List<XeroInvoiceOutcome> invoices;

  XeroSyncResult({
    required this.success,
    this.invoiceId,
    this.customerId,
    this.status,
    this.reason,
    this.message,
    this.alreadySynced = false,
    this.invoices = const [],
  });

  factory XeroSyncResult.fromMap(Map<String, dynamic> map) {
    final raw = map['invoices'];
    return XeroSyncResult(
      success: map['success'] == true,
      invoiceId: map['invoiceId']?.toString(),
      customerId: map['customerId']?.toString(),
      status: map['status']?.toString(),
      reason: map['reason']?.toString(),
      message: map['message']?.toString(),
      alreadySynced: map['alreadySynced'] == true,
      invoices: raw is List
          ? raw
                .whereType<Map>()
                .map(
                  (m) => XeroInvoiceOutcome.fromMap(
                    Map<String, dynamic>.from(m),
                  ),
                )
                .toList()
          : const [],
    );
  }

  /// Not an error: the invoice does not exist yet.
  bool get isNotGenerated => status == 'invoice_not_issued';

  String get summary {
    if (invoices.isNotEmpty) {
      return invoices.map((i) => '${i.name}: ${i.text}').join('\n');
    }
    if (isNotGenerated) return kXeroInvoiceNotGeneratedMessage;
    if (alreadySynced) return 'Already synced to Xero';
    if (success) return message ?? 'Synced to Xero';
    return reason ?? message ?? 'Failed to sync to Xero';
  }
}

/// Collects a bulk run: one [addResult] or [addError] per job.
class XeroBulkSyncReport {
  int synced = 0;
  int alreadySynced = 0;
  int skipped = 0;
  int failed = 0;
  final List<String> lines = [];

  void _add(String outcome, String line) {
    switch (outcome) {
      case 'synced':
        synced++;
      case 'already_synced':
        alreadySynced++;
      case 'skipped':
        skipped++;
      default:
        failed++;
    }
    lines.add(line);
  }

  void addResult(String jobLabel, XeroSyncResult result) {
    if (result.invoices.isNotEmpty) {
      for (final i in result.invoices) {
        _add(i.outcome, '$jobLabel: ${i.name} ${i.text}');
      }
    } else if (result.alreadySynced) {
      _add('already_synced', '$jobLabel: already synced');
    } else if (result.success) {
      _add('synced', '$jobLabel: synced');
    } else if (result.isNotGenerated) {
      _add('skipped', '$jobLabel: skipped (invoice not generated yet)');
    } else {
      _add('failed', '$jobLabel: failed (${result.summary})');
    }
  }

  void addError(String jobLabel, String message) {
    final outcome = _notReady.hasMatch(message) ? 'skipped' : 'failed';
    _add(outcome, '$jobLabel: $outcome ($message)');
  }

  String get headline => [
    '$synced synced',
    if (alreadySynced > 0) '$alreadySynced already synced',
    if (skipped > 0) '$skipped skipped',
    if (failed > 0) '$failed failed',
  ].join(', ');
}
