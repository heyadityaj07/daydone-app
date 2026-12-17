import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/model/schedule_clash.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> job(String? start, [String? finish]) => {
  'scheduledAt': DateTime.parse('2026-12-16T${start ?? '00:00'}:00'),
  if (finish != null) 'scheduledEndTime': finish,
  if (start == null) 'noTimeRequired': true,
};

void main() {
  final morning = job('09:00', '11:00');

  test('allows separate times, including back to back', () {
    expect(jobsClash(morning, job('12:00', '14:00')), false);
    expect(jobsClash(morning, job('11:00', '12:00')), false);
    expect(jobsClash(morning, job('07:00', '09:00')), false);
  });

  test('flags overlapping, containing and identical times', () {
    expect(jobsClash(morning, job('10:00', '12:00')), true);
    expect(jobsClash(morning, job('08:00', '12:00')), true);
    expect(jobsClash(morning, job('09:00', '11:00')), true);
    expect(jobsClash(morning, job('10:00')), true);
  });

  test('without a finish time, needs the same start or a start inside', () {
    expect(jobsClash(job('09:00'), job('12:00', '14:00')), false);
    expect(jobsClash(job('09:00'), job('09:00')), true);
    expect(jobsClash(job('13:00'), job('12:00', '14:00')), true);
  });

  test('all-day and multi-day jobs hold the whole day', () {
    expect(jobsClash(job(null), job('12:00', '14:00')), true);
    final multiDay = {...morning, 'scheduledEndAt': DateTime(2026, 12, 17)};
    expect(jobsClash(multiDay, job('12:00', '14:00')), true);
  });

  test('another day never clashes', () {
    final later = {'scheduledAt': DateTime(2026, 12, 18, 9)};
    expect(jobsClash(morning, later), false);
  });

  test('an old job stored with N/A and no time is all day', () {
    final old = {...job('00:00'), 'scheduledTime': 'N/A'};
    expect(jobsClash(old, job('12:00', '14:00')), true);
  });

  test('saved jobs: separate times pass, only booked statuses count', () {
    HomeJobModel saved(String id, String status, String time) =>
        HomeJobModel.fromMap({
          'status': status,
          'assignedEmployees': ['e1'],
          'scheduledAt': DateTime.parse('2026-12-16T$time:00'),
          'scheduledTime': time,
        }, id);
    final jobs = [
      saved('later', 'scheduled', '15:00'),
      saved('done', 'completed', '09:00'),
      saved('draft', 'created', '09:00'),
      saved('booked', 'waiting', '09:00'),
    ];
    expect(clashingJobs(morning, jobs, ['e1']).map((j) => j.id), ['booked']);
    expect(clashingJobs(morning, jobs, ['e2']), isEmpty);
    expect(clashingJobs(morning, jobs, ['e1'], excludeId: 'booked'), isEmpty);
  });
}
