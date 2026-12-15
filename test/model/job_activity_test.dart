import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/model/job_activity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  JobActivityView view(Map<String, dynamic> event) => JobActivityView.fromEvent(
    event,
    employees: [
      {'id': 'u1', 'fullName': 'Sam Lee'},
    ],
  );

  test('a reported payment can be reviewed', () {
    final v = view({
      'type': 'payment_reported',
      'actor': {'type': 'customer'},
      'metadata': {
        'amount': 20,
        'paymentMethod': 'bank_transfer',
        'paymentRecordId': 'p1',
      },
    });
    expect(v.title, 'Customer reported payment');
    expect(v.chips, ['Bank transfer', '£20.00']);
    expect(v.paymentRecordId, 'p1');
  });

  test('a deposit payment is named as partial and shows no channel', () {
    final v = view({
      'type': 'payment_received',
      'channel': 'manual',
      'actor': {'type': 'owner', 'uid': 'u1'},
      'metadata': {'amount': 20.5, 'invoiceType': 'deposit'},
    });
    expect(v.chips, ['Sam Lee', 'Partial payment', '£20.50']);
    expect(v.paymentRecordId, isNull);
  });

  test('amounts are always shown in pounds, whatever the event says', () {
    for (final currency in ['USD', 'EUR', 'usd', '', null, 'nonsense']) {
      final v = view({
        'type': 'payment_received',
        'actor': {'type': 'owner', 'uid': 'u1'},
        'metadata': {'amount': 1234.5, 'currency': currency},
      });
      expect(v.chips, contains('£1,234.50'), reason: 'currency: $currency');
      expect(v.chips.join(), isNot(contains(r'$')));
    }
  });

  test('a history is partial only when it does not start at job creation', () {
    expect(
      isHistoryPartial([
        {'type': 'quote_sent'},
        {'type': 'quote_viewed'},
      ]),
      isTrue,
    );
    expect(
      isHistoryPartial([
        {'type': 'quote_sent'},
        {'type': 'job_created'},
      ]),
      isFalse,
    );
    // Nothing recorded has its own empty state, not the footnote.
    expect(isHistoryPartial(const []), isFalse);
  });

  test('only a decline carries a reason, and unknown types stay generic', () {
    final declined = view({
      'type': 'quote_declined',
      'actor': {'type': 'customer'},
      'metadata': {'reason': 'Too dear'},
    });
    expect(declined.title, 'Customer declined the quote');
    expect(declined.reason, 'Too dear');
    expect(declined.chips, isEmpty);

    final unknown = view({
      'type': 'something_new',
      'actor': {'type': 'system'},
      'metadata': {'reason': 'x', 'amount': 5},
    });
    expect(unknown.title, 'Activity recorded');
    expect(unknown.reason, isNull);
    expect(unknown.chips, isEmpty);
  });

  test('dates are grouped by the local calendar', () {
    final now = DateTime(2026, 3, 30, 0, 30);
    JobActivityView at(DateTime date) =>
        view({'type': 'job_created', 'occurredAt': Timestamp.fromDate(date)});
    expect(at(DateTime(2026, 3, 30, 0, 5)).dateHeading(now), 'Today');
    expect(at(DateTime(2026, 3, 29, 23, 59)).dateHeading(now), 'Yesterday');
    expect(at(DateTime(2026, 3, 27, 9)).dateHeading(now), '27 Mar 2026');
    expect(at(DateTime(2026, 3, 27, 9, 5)).timeLabel, '09:05');
    expect(view({'type': 'job_created'}).dateHeading(now), 'Earlier');
  });
}
