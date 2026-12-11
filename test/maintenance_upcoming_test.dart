import 'package:day_done/model/maintenance_programme_model.dart';
import 'package:day_done/model/maintenance_upcoming.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> reminder(String due, [String status = 'pending']) => {
  'dueDate': due,
  'lifecycleStatus': status,
};

MaintenanceProgrammeModel programme(Map<String, dynamic> raw) =>
    MaintenanceProgrammeModel(
      id: 'p',
      tenantId: 't',
      customerId: 'c',
      customerName: 'n',
      name: 'n',
      intervalMonths: 1,
      dueDate: null,
      notes: '',
      rawData: raw,
    );

void main() {
  test('keeps only pending or skipped reminders from today, in order', () {
    final list = upcomingServices([
      reminder('2027-02-10'),
      reminder('2026-10-22'),
      reminder('2027-01-10', 'skipped'),
      reminder('2026-12-11'),
      reminder('2027-03-10', 'cancelled'),
      reminder('2027-04-10', 'sent'),
    ], '2026-12-11');
    expect(list.map((r) => r['dueDate']), [
      '2026-12-11',
      '2027-01-10',
      '2027-02-10',
    ]);
  });

  test('an ended programme has nothing upcoming', () {
    expect(upcomingServices([reminder('2026-10-25')], '2026-12-11'), isEmpty);
    expect(upcomingServices([], '2026-12-11'), isEmpty);
  });

  test('labels match the web', () {
    final preset = programme({
      'recurrence': {'frequency': 'months', 'interval': 1},
      'leadTime': {'value': 0, 'unit': 'days'},
    });
    expect(preset.intervalDisplay, 'Every month');
    expect(preset.leadTimeDisplay, 'On the service date');

    final custom = programme({
      'recurrence': {
        'frequency': 'custom',
        'interval': 1,
        'customInterval': {'value': 1, 'unit': 'months'},
      },
      'leadTime': {'value': 1, 'unit': 'weeks'},
    });
    expect(custom.intervalDisplay, 'Every 1 month');
    expect(custom.leadTimeDisplay, '1 week before service');
  });
}
