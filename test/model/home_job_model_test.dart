import 'package:day_done/model/home_job_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HomeJobModel.calculateQuoteTotal', () {
    test('applies a fixed discount to the stored job line items', () {
      final job = HomeJobModel(
        id: 'job-1',
        jobid: 'job-1',
        title: 'Service',
        discountType: 'fixed',
        discountValue: 20,
        tasks: [
          {'name': 'Labour', 'price': 307, 'quantity': 1},
        ],
      );

      expect(job.calculateQuoteTotal(), 287);
    });

    test(
      'counts distinct identical items and parses string prices/quantities',
      () {
        final job = HomeJobModel(
          id: 'job-2',
          jobid: 'job-2',
          title: 'Service',
          discountType: 'percentage',
          discountValue: 10,
          tasks: [
            {
              'id': 'line-1',
              'name': 'Labour',
              'price': '100',
              'quantity': '1.5',
            },
            {
              'id': 'line-2',
              'name': 'Labour',
              'price': '100',
              'quantity': '1.5',
            },
          ],
        );

        expect(job.calculateQuoteTotal(), 270);
      },
    );

    test('uses the saved VAT settings when calculating a discounted total', () {
      final job = HomeJobModel(
        id: 'job-3',
        jobid: 'job-3',
        title: 'Service',
        vatEnabled: true,
        vatRate: 20,
        discountType: 'fixed',
        discountValue: 20,
        tasks: [
          {'name': 'Labour', 'price': 100, 'quantity': 1},
        ],
      );

      expect(job.calculateQuoteTotal(), 96);
    });
  });
}
