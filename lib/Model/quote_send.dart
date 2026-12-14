/// Whether re-sending a quotation must leave the customer's acceptance alone.
///
/// A deposit job stays `waiting` after the customer accepts, until the deposit
/// is paid. Clearing the acceptance then would stop it ever being scheduled.
/// In every other case re-sending asks the customer for a new decision.
bool keepsQuoteAcceptance(Map<String, dynamic>? job) {
  if (job == null || job['acceptedByClient'] != true) return false;
  if ('${job['status']}'.toLowerCase() != 'waiting') return false;
  final deposit = RegExp(
    r'^deposit_(\d+)$',
  ).firstMatch('${job['paymentTerms']}');
  return deposit != null && int.parse(deposit.group(1)!) > 0;
}
