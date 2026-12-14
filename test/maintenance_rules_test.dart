import 'package:day_done/model/maintenance_rules.dart';
import 'package:flutter_test/flutter_test.dart';

MaintenanceForm validForm() => MaintenanceForm(
  reminderName: 'Boiler service',
  templateId: 't1',
  startDate: '2027-01-10',
);

Map<String, dynamic> payload(MaintenanceForm form, [String? id]) =>
    form.toPayload(
      tenantId: 'tenant',
      customerId: 'customer',
      frontendUrl: 'https://example.com',
      configurationId: id,
    );

void main() {
  const today = '2026-12-11';

  test('preset payload matches the web', () {
    expect(payload(validForm()), {
      'tenantId': 'tenant',
      'customerId': 'customer',
      'reminderName': 'Boiler service',
      'messageSource': 'template',
      'templateId': 't1',
      'customMessage': null,
      'enabled': true,
      'recurrence': {
        'frequency': 'months',
        'interval': 3,
        'startDate': '2027-01-10',
        'endDate': null,
        'customInterval': null,
      },
      'leadTime': {'value': 4, 'unit': 'weeks'},
      'channels': {'email': true, 'sms': false},
      'frontendUrl': 'https://example.com',
    });
  });

  test('custom schedule, custom message and edit id', () {
    final form = validForm()
      ..messageSource = 'custom'
      ..customMessage = ' Hello '
      ..repeatPreset = 'custom'
      ..customValue = '2'
      ..customUnit = 'weeks'
      ..endCondition = 'date'
      ..endDate = '2027-06-01';
    final result = payload(form, 'p1');
    expect(result['configurationId'], 'p1');
    expect(result['templateId'], isNull);
    expect(result['customMessage'], 'Hello');
    expect(result['recurrence'], {
      'frequency': 'custom',
      'interval': 2,
      'startDate': '2027-01-10',
      'endDate': '2027-06-01',
      'customInterval': {'value': 2, 'unit': 'weeks'},
    });
  });

  test('validation follows the web rules', () {
    expect(validForm().validate(today: today), isNull);
    // Same-day reminder is allowed, blank is not.
    expect((validForm()..leadTimeValue = '0').validate(today: today), isNull);
    expect(
      (validForm()..leadTimeValue = '').validate(today: today),
      isNotNull,
    );
    final past = validForm()..startDate = '2026-10-22';
    expect(
      past.validate(today: today),
      'First service date cannot be in the past.',
    );
    expect(
      past.validate(today: today, originalStartDate: '2026-10-22'),
      isNull,
    );
    expect((validForm()..templateId = '').validate(today: today), isNotNull);
    expect(
      (validForm()..emailEnabled = false).validate(today: today),
      isNotNull,
    );
  });

  test('a saved programme loads back into the form', () {
    final form = MaintenanceForm.fromConfiguration({
      'reminderName': 'Alarm',
      'messageSource': 'custom',
      'customMessage': 'Hi',
      'recurrence': {
        'frequency': 'years',
        'interval': 2,
        'startDate': '2027-01-10',
        'endDate': null,
        'customInterval': null,
      },
      'leadTime': {'value': 0, 'unit': 'days'},
      'channels': {'email': false, 'sms': true},
    });
    expect(form.repeatPreset, 'years-2');
    expect(form.customMessage, 'Hi');
    expect(form.leadTimeValue, '0');
    expect(form.emailEnabled, isFalse);
    expect(form.smsEnabled, isTrue);
  });

  test('turning off keeps the schedule and message as stored', () {
    final recurrence = {
      'frequency': 'monthly',
      'interval': 1,
      'startDate': '2026-01-10',
      'endDate': null,
    };
    final result = toggleMaintenancePayload(
      {'reminderName': 'Alarm', 'templateId': 't1', 'recurrence': recurrence},
      configurationId: 'p1',
      tenantId: 'tenant',
      customerId: 'customer',
      frontendUrl: 'https://example.com',
      enabled: false,
    );
    expect(result['enabled'], isFalse);
    expect(result['recurrence'], recurrence);
    expect(result['templateId'], 't1');
    expect(result['configurationId'], 'p1');
  });

  test('history labels', () {
    expect(reminderStatusLabel({'lifecycleStatus': 'pending'}), 'Not sent yet');
    expect(
      reminderStatusLabel({
        'lifecycleStatus': 'pending',
        'channels': {
          'email': {'enabled': true, 'status': 'retryable'},
        },
      }),
      'Retrying',
    );
    expect(ReminderChannel({'status': 'pending'}).describe('Email'), isNull);
    expect(ReminderChannel({'status': 'sent'}).describe('SMS'), 'SMS Sent');
    expect(reminderDateLabel('2026-10-22'), '22 Oct 2026');
    expect(
      wasReminderViewed({
        'view': {'count': 1},
      }),
      isTrue,
    );
  });
}
