import 'package:day_done/model/quote_send.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<String, dynamic> job({
    bool accepted = true,
    String status = 'waiting',
    String? terms = 'deposit_20',
  }) => {'acceptedByClient': accepted, 'status': status, 'paymentTerms': terms};

  test('keeps the acceptance of a job waiting for its deposit', () {
    expect(keepsQuoteAcceptance(job()), isTrue);
    expect(keepsQuoteAcceptance(job(status: 'Waiting')), isTrue);
  });

  test('asks again in every other case', () {
    expect(keepsQuoteAcceptance(null), isFalse);
    expect(keepsQuoteAcceptance(job(accepted: false)), isFalse);
    expect(keepsQuoteAcceptance(job(status: 'scheduled')), isFalse);
    expect(keepsQuoteAcceptance(job(status: 'cancelled')), isFalse);
    expect(keepsQuoteAcceptance(job(terms: 'due_on_completion')), isFalse);
    expect(keepsQuoteAcceptance(job(terms: 'deposit_0')), isFalse);
    expect(keepsQuoteAcceptance(job(terms: null)), isFalse);
  });
}
