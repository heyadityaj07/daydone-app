import 'package:day_done/model/hub_invoice.dart';
import 'package:day_done/model/task_order.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _line(String id, String name, num price) => {
  'id': id,
  'jobId': 'j1',
  'name': name,
  'quantity': 1,
  'price': price,
};

final _lines = [
  _line('a', 'Bathroom Cleaning', 120),
  _line('b', 'Deep Cleaning', 80),
  _line('c', 'Deep Cleaning', 80),
];

Map<String, dynamic> _job([Map<String, dynamic> extra = const {}]) => {
  'id': 'j1',
  'vatEnabled': true,
  'pricesIncludeVAT': true,
  'vatRate': 20,
  'discountType': 'fixed',
  'discountValue': 80,
  'totalAmount': 200,
  'renderType': 'full',
  ...extra,
};

void main() {
  test('two identical lines are both kept, by id or embedded', () {
    expect(orderTasksByJob(['c', 'a', 'b'], _lines).map((t) => t['id']), [
      'c',
      'a',
      'b',
    ]);
    final embedded = [
      for (final line in _lines) {...line}..remove('id'),
    ];
    expect(orderTasksByJob(embedded, _lines), hasLength(3));
  });

  test('a line removed from the job is left out', () {
    expect(orderTasksByJob(['a', 'b'], _lines), hasLength(2));
  });

  test('invoice totals match the job card', () {
    final f = hubInvoiceFigures(jobs: [(job: _job(), tasks: _lines)]);
    expect(f.subtotal, closeTo(233.33, 0.005));
    expect(f.discount, closeTo(66.67, 0.005));
    expect(f.vat, closeTo(33.33, 0.005));
    expect(f.total, closeTo(200, 0.001));
    expect(f.due, closeTo(200, 0.001));
  });

  test('a deposit invoice asks for the deposit share only', () {
    final f = hubInvoiceFigures(
      jobs: [
        (
          job: _job({'renderType': 'deposit', 'renderAmount': 50}),
          tasks: _lines,
        ),
      ],
    );
    expect(f.total, closeTo(50, 0.001));
    expect(f.vat, closeTo(8.33, 0.005));
    expect(f.due, closeTo(50, 0.001));
  });

  test('a recorded invoice wins over the job as it is now', () {
    final f = hubInvoiceFigures(
      jobs: [(job: _job(), tasks: _lines)],
      persisted: {
        'financials': {
          'totalNet': 100,
          'totalVAT': 20,
          'amountPaid': 30,
          'amountDue': 90,
          'discountSnapshot': {'discountAmount': 10},
        },
      },
    );
    expect(f.subtotal, 110);
    expect(f.total, 120);
    expect(f.paid, 30);
    expect(f.due, 90);
  });
}
