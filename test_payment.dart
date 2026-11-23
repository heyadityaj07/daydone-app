void main() {
  String getPaymentTermLabel(String value) {
    if (value == 'total' || value == 'due_on_completion') {
      return 'Due on Completion';
    }
    if (value == 'deposit_10') {
      return '10% Advance, 90% on Completion';
    }
    if (value == 'deposit_50') {
      return '50% Advance, 50% on Completion';
    }
    if (value.startsWith('deposit_')) {
      final valStr = value.replaceAll('deposit_', '');
      final pct = int.tryParse(valStr) ?? 0;
      if (pct > 0 && pct < 100) {
        return '$pct% Advance, ${100 - pct}% on Completion';
      }
    }
    return 'Due on Completion';
  }

  print(getPaymentTermLabel('deposit_20'));
  print(getPaymentTermLabel('deposit_35'));
  print(getPaymentTermLabel('deposit_0'));
  print(getPaymentTermLabel('custom'));
}
