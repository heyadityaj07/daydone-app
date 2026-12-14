import 'package:day_done/model/invoice_model.dart';
import 'package:day_done/model/money.dart';
import 'package:day_done/model/xero_sync_report.dart';
import 'package:day_done/model/xero_sync_state.dart';
import 'package:day_done/services/invoice_delivery.dart';
import 'package:flutter_test/flutter_test.dart';

InvoiceDocumentModel invoice(
  String id, {
  String type = 'full',
  Map<String, dynamic>? sync,
  Map<String, dynamic> extra = const {},
}) => InvoiceDocumentModel.fromMap({
  'invoiceType': type,
  'invoiceNumber': 'INV-$id',
  if (sync != null) 'accountingSync': sync,
  ...extra,
}, id: id);

const synced = {
  'provider': 'xero',
  'status': 'synced',
  'synced': true,
  'xeroInvoiceId': 'x1',
};

const mismatch = {
  'status': 'resolution_required',
  'lastError': kXeroContactMismatchMessage,
};

void main() {
  group('sync eligibility', () {
    test('a numbered invoice that was never emailed awaits sync', () {
      expect(
        deriveXeroSyncState(
          isXeroConnected: true,
          autoSync: true,
          invoice: invoice('1'),
        ),
        XeroInvoiceSyncState.awaitingSync,
      );
    });

    test('deposit revenue records are not invoices', () {
      final stub = InvoiceDocumentModel.fromMap({'type': 'deposit'}, id: 's');
      expect(isInvoiceSyncable(stub), false);
      expect(invoiceForSyncDisplay([stub]), isNull);
    });

    test('combined invoices are excluded', () {
      final combined = invoice(
        'c',
        extra: {
          'jobIds': ['a', 'b'],
        },
      );
      expect(invoiceForSyncDisplay([combined]), isNull);
    });

    test('a job is not shown synced while one invoice is unsynced', () {
      final shown = invoiceForSyncDisplay([
        invoice('d', type: 'deposit', sync: synced),
        invoice('f', type: 'final'),
      ]);
      expect(shown!.id, 'f');
    });
  });

  group('recovery', () {
    test('contact mismatch recovers the deposit first', () {
      final found = recoverableInvoice([
        invoice('f', type: 'final', sync: mismatch),
        invoice('d', type: 'deposit', sync: mismatch),
      ]);
      expect(found!.id, 'd');
    });

    test('tax mismatch needs the recorded Xero invoice and organisation', () {
      const base = {
        'status': 'resolution_required',
        'lastError': kXeroTaxMismatchMessage,
      };
      expect(recoverableInvoice([invoice('1', sync: base)]), isNull);
      expect(
        recoverableInvoice([
          invoice(
            '1',
            sync: {
              ...base,
              'lastKnownXeroInvoiceId': 'x',
              'lastKnownXeroOrganisationId': 'o',
            },
          ),
        ]),
        isNotNull,
      );
    });
  });

  group('sync results', () {
    final partial = XeroSyncResult.fromMap({
      'success': false,
      'status': 'partially_synced',
      'invoices': [
        {'invoiceType': 'deposit', 'invoiceNumber': 'INV-1', 'outcome': 'synced'},
        {'invoiceType': 'final', 'outcome': 'skipped', 'reason': 'Not generated yet.'},
      ],
    });

    test('lists each invoice', () {
      expect(
        partial.summary,
        'Deposit invoice INV-1: synced\nFinal invoice: skipped (Not generated yet.)',
      );
    });

    test('shows the backend reason', () {
      final result = XeroSyncResult.fromMap({
        'success': false,
        'reason': 'Contact name already exists',
      });
      expect(result.summary, 'Contact name already exists');
    });

    test('bulk report counts per invoice and treats combined as skipped', () {
      final report = XeroBulkSyncReport()
        ..addResult('JOB-1', partial)
        ..addError('JOB-2', 'Xero sync is not currently supported for combined invoices.')
        ..addError('JOB-3', 'boom');
      expect(report.headline, '1 synced, 2 skipped, 1 failed');
    });
  });

  group('deliverInvoice', () {
    late List<String> calls;
    Future<InvoiceDeliveryResult> send({
      Map? preferences,
      String email = 'a@b.test',
      String phone = '+447700900123',
      String? failing,
    }) {
      calls = [];
      return deliverInvoice(
        payload: {},
        preferences: preferences,
        email: email,
        phone: phone,
        call: (name, payload) async {
          final step = payload['generateOnly'] == true ? 'generate' : name;
          calls.add(step);
          if (step == failing) throw Exception('nope');
        },
      );
    }

    test('defaults to email only, after generating', () async {
      await send();
      expect(calls, ['generate', 'sendInvoiceEmail']);
    });

    test('supports a customer with only a mobile number', () async {
      final result = await send(preferences: {'sms': true}, email: '');
      expect(calls, ['generate', 'sendInvoiceSMS']);
      expect(result.delivered, true);
    });

    test('still generates when delivery is switched off', () async {
      final result = await send(preferences: {'email': false, 'sms': false});
      expect(calls, ['generate']);
      expect(result.delivered, false);
      expect(result.error, contains('switched off'));
    });

    test('one failed channel does not block the other', () async {
      final result = await send(
        preferences: {'email': true, 'sms': true},
        failing: 'sendInvoiceEmail',
      );
      expect(result.sentVia, ['SMS']);
      expect(result.error, 'Email: nope');
    });

    test('a failed send still says the invoice was generated', () async {
      final result = await send(failing: 'sendInvoiceEmail');
      expect(result.delivered, false);
      expect(result.error, 'The invoice was generated but not sent. Email: nope');
    });

    test('nothing is sent if generation fails', () async {
      final result = await send(failing: 'generate');
      expect(calls, ['generate']);
      expect(result.delivered, false);
      expect(result.error, contains('could not be generated'));
    });
  });

  test('payment status ignores float residue', () {
    expect(paymentStatusFor(1905.8400000000001, 1905.84), 'paid');
    expect(paymentStatusFor(100, 40), 'partial');
    expect(paymentStatusFor(100, 0), 'pending');
    expect(paymentStatusFor(0.004, 0), 'pending');
  });

  test('deposit record ids match the web', () {
    expect(depositRecordId('j1'), 'deposit_j1');
    expect(depositRecordId('j1', 'bulk_c_1'), 'deposit_bulk_c_1_j1');
  });

  test('a combined invoice respects the email preference', () {
    expect(
      combinedInvoiceBlocker({'email': false, 'sms': true}, 'a@b.test'),
      contains('switched off'),
    );
    expect(combinedInvoiceBlocker(null, ''), contains('email address'));
    expect(combinedInvoiceBlocker(null, 'a@b.test'), isNull);
  });

  test('float residue is not money owed', () {
    expect(outstandingAmount(1905.8400000000001, 1905.84), 0);
    expect(isOutstanding(0.004), false);
    expect(isOutstanding(0.01), true);
  });

  group("row Send amount, as the web's handleDirectSend", () {
    Map<String, dynamic> job({
      String status = 'completed',
      String terms = 'due_on_completion',
    }) => {
      'totalAmount': 1000,
      'status': status,
      'paymentTerms': terms,
      'paymentRecords': [
        {'amount': 300, 'status': 'succeeded'},
      ],
    };

    test('payments are not deducted', () {
      expect(directSendAmount(job: job()), 1000);
    });

    test('an open deposit job asks for the deposit', () {
      expect(
        directSendAmount(job: job(status: 'scheduled', terms: 'deposit_50')),
        500,
      );
    });

    test('the persisted invoice gross wins', () {
      expect(
        directSendAmount(
          job: job(),
          invoice: {
            'financials': {'totalNet': 500, 'totalVAT': 100},
          },
        ),
        600,
      );
    });

    test('a zero gross falls back to the job total', () {
      expect(
        directSendAmount(job: job(), invoice: {'financials': {}}),
        1000,
      );
    });
  });

  test('only deposit_N terms are a deposit, as in the backend', () {
    expect(depositPercentageFor('deposit_50'), 50);
    expect(depositPercentageFor('deposit_100'), 100);
    for (final terms in ['net_30', 'total', 'due_on_completion', 'deposit_101', 'deposit_05', '50%', null]) {
      expect(depositPercentageFor(terms), 0, reason: '$terms');
    }
  });
}
