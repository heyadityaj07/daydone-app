/// Which payment methods the business can actually take, as the web decides it
/// (`isPaymentMethodAvailable`).
bool hasBankDetails(Map tenant) {
  final bank = tenant['bankDetails'];
  return bank is Map &&
      [
        'accountName',
        'accountNumber',
        'sortCode',
        'bankName',
      ].every((key) => (bank[key]?.toString() ?? '').isNotEmpty);
}

bool hasActiveStripe(Map tenant) {
  final stripe = tenant['stripe'];
  return stripe is Map &&
      (stripe['accountId']?.toString() ?? '').isNotEmpty &&
      stripe['chargesEnabled'] == true &&
      stripe['payoutsEnabled'] == true;
}

/// An empty [tenant] means it has not loaded yet, so nothing is ruled out.
bool isPaymentMethodAvailable(Map tenant, String method) {
  if (tenant.isEmpty) return true;
  if (method == 'bank_transfer') return hasBankDetails(tenant);
  if (method == 'online_payment') return hasActiveStripe(tenant);
  return true;
}

bool needsPaymentSetup(Map tenant) =>
    !isPaymentMethodAvailable(tenant, 'bank_transfer') ||
    !isPaymentMethodAvailable(tenant, 'online_payment');
