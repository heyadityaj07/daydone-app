import 'package:flutter/material.dart';
import 'invoice_model.dart';

/// Exhausted automatic retry threshold message from backend
const String kXeroExhaustedRetryMessage =
    'Automatic Xero invoice retry limit (8) reached; manual investigation is required.';

/// Backend messages that allow an owner-triggered recovery
const String kXeroContactMismatchMessage =
    'Xero contact does not match the persisted DayDone customer.';
const String kXeroTaxMismatchMessage =
    'Existing Xero invoice tax total does not match the persisted DayDone invoice.';

/// A generated invoice has its permanent number and can be synced whether or
/// not it reached the customer.
bool isInvoiceReadyForXero(InvoiceDocumentModel invoice) =>
    invoice.invoiceNumber.trim().isNotEmpty || isInvoiceIssued(invoice);

/// Issuance predicate: tracking.status == 'sent' && tracking.messageId is not empty
bool isInvoiceIssued(InvoiceDocumentModel invoice) {
  final status = invoice.tracking?.status;
  final msgId = invoice.tracking?.messageId;
  return status == 'sent' && (msgId != null && msgId.trim().isNotEmpty);
}

/// Syncable type predicate: not combined invoice && type in [full, deposit, final]
bool isInvoiceSyncable(InvoiceDocumentModel invoice) {
  if (invoice.isRevenueStub) return false;
  if (invoice.jobIds != null && invoice.jobIds!.isNotEmpty) return false;
  if (invoice.invoiceTitle == 'Combined Invoice') return false;
  return ['full', 'deposit', 'final'].contains(invoice.invoiceType.toLowerCase());
}

/// Verified sync predicate: provider == 'xero' && status == 'synced' && synced == true && xeroInvoiceId is not empty
bool isVerifiedXeroInvoiceSync(InvoiceDocumentModel invoice) {
  final sync = invoice.accountingSync;
  if (sync == null) return false;
  return sync.provider == 'xero' &&
      sync.status == 'synced' &&
      sync.synced == true &&
      (sync.xeroInvoiceId != null && sync.xeroInvoiceId!.trim().isNotEmpty);
}

/// Recovery eligible predicate (strict): resolution_required && !retryable && attemptCount >= 8 && specific error message
bool isExhaustedRecoveryEligible(InvoiceDocumentModel invoice) {
  final sync = invoice.accountingSync;
  if (sync == null) return false;
  return sync.status == 'resolution_required' &&
      sync.retryable == false &&
      sync.attemptCount >= 8 &&
      sync.lastError == kXeroExhaustedRetryMessage;
}

bool _isContactMismatch(InvoiceDocumentModel invoice) {
  final sync = invoice.accountingSync;
  return sync != null &&
      sync.status == 'resolution_required' &&
      sync.lastError == kXeroContactMismatchMessage &&
      (sync.xeroInvoiceId ?? '').isEmpty;
}

bool _isTaxMismatch(InvoiceDocumentModel invoice) {
  final sync = invoice.accountingSync;
  return sync != null &&
      sync.status == 'resolution_required' &&
      sync.lastError == kXeroTaxMismatchMessage &&
      (sync.xeroInvoiceId ?? '').isEmpty &&
      (sync.lastKnownXeroInvoiceId ?? '').isNotEmpty &&
      (sync.lastKnownXeroOrganisationId ?? '').isNotEmpty;
}

/// The one invoice of a job to send with `recovery: true`, or null.
/// Mirrors the web's `getRecoverableInvoiceForJob`.
InvoiceDocumentModel? recoverableInvoice(List<InvoiceDocumentModel> invoices) {
  final candidates = invoices.where(isInvoiceSyncable).toList();

  final exhausted = candidates.where(isExhaustedRecoveryEligible).toList();
  if (exhausted.isNotEmpty) {
    return exhausted.length == 1 ? exhausted.first : null;
  }

  for (final matches in [_isContactMismatch, _isTaxMismatch]) {
    final found = candidates.where(matches).toList();
    if (found.length == 1) return found.first;
    if (found.isNotEmpty) {
      // A deposit and its final invoice fail together: deposit goes first.
      for (final invoice in found) {
        if (invoice.invoiceType == 'deposit') return invoice;
      }
      return null;
    }
  }
  return null;
}

/// The invoices that decide a job's Xero status. Mirrors the web's
/// `getXeroInvoicesForJob`.
Iterable<InvoiceDocumentModel> _statusInvoices(
  Iterable<InvoiceDocumentModel> invoices,
) => invoices.where((i) => i.hasStoredType && isInvoiceSyncable(i));

/// Synced when every invoice of the job is in Xero, generated or not. A job
/// with no invoice documents goes by its own record. Mirrors the web's
/// `isJobAccountingSynced`.
bool isXeroJobSynced(
  Iterable<InvoiceDocumentModel> invoices,
  Map<String, dynamic>? jobSync,
) {
  final relevant = _statusInvoices(invoices);
  if (relevant.isNotEmpty) return relevant.every(isVerifiedXeroInvoiceSync);
  return jobSync?['provider'] == 'xero' &&
      jobSync?['synced'] == true &&
      (jobSync?['invoiceId']?.toString() ?? '').isNotEmpty;
}

/// A completed job, or any job with a numbered invoice (a deposit, say).
bool canManuallySyncXeroJob(
  String jobStatus,
  Iterable<InvoiceDocumentModel> invoices,
) =>
    jobStatus.toLowerCase() == 'completed' ||
    _statusInvoices(invoices).any((i) => i.invoiceNumber.trim().isNotEmpty);

/// Mirrors the web's `isJobBulkSyncable`; the caller drops excluded jobs.
bool isXeroJobBulkSyncable(
  String jobStatus,
  Iterable<InvoiceDocumentModel> invoices,
  Map<String, dynamic>? jobSync,
) {
  final status = jobStatus.toLowerCase();
  if (status == 'completed' && !isXeroJobSynced(invoices, jobSync)) return true;
  return status != 'cancelled' &&
      _statusInvoices(invoices).any(
        (i) => isInvoiceReadyForXero(i) && !isVerifiedXeroInvoiceSync(i),
      );
}

/// The invoice whose state represents a job: the one needing most attention.
/// A job only reads as synced when every ready invoice is synced.
InvoiceDocumentModel? invoiceForSyncDisplay(
  Iterable<InvoiceDocumentModel> invoices,
) {
  int rank(InvoiceDocumentModel invoice) {
    if (isVerifiedXeroInvoiceSync(invoice)) return 4;
    switch (invoice.accountingSync?.status) {
      case 'resolution_required':
        return 0;
      case 'failed':
        return 1;
      case 'syncing':
        return 2;
      default:
        return 3;
    }
  }

  final ready = invoices
      .where((i) => isInvoiceSyncable(i) && isInvoiceReadyForXero(i))
      .toList()
    ..sort((a, b) => rank(a).compareTo(rank(b)));
  return ready.isEmpty ? null : ready.first;
}

enum XeroInvoiceSyncState {
  notConnected,
  manualOnly,
  awaitingIssuance,
  awaitingSync,
  syncing,
  synced,
  retrying,
  needsAttention,
}

extension XeroInvoiceSyncStateUI on XeroInvoiceSyncState {
  String get label {
    switch (this) {
      case XeroInvoiceSyncState.notConnected:
        return 'Not connected';
      case XeroInvoiceSyncState.manualOnly:
        return 'Manual sync only';
      case XeroInvoiceSyncState.awaitingIssuance:
        return 'Awaiting invoice';
      case XeroInvoiceSyncState.awaitingSync:
        return 'Awaiting Xero sync';
      case XeroInvoiceSyncState.syncing:
        return 'Syncing...';
      case XeroInvoiceSyncState.synced:
        return 'Synced to Xero';
      case XeroInvoiceSyncState.retrying:
        return 'Retrying automatically';
      case XeroInvoiceSyncState.needsAttention:
        return 'Needs attention';
    }
  }

  Color get color {
    switch (this) {
      case XeroInvoiceSyncState.notConnected:
      case XeroInvoiceSyncState.awaitingIssuance:
        return Colors.grey;
      case XeroInvoiceSyncState.manualOnly:
      case XeroInvoiceSyncState.awaitingSync:
        return Colors.purple;
      case XeroInvoiceSyncState.syncing:
        return Colors.blue;
      case XeroInvoiceSyncState.synced:
        return Colors.green;
      case XeroInvoiceSyncState.retrying:
        return Colors.orange;
      case XeroInvoiceSyncState.needsAttention:
        return Colors.red;
    }
  }

  IconData get icon {
    switch (this) {
      case XeroInvoiceSyncState.notConnected:
      case XeroInvoiceSyncState.awaitingIssuance:
        return Icons.hourglass_empty;
      case XeroInvoiceSyncState.manualOnly:
      case XeroInvoiceSyncState.awaitingSync:
        return Icons.cloud_upload_outlined;
      case XeroInvoiceSyncState.syncing:
        return Icons.sync;
      case XeroInvoiceSyncState.synced:
        return Icons.check_circle_outline;
      case XeroInvoiceSyncState.retrying:
        return Icons.refresh;
      case XeroInvoiceSyncState.needsAttention:
        return Icons.error_outline;
    }
  }
}

/// Pure state derivation matching §5.2 display rules
XeroInvoiceSyncState deriveXeroSyncState({
  required bool isXeroConnected,
  required bool autoSync,
  InvoiceDocumentModel? invoice,
}) {
  if (!isXeroConnected) {
    return XeroInvoiceSyncState.notConnected;
  }
  if (invoice == null || !isInvoiceReadyForXero(invoice)) {
    return XeroInvoiceSyncState.awaitingIssuance;
  }

  final sync = invoice.accountingSync;
  if (isVerifiedXeroInvoiceSync(invoice)) {
    return XeroInvoiceSyncState.synced;
  }

  final status = sync?.status?.toLowerCase();
  if (status == 'syncing') {
    return XeroInvoiceSyncState.syncing;
  }
  if (status == 'failed') {
    return XeroInvoiceSyncState.retrying;
  }
  if (status == 'resolution_required') {
    return XeroInvoiceSyncState.needsAttention;
  }

  if (!autoSync) {
    return XeroInvoiceSyncState.manualOnly;
  }

  return XeroInvoiceSyncState.awaitingSync;
}

/// How a payment record's own push to Xero stands.
enum XeroPaymentSyncBadge { synced, syncing, setupNeeded, needsAttention }

/// Reads `providerMetadata.xeroSyncStatus` as the backend writes it. Null when
/// the payment has no Xero state.
XeroPaymentSyncBadge? xeroPaymentSyncBadge(String? status) {
  switch (status) {
    case null:
    case '':
      return null;
    case 'synced':
      return XeroPaymentSyncBadge.synced;
    case 'syncing':
      return XeroPaymentSyncBadge.syncing;
    case 'awaiting_configuration':
      return XeroPaymentSyncBadge.setupNeeded;
    default:
      // resolution_required, overpayment_not_supported,
      // idempotency_window_expired
      return XeroPaymentSyncBadge.needsAttention;
  }
}

extension XeroPaymentSyncBadgeUI on XeroPaymentSyncBadge {
  String get label => switch (this) {
        XeroPaymentSyncBadge.synced => 'Xero Synced',
        XeroPaymentSyncBadge.syncing => 'Xero Syncing',
        XeroPaymentSyncBadge.setupNeeded => 'Xero setup needed',
        XeroPaymentSyncBadge.needsAttention => 'Xero needs attention',
      };

  Color get color => switch (this) {
        XeroPaymentSyncBadge.synced => Colors.green,
        XeroPaymentSyncBadge.syncing => Colors.blue,
        XeroPaymentSyncBadge.setupNeeded => Colors.orange,
        XeroPaymentSyncBadge.needsAttention => Colors.red,
      };

  IconData get icon => switch (this) {
        XeroPaymentSyncBadge.synced => Icons.check_circle_outline,
        XeroPaymentSyncBadge.syncing => Icons.sync,
        XeroPaymentSyncBadge.setupNeeded => Icons.settings_outlined,
        XeroPaymentSyncBadge.needsAttention => Icons.error_outline,
      };
}
