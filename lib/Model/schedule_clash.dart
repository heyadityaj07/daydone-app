/// Whether two jobs clash. Mirrors the web's `utils/conflictUtils.js`.
library;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/model/home_job_model.dart';

DateTime? _date(dynamic value) => value is Timestamp
    ? value.toDate()
    : value is DateTime
    ? value
    : DateTime.tryParse('${value ?? ''}');

/// "HH:mm" as minutes of the day, or null for anything else ('N/A' included).
int? minutesOfDay(dynamic time) {
  final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch('${time ?? ''}');
  return match == null
      ? null
      : int.parse(match[1]!) * 60 + int.parse(match[2]!);
}

/// A job's start in minutes of the day, or null when it takes the whole day.
int? _startOf(Map<String, dynamic> job) {
  if (job['noTimeRequired'] == true) return null;
  final stored = minutesOfDay(job['scheduledTime']);
  final at = _date(job['scheduledAt']);
  // Midnight with no stored time is a date-only job, not a 00:00 appointment.
  if (at != null && (at.hour != 0 || at.minute != 0 || stored != null)) {
    return at.hour * 60 + at.minute;
  }
  return stored;
}

/// The first and last day a job covers, or null when it has no date.
(DateTime, DateTime)? _daysOf(Map<String, dynamic> job) {
  final start = _date(job['scheduledAt'] ?? job['scheduledDate']);
  if (start == null) return null;
  final end = _date(job['scheduledEndAt']) ?? start;
  return (
    DateTime(start.year, start.month, start.day),
    DateTime(end.year, end.month, end.day),
  );
}

/// The job's finish time, when it is a usable one for its start.
String? finishTimeOf(Map<String, dynamic> job) {
  final start = _startOf(job);
  final end = minutesOfDay(job['scheduledEndTime']);
  return start != null && end != null && end > start
      ? '${job['scheduledEndTime']}'
      : null;
}

/// The start time as "HH:mm", or null for an all-day job.
String? startTimeOf(Map<String, dynamic> job) {
  final start = _startOf(job);
  if (start == null) return null;
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(start ~/ 60)}:${two(start % 60)}';
}

/// Two jobs clash when their days overlap and, for two single-day jobs, they
/// start together or one starts while the other is running. A job without a
/// start time, or spanning several days, holds those whole days.
bool jobsClash(Map<String, dynamic> a, Map<String, dynamic> b) {
  final daysA = _daysOf(a), daysB = _daysOf(b);
  if (daysA == null || daysB == null) return false;
  if (daysA.$1.isAfter(daysB.$2) || daysB.$1.isAfter(daysA.$2)) return false;
  if (daysA.$1 != daysA.$2 || daysB.$1 != daysB.$2) return true;

  final startA = _startOf(a), startB = _startOf(b);
  if (startA == null || startB == null) return true;
  final endA = minutesOfDay(finishTimeOf(a));
  final endB = minutesOfDay(finishTimeOf(b));
  return startA == startB ||
      (endB != null && startA >= startB && startA < endB) ||
      (endA != null && startB >= startA && startB < endA);
}

/// Only these statuses hold an employee's time, as on the web.
const kClashStatuses = ['scheduled', 'in_progress', 'waiting'];

/// The saved jobs that clash with [candidate] for any of [employeeIds].
List<HomeJobModel> clashingJobs(
  Map<String, dynamic> candidate,
  Iterable<HomeJobModel> jobs,
  Iterable<String> employeeIds, {
  String excludeId = '',
}) => [
  for (final job in jobs)
    if ((excludeId.isEmpty ||
            (job.id != excludeId && job.jobid != excludeId)) &&
        !job.noDateRequired &&
        kClashStatuses.contains(job.status.toLowerCase()) &&
        (job.assignedEmployees ?? []).any(employeeIds.contains) &&
        jobsClash(candidate, {
          'scheduledAt': job.scheduledAt,
          'scheduledEndAt': job.endDate,
          'scheduledTime': job.scheduledTime,
          'scheduledEndTime': job.scheduledEndTime,
          'noTimeRequired': job.noTimeRequired,
        }))
      job,
];
