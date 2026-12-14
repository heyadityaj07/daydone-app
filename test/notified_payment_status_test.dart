import 'package:day_done/model/payment_update.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? status(List<dynamic> records, {String? id, int? index}) =>
      notifiedPaymentStatus(
        records,
        paymentRecordId: id,
        paymentRecordIndex: index,
        amount: 200,
      );

  test('follows the payment by id through approval and rejection', () {
    for (final s in ['pending_verification', 'verified', 'rejected']) {
      final records = [
        {'paymentRecordId': 'other', 'amount': 200, 'status': 'verified'},
        {'paymentRecordId': 'p1', 'amount': 200, 'status': s},
      ];
      expect(status(records, id: 'p1', index: 0), s);
    }
  });

  test('older notifications use position, only if the amount matches', () {
    final records = [
      {'amount': 200, 'status': 'pending_verification'},
      {'amount': 50, 'status': 'pending_verification'},
    ];
    expect(status(records, index: 0), 'pending_verification');
    expect(status(records, index: 1), isNull);
    expect(status(records, index: 5), isNull);
  });

  test('a removed payment has no status', () {
    expect(status([], id: 'p1'), isNull);
  });
}
