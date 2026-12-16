import 'package:day_done/model/collectible.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> held([Map<String, dynamic> extra = const {}]) => {
  'status': 'waiting',
  'acceptedByClient': true,
  'paymentTerms': 'deposit_20',
  'totalAmount': 1000,
  'paymentStatus': 'pending',
  'remainingAmount': 1000,
  ...extra,
};

List<Map<String, dynamic>> paid(num amount, [String status = 'verified']) => [
  {'amount': amount, 'status': status},
];

void main() {
  test('an accepted job waiting for its deposit owes the deposit only', () {
    expect(isJobCollectible(held()), isTrue);
    expect(collectibleAmount(held()), 200);
    expect(collectibleAmount(held({'paymentRecords': paid(50)})), 150);
    expect(
      collectibleAmount(
        held({'paymentRecords': paid(200, 'pending_verification')}),
      ),
      200,
    );
  });

  test('it owes nothing when there is no deposit to wait for', () {
    for (final extra in <Map<String, dynamic>>[
      {'paymentRecords': paid(200)},
      {'paymentStatus': 'paid'},
      {'acceptedByClient': false},
      {'paymentTerms': ''},
      {'paymentTerms': 'net_30'},
      {'jobKind': 'site_visit'},
    ]) {
      expect(isJobCollectible(held(extra)), isFalse, reason: '$extra');
      expect(collectibleAmount(held(extra)), 0, reason: '$extra');
    }
  });

  test('unaccepted, cancelled and skipped jobs owe nothing', () {
    for (final status in ['created', 'waiting', 'cancelled', 'skipped']) {
      expect(
        collectibleAmount({'status': status, 'remainingAmount': 100}),
        0,
        reason: status,
      );
    }
  });

  test('booked and finished jobs owe the whole balance', () {
    for (final status in ['scheduled', 'in_progress', 'completed']) {
      expect(collectibleAmount(held({'status': status})), 1000);
    }
  });

  test('an unusual status counts only with acceptance or no quote', () {
    final legacy = {
      'status': 'pending',
      'paymentStatus': 'pending',
      'remainingAmount': 100,
    };
    expect(collectibleAmount(legacy), 100);
    expect(collectibleAmount({...legacy, 'hasQuote': true}), 0);
    expect(
      collectibleAmount({
        ...legacy,
        'hasQuote': true,
        'acceptedByClient': true,
      }),
      100,
    );
  });

  group('isDueForDebtList', () {
    final now = DateTime(2026, 12, 16, 15, 30);
    Map<String, dynamic> job(DateTime? when, [Map<String, dynamic> extra = const {}]) => {
      'status': 'scheduled',
      'scheduledAt': when,
      ...extra,
    };

    test('hides future work and shows today and past', () {
      expect(isDueForDebtList(job(DateTime(2028, 7, 20)), now: now), isFalse);
      expect(isDueForDebtList(job(DateTime(2026, 12, 17)), now: now), isFalse);
      expect(isDueForDebtList(job(DateTime(2026, 12, 16, 23)), now: now), isTrue);
      expect(isDueForDebtList(job(DateTime(2026, 12, 16, 0)), now: now), isTrue);
      expect(isDueForDebtList(job(DateTime(2025, 1, 1)), now: now), isTrue);
    });

    test('completed, undated and deposit-awaiting jobs always show', () {
      expect(
        isDueForDebtList(job(DateTime(2027, 1, 1), {'status': 'completed'}), now: now),
        isTrue,
      );
      expect(isDueForDebtList(job(null), now: now), isTrue);
      expect(isDueForDebtList(job(DateTime(2028, 1, 1), held()), now: now), isTrue);
    });

    test('reads strings and falls back to showing on rubbish', () {
      expect(isDueForDebtList(job(null, {'scheduledAt': '2028-01-01T00:00:00'}), now: now), isFalse);
      expect(isDueForDebtList(job(null, {'scheduledAt': 'garbage'}), now: now), isTrue);
    });
  });
}
