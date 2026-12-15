/// What a job owes now, for the Debt List, dashboard and Unpaid filter.
/// Mirrors the web's `utils/jobCollectionEligibility.js`.
library;

import 'money.dart';
import 'payment_update.dart';

const _committed = {
  'scheduled',
  'confirmed',
  'in_progress',
  'completed',
  'complete',
};
const _notOwed = {'created', 'waiting', 'cancelled', 'skipped'};

bool _hasValue(dynamic value) => value != null && value != '';

double _number(dynamic value) =>
    value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

/// A job the customer has accepted that stays `waiting` until its deposit is
/// paid. The deposit is owed now; the balance is not.
bool isAwaitingDeposit(Map<String, dynamic> job) =>
    job['jobKind'] != 'site_visit' &&
    job['status'] == 'waiting' &&
    job['acceptedByClient'] == true &&
    depositPercentageFor(job['paymentTerms']) > 0;

double _unpaidDeposit(Map<String, dynamic> job) {
  if (job['paymentStatus'] == 'paid') return 0;
  final records = job['paymentRecords'];
  final paid = confirmedTotal(records is List ? records : const []);
  final deposit =
      _number(job['totalAmount']) *
      depositPercentageFor(job['paymentTerms']) /
      100;
  return outstandingAmount(deposit, paid);
}

bool isJobCollectible(Map<String, dynamic> job) {
  if (job['jobKind'] == 'site_visit') return false;
  final status = job['status'];
  if (_committed.contains(status)) return true;
  if (isAwaitingDeposit(job)) return _unpaidDeposit(job) > 0;
  if (_notOwed.contains(status)) return false;

  // Missing or unusual legacy status: do not assume it is collectible.
  if (_hasValue(job['quotationAcceptedAt']) ||
      job['acceptedByClient'] == true ||
      job['quotationAcceptedSource'] == 'customer' ||
      job['quotationAcceptedSource'] == 'owner') {
    return true;
  }
  if (job['hasQuote'] == true ||
      _hasValue(job['quotationSentAt']) ||
      _hasValue(job['quotationRejectedAt']) ||
      _hasValue(job['rejectionReason']) ||
      _hasValue(job['quotationAcceptedSource'])) {
    return false;
  }

  return const {
        'pending',
        'partial',
        'overdue',
      }.contains(job['paymentStatus']) &&
      _number(job['remainingAmount']) > 0;
}

/// How much of this job is owed now; 0 when it is not collectible.
double collectibleAmount(Map<String, dynamic> job) {
  if (!isJobCollectible(job)) return 0;
  return isAwaitingDeposit(job)
      ? _unpaidDeposit(job)
      : _number(job['remainingAmount']);
}
