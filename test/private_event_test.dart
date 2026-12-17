import 'package:day_done/model/private_event.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime at(int day, [int hour = 0, int minute = 0]) =>
    DateTime(2026, 12, day, hour, minute);

PrivateEvent event({
  String id = 'e1',
  String scope = 'business',
  String createdBy = 'owner',
  bool coversUnassigned = false,
  DateTime? start,
  DateTime? end,
}) => PrivateEvent(
  id: id,
  tenantId: 't',
  createdBy: createdBy,
  scope: scope,
  startAt: start ?? at(24, 9),
  endAt: end ?? at(24, 11),
  coversUnassigned: coversUnassigned,
);

Map<String, dynamic> job(DateTime start, [Map<String, dynamic>? extra]) => {
  'scheduledAt': start,
  'status': 'scheduled',
  ...?extra,
};

void main() {
  test('a job without a finish holds one hour; touching ends are free', () {
    expect(jobPrivateEventConflicts(job(at(24, 8)), [event()]), isEmpty);
    expect(
      jobPrivateEventConflicts(job(at(24, 8, 30)), [event()]),
      hasLength(1),
    );
    expect(jobPrivateEventConflicts(job(at(24, 11)), [event()]), isEmpty);
  });

  test('a date-only end is not a finish time', () {
    final dated = job(at(24, 7), {
      'scheduledEndAt': DateTime(2026, 12, 24, 23, 59, 59),
    });
    expect(jobPrivateEventConflicts(dated, [event()]), isEmpty);
  });

  test('any-time and multi-day jobs hold whole days', () {
    expect(
      jobPrivateEventConflicts(job(at(24), {'noTimeRequired': true}), [
        event(),
      ]),
      hasLength(1),
    );
    final longJob = job(at(23, 9), {'scheduledEndAt': at(25, 9)});
    expect(jobPrivateEventConflicts(longJob, [event()]), hasLength(1));
  });

  test('personal events apply to the creator\'s jobs only', () {
    final mine = event(scope: 'personal', createdBy: 'sam');
    Map<String, dynamic> assigned(List<String> ids) =>
        job(at(24, 10), {'assignedEmployees': ids});
    expect(jobPrivateEventConflicts(assigned(['sam']), [mine]), hasLength(1));
    expect(jobPrivateEventConflicts(assigned(['alex']), [mine]), isEmpty);
    expect(jobPrivateEventConflicts(assigned([]), [mine]), isEmpty);
    expect(
      jobPrivateEventConflicts(assigned([]), [
        event(scope: 'personal', coversUnassigned: true),
      ]),
      hasLength(1),
    );
    final byTask = job(at(24, 10), {
      'employeeTasks': [
        {'assignedTo': 'sam'},
      ],
    });
    expect(jobPrivateEventConflicts(byTask, [mine]), hasLength(1));
  });

  test('a held slot moves on, a new time or a revived job is checked', () {
    final stored = job(at(24, 10));
    expect(
      blockingJobConflicts(
        {...stored, 'status': 'in_progress'},
        [event()],
        previous: stored,
      ),
      isEmpty,
    );
    expect(
      blockingJobConflicts(job(at(24, 9)), [event()], previous: stored),
      hasLength(1),
    );
    expect(
      blockingJobConflicts(
        stored,
        [event()],
        previous: {...stored, 'status': 'cancelled'},
      ),
      hasLength(1),
    );
  });

  test('saving an event lists open jobs only', () {
    final jobs = [
      job(at(24, 10)),
      job(at(24, 10), {'status': 'completed'}),
      job(at(25, 10)),
    ];
    expect(jobsUnderEvent(event(), jobs), hasLength(1));
  });

  test('a multi-day event splits at midnight', () {
    final away = event(start: at(24, 14), end: at(26, 10));
    expect(away.timeLabelFor(at(24)), '02:00 PM – 12:00 AM');
    expect(away.timeLabelFor(at(25)), 'All day');
    expect(away.timeLabelFor(at(26)), '12:00 AM – 10:00 AM');
    expect(away.occursOn(at(27)), isFalse);
  });
}
