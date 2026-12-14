import 'package:day_done/model/payment_setup.dart';
import 'package:flutter_test/flutter_test.dart';

const _bank = {
  'accountName': 'A',
  'accountNumber': '12345678',
  'sortCode': '00-00-00',
  'bankName': 'B',
};
const _stripe = {
  'accountId': 'acct_1',
  'chargesEnabled': true,
  'payoutsEnabled': true,
};

void main() {
  test('nothing set up: only cash is available', () {
    final tenant = {'businessName': 'X'};
    expect(isPaymentMethodAvailable(tenant, 'cash'), true);
    expect(isPaymentMethodAvailable(tenant, 'bank_transfer'), false);
    expect(isPaymentMethodAvailable(tenant, 'online_payment'), false);
    expect(needsPaymentSetup(tenant), true);
  });

  test('both set up: no note', () {
    final tenant = {'bankDetails': _bank, 'stripe': _stripe};
    expect(isPaymentMethodAvailable(tenant, 'bank_transfer'), true);
    expect(isPaymentMethodAvailable(tenant, 'online_payment'), true);
    expect(needsPaymentSetup(tenant), false);
  });

  test('half-finished setup does not count', () {
    expect(
      hasBankDetails({
        'bankDetails': {..._bank, 'sortCode': ''},
      }),
      false,
    );
    expect(
      hasActiveStripe({
        'stripe': {..._stripe, 'payoutsEnabled': false},
      }),
      false,
    );
  });

  test('nothing is ruled out before the business has loaded', () {
    expect(isPaymentMethodAvailable({}, 'online_payment'), true);
    expect(needsPaymentSetup({}), false);
  });
}
