import 'package:day_done/services/xero_service.dart';
import 'package:flutter_test/flutter_test.dart';

XeroAccount account(String id, String code) => XeroAccount(
  accountId: id,
  code: code,
  name: 'Bank $id',
  type: 'BANK',
  status: 'ACTIVE',
);

void main() {
  group('saved payment account', () {
    final accounts = [account('id-1', '090'), account('id-2', '')];

    String? find(String id, String code) =>
        findXeroAccount(accounts, savedId: id, savedCode: code)?.accountId;

    test('is found by id or by code', () {
      expect(find('id-2', ''), 'id-2');
      expect(find('', '090'), 'id-1');
      // An account with no code is saved with its id as the code.
      expect(find('', 'id-2'), 'id-2');
    });

    test('is not found once it has gone from Xero', () {
      expect(find('id-9', '999'), isNull);
      expect(find('', ''), isNull);
    });
  });

  group('account choices', () {
    final banks = [account('id-1', '090'), account('id-2', '091')];
    final fees = [account('f-1', '404'), account('f-2', '405')];

    test('the saved id wins over a code that points elsewhere', () {
      expect(
        findXeroAccount(banks, savedId: 'id-2', savedCode: '090')?.accountId,
        'id-2',
      );
    });

    test('a fee account Xero no longer offers is not preselected', () {
      expect(resolveXeroExpenseCode(fees, '405'), '405');
      expect(resolveXeroExpenseCode(fees, '999'), isNull);
      expect(resolveXeroExpenseCode(fees, ''), isNull);
      expect(resolveXeroExpenseCode([fees.first], '999'), '404');
      expect(resolveXeroExpenseCode(const [], '404'), isNull);
    });

    String? check({
      bool hasPayment = true,
      bool feesOn = false,
      String? expense,
      List<XeroAccount>? payment,
    }) => xeroAccountSelectionError(
      paymentAccounts: payment ?? banks,
      hasPaymentAccount: hasPayment,
      feesEnabled: feesOn,
      expenseAccounts: fees,
      expenseCode: expense,
    );

    test('a payment account is required when Xero offers any', () {
      expect(check(hasPayment: false), contains('payment account'));
      expect(check(hasPayment: false, payment: const []), isNull);
      expect(check(), isNull);
    });

    test('a fee account is required only with fee deduction on', () {
      expect(check(feesOn: true), contains('expense account'));
      expect(check(feesOn: true, expense: '404'), isNull);
      expect(check(feesOn: false), isNull);
    });
  });

  group('return address', () {
    test('each environment returns to its own site', () {
      expect(
        xeroReturnUrl('daydone-testing'),
        'https://daydone-testing.web.app',
      );
      expect(
        xeroReturnUrl('daydone-83ae0'),
        'https://daydone-83ae0.web.app',
      );
    });

    test('an unknown project keeps the backend default', () {
      expect(xeroReturnUrl('something-else'), isNull);
    });
  });

  group('return from connecting', () {
    test('explains an organisation already used by another account', () {
      final message = accountingRedirectError({
        'accounting': 'error',
        'provider': 'xero',
        'code': 'xero_org_already_connected',
        'message': 'raw',
      });
      expect(message, contains('already connected to another DayDone account'));
    });

    test('passes on other errors', () {
      expect(
        accountingRedirectError({
          'accounting': 'error',
          'provider': 'xero',
          'message': 'access_denied',
        }),
        'Failed to connect Xero: access_denied',
      );
      expect(
        accountingRedirectError({'accounting': 'error'}),
        'Failed to connect accounting software',
      );
    });

    test('is silent on success and unrelated links', () {
      expect(accountingRedirectError({'accounting': 'success'}), isNull);
      expect(accountingRedirectError({'stripe': 'error'}), isNull);
    });
  });
}
