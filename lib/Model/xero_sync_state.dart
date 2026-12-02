import 'package:flutter/material.dart';
import 'invoice_model.dart';

/// Exhausted automatic retry threshold message from backend
const String kXeroExhaustedRetryMessage =
    'Automatic Xero invoice retry limit (8) reached; manual investigation is required.';

/// Issuance predicate: tracking.status == 'sent' && tracking.messageId is not empty
bool isInvoiceIssued(InvoiceDocumentModel invoice) {
  final status = invoice.tracking?.status;
  final msgId = invoice.tracking?.messageId;
  return status == 'sent' && (msgId != null && msgId.trim().isNotEmpty);
}

/// Syncable type predicate: not combined invoice && type in [full, deposit, final]
bool isInvoiceSyncable(InvoiceDocumentModel invoice) {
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
      sync.lastError == kXeroExhaustedRetryMessage &&
      (sync.nextAttemptAt == null || sync.nextAttemptAt!.isBefore(DateTime.now()));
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
        return 'Awaiting invoice issuance';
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
  if (invoice == null || !isInvoiceIssued(invoice)) {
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

  if (isInvoiceIssued(invoice) && (sync == null || sync.status == null)) {
    return autoSync ? XeroInvoiceSyncState.awaitingSync : XeroInvoiceSyncState.manualOnly;
  }

  if (!autoSync) {
    return XeroInvoiceSyncState.manualOnly;
  }

  return XeroInvoiceSyncState.awaitingSync;
}
