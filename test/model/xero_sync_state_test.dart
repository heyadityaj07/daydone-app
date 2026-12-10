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

  group('payment push badge', () {
    test('only a push in progress reads as syncing', () {
      expect(xeroPaymentSyncBadge('syncing'), XeroPaymentSyncBadge.syncing);
      expect(xeroPaymentSyncBadge('synced'), XeroPaymentSyncBadge.synced);
    });

    test('stopped pushes are not shown as still syncing', () {
      expect(
        xeroPaymentSyncBadge('awaiting_configuration'),
        XeroPaymentSyncBadge.setupNeeded,
      );
      for (final status in [
        'resolution_required',
        'overpayment_not_supported',
        'idempotency_window_expired',
      ]) {
        expect(
          xeroPaymentSyncBadge(status),
          XeroPaymentSyncBadge.needsAttention,
        );
      }
    });

    test('payments that never touched Xero have no badge', () {
      expect(xeroPaymentSyncBadge(null), isNull);
      expect(xeroPaymentSyncBadge(''), isNull);
    });
  });

  group('job status follows the web', () {
    InvoiceDocumentModel doc(
      String type, {
      String number = 'INV-1',
      bool synced = false,
    }) => InvoiceDocumentModel.fromMap({
      'jobId': 'job',
      'invoiceType': type,
      'invoiceNumber': number,
      if (synced)
        'accountingSync': {
          'provider': 'xero',
          'status': 'synced',
          'synced': true,
          'xeroInvoiceId': 'x-$type',
        },
    }, id: 'job_$type');

    const jobRecord = {'provider': 'xero', 'synced': true, 'invoiceId': 'x-1'};

    test('an unnumbered draft keeps the job unsynced', () {
      final invoices = [doc('deposit', synced: true), doc('final', number: '')];
      expect(isXeroJobSynced(invoices, jobRecord), isFalse);
      expect(isXeroJobSynced([doc('deposit', synced: true)], null), isTrue);
    });

    test('without invoices only a complete Xero record counts', () {
      expect(isXeroJobSynced(const [], jobRecord), isTrue);
      expect(
        isXeroJobSynced(const [], {...jobRecord, 'provider': 'quickbooks'}),
        isFalse,
      );
      expect(isXeroJobSynced(const [], {'synced': true}), isFalse);
      expect(isXeroJobSynced(const [], null), isFalse);
    });

    test('an older document with no stored type defers to the job record', () {
      final old = InvoiceDocumentModel.fromMap({
        'jobId': 'job',
        'invoiceNumber': 'INV-0',
      }, id: 'job');
      expect(isXeroJobSynced([old], jobRecord), isTrue);
    });

    test('a numbered invoice can be synced from any job status', () {
      expect(canManuallySyncXeroJob('cancelled', [doc('deposit')]), isTrue);
      expect(canManuallySyncXeroJob('scheduled', [doc('deposit')]), isTrue);
      expect(
        canManuallySyncXeroJob('scheduled', [doc('deposit', number: '')]),
        isFalse,
      );
      expect(canManuallySyncXeroJob('completed', const []), isTrue);
    });

    test('bulk takes unsynced jobs but never an uncompleted cancelled one', () {
      expect(isXeroJobBulkSyncable('completed', const [], null), isTrue);
      expect(isXeroJobBulkSyncable('completed', const [], jobRecord), isFalse);
      expect(
        isXeroJobBulkSyncable('scheduled', [doc('deposit')], null),
        isTrue,
      );
      expect(
        isXeroJobBulkSyncable('cancelled', [doc('deposit')], null),
        isFalse,
      );
      expect(
        isXeroJobBulkSyncable('scheduled', [
          doc('deposit', synced: true),
        ], null),
        isFalse,
      );
    });
  });
}
