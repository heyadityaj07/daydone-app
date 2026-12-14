import 'package:day_done/model/invoice_selection.dart';
import 'package:day_done/model/invoice_model.dart';
import 'package:day_done/model/payment_update.dart';
import 'package:day_done/model/xero_sync_report.dart';
import 'package:day_done/model/xero_sync_state.dart';
import 'package:day_done/services/payment_identity_service.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> record(String id, num amount, String status) => {
  'paymentRecordId': id,
  'amount': amount,
  'status': status,
};

void main() {
  final xero = record('xero_1', 400, 'succeeded');
  final pending = record('pay_1', 100, 'pending_verification');
  Map<String, dynamic> job(List<Map<String, dynamic>> records) => {
    'totalAmount': 1000,
    'paymentRecords': records,
  };
  Map<String, dynamic> decide(
    Map<String, dynamic> j,
    int index, {
    bool approve = false,
  }) => decidePayment(
    j,
    index: index,
    approve: approve,
    userId: 'u1',
    decidedAt: 'now',
    rejectionReason: 'not received',
  );

  group('recording a payment', () {
    test('keeps a payment that came from Xero', () {
      final result = addPayment(
        job([xero]),
        record('manual_1', 100, 'succeeded'),
      );
      expect(result['paymentRecords'], hasLength(2));
      expect(result['amountPaid'], 500);
      expect(result['remainingAmount'], 500);
      expect(result['paymentStatus'], 'partial');
    });

    test('refuses more than is owed once Xero has paid part', () {
      expect(
        () => addPayment(job([xero]), record('manual_1', 700, 'succeeded')),
        throwsA(isA<PaymentUpdateException>()),
      );
    });

    test('refuses the same payment twice', () {
      expect(
        () => addPayment(job([xero]), xero),
        throwsA(isA<PaymentUpdateException>()),
      );
    });
  });

  group('retrying a manual payment', () {
    test('does not add one that was already saved', () {
      final saved = record('manual_1', 600, 'succeeded');
      final result = addPaymentOnce(job([xero, saved]), saved);
      expect(result['paymentRecords'], hasLength(2));
      expect(result['amountPaid'], 1000);
      expect(result['paymentStatus'], 'paid');
    });

    test('adds one that was not saved', () {
      final result = addPaymentOnce(
        job([xero]),
        record('manual_1', 100, 'succeeded'),
      );
      expect(result['amountPaid'], 500);
    });
  });

  group('verifying a payment', () {
    test('rejecting one leaves the job part paid by the others', () {
      final result = decide(job([xero, pending]), 1);
      expect(result['paymentStatus'], 'partial');
      expect(result['amountPaid'], 400);
      expect(result['paymentRecords'][0], xero);
      expect(result['paymentRecords'][1]['status'], 'rejected');
      expect(result['paymentRecords'][1]['rejectionReason'], 'not received');
    });

    test('rejecting leaves a fully paid job paid', () {
      final result = decide(
        job([record('xero_1', 1000, 'succeeded'), pending]),
        1,
      );
      expect(result['paymentStatus'], 'paid');
    });

    test('approving totals confirmed payments once', () {
      final result = decide(job([xero, pending]), 1, approve: true);
      expect(result['amountPaid'], 500);
      expect(result['paymentRecords'][1]['verifiedBy'], 'u1');
    });

    test('a payment already handled is not changed again', () {
      expect(
        () => decide(job([xero, pending]), 0),
        throwsA(isA<PaymentUpdateException>()),
      );
    });

    test('finds the payment by id after others were added', () {
      expect(findPendingPayment([pending, xero], pending), 0);
      expect(findPendingPayment([xero, pending], pending), 1);
      expect(findPendingPayment([xero], pending), -1);
    });
  });

  group('payment named by a notification', () {
    final first = record('cust_1', 100, 'pending_verification');
    final second = record('cust_2', 100, 'pending_verification');
    int find(List<dynamic> records, {String? id, int? index, num amount = 100}) =>
        findNotifiedPayment(
          records,
          paymentRecordId: id,
          paymentRecordIndex: index,
          amount: amount,
        );

    test('is matched by id, wherever it now is', () {
      expect(find([xero, first, second], id: 'cust_2', index: 0), 2);
    });

    test('of two equal amounts, only the named one is updated', () {
      final records = [first, second];
      final result = decide(
        job(records),
        find(records, id: 'cust_2'),
        approve: true,
      );
      expect(result['paymentRecords'][0], first);
      expect(result['paymentRecords'][1]['status'], 'verified');
      expect(result['amountPaid'], 100);
    });

    test('without an id falls back to the position', () {
      expect(find([first, second], index: 1), 1);
      expect(find([first, second], id: '', index: 1), 1);
    });

    test('the position must hold a pending payment of that amount', () {
      expect(find([xero, first], index: 0, amount: 400), -1);
      expect(find([first], index: 0, amount: 250), -1);
      expect(find([first], index: 5), -1);
      expect(find([first], index: -1), -1);
    });

    test('with neither id nor position nothing matches, even by amount', () {
      expect(find([first]), -1);
    });

    test('an unknown id does not fall back to the position', () {
      expect(find([first], id: 'gone', index: 0), -1);
    });

    test('an already handled payment changes nothing', () {
      final handled = record('cust_1', 100, 'verified');
      final index = find([handled, second], id: 'cust_1', index: 1);
      expect(index, -1);
      expect(
        () => decide(job([handled, second]), index),
        throwsA(isA<PaymentUpdateException>()),
      );
    });
  });

  group('status comes from the stored total', () {
    // Line items worth less than the stored total, as with an unsaved edit.
    Map<String, dynamic> stored(List<Map<String, dynamic>> records) => {
      ...job(records),
      'tasks': [
        {'name': 'unsaved', 'price': 50, 'quantity': 1},
      ],
    };

    test('when approving', () {
      final result = decide(stored([pending]), 0, approve: true);
      expect(result['paymentStatus'], 'partial');
      expect(result['remainingAmount'], 900);
    });

    test('when rejecting', () {
      final result = decide(stored([xero, pending]), 1);
      expect(result['remainingAmount'], 600);
    });

    test('when recording, including the overpayment limit', () {
      final result = addPayment(
        stored([]),
        record('manual_1', 100, 'succeeded'),
      );
      expect(result['paymentStatus'], 'partial');
      expect(result['remainingAmount'], 900);
    });
  });

  test('a job edit does not write payments or sync state', () {
    expect(
      withoutServerOwnedFields({
        'title': 'a',
        'totalAmount': 10,
        'paymentRecords': [],
        'paymentStatus': 'pending',
        'amountPaid': 0,
        'remainingAmount': 10,
        'accountingSync': null,
      }),
      {'title': 'a', 'totalAmount': 10},
    );
  });

  test('a part-paid deposit is still a deposit payment', () {
    String stage(num paid, [String terms = 'deposit_50']) =>
        paymentStageFor(total: 1000, paid: paid, terms: terms);
    expect(stage(0), 'deposit');
    expect(stage(200), 'deposit');
    expect(stage(500), 'final');
    expect(stage(1000), 'final');
    expect(stage(200, 'net_30'), 'full');
  });

  group('invoice for a manual payment', () {
    String? match(String type) => PaymentIdentityService.matchPaymentInvoice(
      {
        'd': {'jobId': 'j', 'tenantId': 't', 'invoiceType': 'deposit'},
        'x': {'jobId': 'j', 'tenantId': 'other', 'invoiceType': 'final'},
      },
      jobId: 'j',
      tenantId: 't',
      invoiceType: type,
    );

    test('matches the exact type', () => expect(match('deposit'), 'd'));
    test('never falls back to another type or tenant', () {
      expect(match('final'), isNull);
      expect(match('full'), isNull);
    });
  });

  group('invoice named on a reminder link', () {
    final invoices = <Map<String, dynamic>>[
      {'id': 'stub', 'jobId': 'j', 'type': 'deposit'},
      {'id': 'old', 'jobId': 'j', 'invoiceTitle': 'DEPOSIT INVOICE'},
      {'id': 'new', 'jobId': 'j', 'invoiceType': 'deposit', 'invoiceNumber': 'INV-1'},
      {'id': 'other', 'jobId': 'k', 'invoiceType': 'full'},
    ];

    test('prefers the numbered invoice', () {
      expect(selectPersistedInvoice(invoices, 'j', 'deposit')?['id'], 'new');
    });

    test('reads the type of an old invoice from its title', () {
      expect(
        selectPersistedInvoice(invoices.sublist(0, 2), 'j', 'deposit')?['id'],
        'old',
      );
    });

    test('is null when there is none of that type', () {
      expect(selectPersistedInvoice(invoices, 'j', 'full'), isNull);
    });
  });

  test('recovery is offered during a retry-after wait, as on the web', () {
    final invoice = InvoiceDocumentModel(
      id: 'i',
      invoiceType: 'full',
      accountingSync: InvoiceAccountingSync(
        status: 'resolution_required',
        retryable: false,
        attemptCount: 8,
        lastError: kXeroExhaustedRetryMessage,
        nextAttemptAt: DateTime.now().add(const Duration(hours: 1)),
      ),
    );
    expect(isExhaustedRecoveryEligible(invoice), true);
  });

  test('sync errors read as they do on the web', () {
    expect(xeroErrorMessage('Token refresh failed'), contains('reconnect'));
    expect(xeroErrorMessage('Xero not connected'), contains('not connected'));
    expect(
      xeroErrorMessage(
        'Invoice documents exist, but none are issued and eligible for Xero sync.',
      ),
      kXeroInvoiceNotGeneratedMessage,
    );
    expect(xeroErrorMessage('Something else'), 'Something else');
  });
}
