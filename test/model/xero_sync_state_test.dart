import 'package:day_done/model/invoice_model.dart';
import 'package:day_done/model/xero_sync_state.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Xero Sync State Predicates', () {
    test('isInvoiceIssued requires sent status and non-empty messageId', () {
      final unissued = InvoiceDocumentModel(
        id: 'inv_1',
        invoiceType: 'full',
        tracking: InvoiceTracking(status: 'draft'),
      );
      expect(isInvoiceIssued(unissued), false);

      final sentNoMsg = InvoiceDocumentModel(
        id: 'inv_2',
        invoiceType: 'full',
        tracking: InvoiceTracking(status: 'sent', messageId: ''),
      );
      expect(isInvoiceIssued(sentNoMsg), false);

      final issued = InvoiceDocumentModel(
        id: 'inv_3',
        invoiceType: 'full',
        tracking: InvoiceTracking(status: 'sent', messageId: 'msg_123'),
      );
      expect(isInvoiceIssued(issued), true);
    });

    test('isInvoiceSyncable excludes combined invoices and invalid types', () {
      final combinedByTitle = InvoiceDocumentModel(
        id: 'inv_1',
        invoiceType: 'full',
        invoiceTitle: 'Combined Invoice',
      );
      expect(isInvoiceSyncable(combinedByTitle), false);

      final combinedByJobIds = InvoiceDocumentModel(
        id: 'inv_2',
        invoiceType: 'full',
        jobIds: ['job1', 'job2'],
      );
      expect(isInvoiceSyncable(combinedByJobIds), false);

      final validFull = InvoiceDocumentModel(
        id: 'inv_3',
        invoiceType: 'full',
      );
      expect(isInvoiceSyncable(validFull), true);

      final validDeposit = InvoiceDocumentModel(
        id: 'inv_4',
        invoiceType: 'deposit',
      );
      expect(isInvoiceSyncable(validDeposit), true);

      final validFinal = InvoiceDocumentModel(
        id: 'inv_5',
        invoiceType: 'final',
      );
      expect(isInvoiceSyncable(validFinal), true);

      final invalidType = InvoiceDocumentModel(
        id: 'inv_6',
        invoiceType: 'quote',
      );
      expect(isInvoiceSyncable(invalidType), false);
    });

    test('isVerifiedXeroInvoiceSync verifies full Xero sync contract', () {
      final unverified = InvoiceDocumentModel(
        id: 'inv_1',
        invoiceType: 'full',
        accountingSync: InvoiceAccountingSync(
          provider: 'xero',
          status: 'synced',
          synced: true,
          xeroInvoiceId: '', // missing
        ),
      );
      expect(isVerifiedXeroInvoiceSync(unverified), false);

      final verified = InvoiceDocumentModel(
        id: 'inv_2',
        invoiceType: 'full',
        accountingSync: InvoiceAccountingSync(
          provider: 'xero',
          status: 'synced',
          synced: true,
          xeroInvoiceId: 'xero_inv_999',
        ),
      );
      expect(isVerifiedXeroInvoiceSync(verified), true);
    });

    test('isExhaustedRecoveryEligible matches strict criteria', () {
      final eligible = InvoiceDocumentModel(
        id: 'inv_1',
        invoiceType: 'full',
        accountingSync: InvoiceAccountingSync(
          provider: 'xero',
          status: 'resolution_required',
          retryable: false,
          attemptCount: 8,
          lastError: kXeroExhaustedRetryMessage,
        ),
      );
      expect(isExhaustedRecoveryEligible(eligible), true);

      final notExhaustedYet = InvoiceDocumentModel(
        id: 'inv_2',
        invoiceType: 'full',
        accountingSync: InvoiceAccountingSync(
          provider: 'xero',
          status: 'failed',
          retryable: true,
          attemptCount: 3,
        ),
      );
      expect(isExhaustedRecoveryEligible(notExhaustedYet), false);
    });
  });

  group('deriveXeroSyncState', () {
    test('returns notConnected when Xero is not connected', () {
      expect(
        deriveXeroSyncState(isXeroConnected: false, autoSync: true),
        XeroInvoiceSyncState.notConnected,
      );
    });

    test('returns awaitingIssuance when invoice is null or unissued', () {
      expect(
        deriveXeroSyncState(
          isXeroConnected: true,
          autoSync: true,
          invoice: null,
        ),
        XeroInvoiceSyncState.awaitingIssuance,
      );

      final unissued = InvoiceDocumentModel(
        id: 'inv_1',
        invoiceType: 'full',
        tracking: InvoiceTracking(status: 'draft'),
      );
      expect(
        deriveXeroSyncState(
          isXeroConnected: true,
          autoSync: true,
          invoice: unissued,
        ),
        XeroInvoiceSyncState.awaitingIssuance,
      );
    });

    test('returns synced for verified sync invoice', () {
      final synced = InvoiceDocumentModel(
        id: 'inv_1',
        invoiceType: 'full',
        tracking: InvoiceTracking(status: 'sent', messageId: 'msg_1'),
        accountingSync: InvoiceAccountingSync(
          provider: 'xero',
          status: 'synced',
          synced: true,
          xeroInvoiceId: 'xero_123',
        ),
      );
      expect(
        deriveXeroSyncState(
          isXeroConnected: true,
          autoSync: true,
          invoice: synced,
        ),
        XeroInvoiceSyncState.synced,
      );
    });

    test('returns needsAttention for resolution_required', () {
      final attention = InvoiceDocumentModel(
        id: 'inv_1',
        invoiceType: 'full',
        tracking: InvoiceTracking(status: 'sent', messageId: 'msg_1'),
        accountingSync: InvoiceAccountingSync(
          provider: 'xero',
          status: 'resolution_required',
          retryable: false,
          attemptCount: 8,
          lastError: kXeroExhaustedRetryMessage,
        ),
      );
      expect(
        deriveXeroSyncState(
          isXeroConnected: true,
          autoSync: true,
          invoice: attention,
        ),
        XeroInvoiceSyncState.needsAttention,
      );
    });
  });
}
