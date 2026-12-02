import 'package:day_done/model/payment_record.dart';
import 'package:day_done/services/payment_identity_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PaymentIdentityService', () {
    test('createPaymentRecordId generates unique IDs with valid prefix', () {
      final id1 = PaymentIdentityService.createPaymentRecordId('pay');
      final id2 = PaymentIdentityService.createPaymentRecordId('pay');

      expect(id1.startsWith('pay_'), true);
      expect(id2.startsWith('pay_'), true);
      expect(id1 != id2, true);

      final manualId = PaymentIdentityService.createPaymentRecordId('manual');
      expect(manualId.startsWith('manual_'), true);
    });

    test('buildInvoiceAllocation handles resolved vs unresolved correctly', () {
      final resolved = PaymentIdentityService.buildInvoiceAllocation(
        invoiceDocumentId: 'inv_123',
        invoiceType: 'deposit',
      );
      expect(resolved['status'], 'resolved');
      expect(resolved['invoiceDocumentId'], 'inv_123');
      expect(resolved['invoiceType'], 'deposit');
      expect(resolved.containsKey('reason'), false);

      final unresolved = PaymentIdentityService.buildInvoiceAllocation(
        invoiceDocumentId: null,
        invoiceType: 'final',
        reason: 'unresolved_invoice',
      );
      expect(unresolved['status'], 'unresolved');
      expect(unresolved['invoiceDocumentId'], null);
      expect(unresolved['invoiceType'], 'final');
      expect(unresolved['reason'], 'unresolved_invoice');
    });

    test('buildProviderMetadata produces canonical provider map', () {
      final meta = PaymentIdentityService.buildProviderMetadata(provider: 'daydone');
      expect(meta['provider'], 'daydone');
    });
  });

  group('PaymentRecord Model', () {
    test('effectiveInvoiceType prefers invoiceAllocation over top-level', () {
      final recordWithAlloc = PaymentRecord(
        paymentRecordId: 'pay_1',
        amount: 150.0,
        paymentMethod: 'cash',
        invoiceType: 'full',
        invoiceAllocation: {
          'status': 'resolved',
          'invoiceDocumentId': 'inv_1',
          'invoiceType': 'deposit',
        },
      );
      expect(recordWithAlloc.effectiveInvoiceType, 'deposit');

      final recordWithoutAlloc = PaymentRecord(
        paymentRecordId: 'pay_2',
        amount: 200.0,
        paymentMethod: 'bank_transfer',
        invoiceType: 'final',
      );
      expect(recordWithoutAlloc.effectiveInvoiceType, 'final');
    });

    test('toMap and fromMap serialize and deserialize cleanly', () {
      final record = PaymentRecord(
        paymentRecordId: 'pay_100_abc',
        amount: 75.50,
        currency: 'GBP',
        paymentMethod: 'cash',
        status: 'succeeded',
        type: 'manual',
        invoiceType: 'full',
        notes: 'Handed cash on site',
        referenceNumber: 'REF123',
        invoiceAllocation: {
          'status': 'unresolved',
          'invoiceDocumentId': null,
          'invoiceType': 'full',
          'reason': 'unresolved_invoice',
        },
        providerMetadata: {
          'provider': 'daydone',
          'xeroSyncStatus': 'synced',
        },
      );

      final map = record.toMap();
      expect(map['paymentRecordId'], 'pay_100_abc');
      expect(map['amount'], 75.50);
      expect(map['notes'], 'Handed cash on site');

      final fromMap = PaymentRecord.fromMap(map);
      expect(fromMap.paymentRecordId, 'pay_100_abc');
      expect(fromMap.amount, 75.50);
      expect(fromMap.xeroSyncStatus, 'synced');
      expect(fromMap.notes, 'Handed cash on site');
      expect(fromMap.effectiveInvoiceType, 'full');
    });
  });
}
