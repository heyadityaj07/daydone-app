/// Private Events and their blocking rules. Mirrors the web's
/// `utils/privateEventUtils.js`; the backend guard uses the same rules.
library;

import 'package:cloud_firestore/cloud_firestore.dart';

const String kPrivateEventDefaultTitle = 'Private Event';
const int kPrivateEventMaxTitle = 120;
const int kPrivateEventMaxNotes = 1000;

DateTime? _date(dynamic value) => value is Timestamp
    ? value.toDate()
    : value is DateTime
    ? value
    : value is String
    ? DateTime.tryParse(value)?.toLocal()
    : null;

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime _nextDay(DateTime d) => DateTime(d.year, d.month, d.day + 1);

class PrivateEvent {
  final String id;
  final String tenantId;
  final String createdBy;

  /// 'personal' or 'business'.
  final String scope;
  final String title;
  final String notes;
  final DateTime startAt;
  final DateTime endAt;

  /// The owner's own time also covers work nobody is assigned to yet.
  final bool coversUnassigned;

  const PrivateEvent({
    this.id = '',
    required this.tenantId,
    required this.createdBy,
    this.scope = 'personal',
    this.title = kPrivateEventDefaultTitle,
    this.notes = '',
    required this.startAt,
    required this.endAt,
    this.coversUnassigned = false,
  });

  bool get isBusiness => scope == 'business';

  /// Null when the stored event has no usable time range.
  static PrivateEvent? fromMap(String id, Map<String, dynamic> data) {
    final start = _date(data['startAt']), end = _date(data['endAt']);
    if (start == null || end == null || !end.isAfter(start)) return null;
    final title = '${data['title'] ?? ''}'.trim();
    return PrivateEvent(
      id: id,
      tenantId: '${data['tenantId'] ?? ''}',
      createdBy: '${data['createdBy'] ?? ''}',
      scope: '${data['scope'] ?? 'personal'}',
      title: title.isEmpty ? kPrivateEventDefaultTitle : title,
      notes: '${data['notes'] ?? ''}',
      startAt: start,
      endAt: end,
      coversUnassigned: data['coversUnassigned'] == true,
    );
  }

  Map<String, dynamic> toMap() {
    final name = title.trim();
    return {
      'tenantId': tenantId,
      'createdBy': createdBy,
      'scope': scope,
      'title': name.isEmpty ? kPrivateEventDefaultTitle : name,
      'notes': notes.trim(),
      'startAt': Timestamp.fromDate(startAt),
      'endAt': Timestamp.fromDate(endAt),
      'coversUnassigned': coversUnassigned,
    };
  }

  bool occursOn(DateTime date) =>
      startAt.isBefore(_nextDay(date)) && endAt.isAfter(_day(date));

  /// The part of the event that falls on [date], and whether it fills the day.
  ({DateTime start, DateTime end, bool allDay}) sliceFor(DateTime date) {
    final from = _day(date), to = _nextDay(date);
    final start = startAt.isAfter(from) ? startAt : from;
    final end = endAt.isBefore(to) ? endAt : to;
    return (start: start, end: end, allDay: start == from && end == to);
  }

  /// "09:00 – 10:30" for [date], or "All day".
  String timeLabelFor(DateTime date) {
    final slice = sliceFor(date);
    if (slice.allDay) return 'All day';
    String hm(DateTime d) =>
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    final end = slice.end == _nextDay(date) ? '24:00' : hm(slice.end);
    return '${hm(slice.start)} – $end';
  }
}

/// Job-level assignees plus those on embedded employee tasks.
Set<String> jobAssigneeIds(Map<String, dynamic> job) {
  Iterable<String> ids(dynamic value) => value is String
      ? [if (value.isNotEmpty) value]
      : value is Iterable
      ? value
            .map((e) => e is Map ? e['id'] ?? e['uid'] : e)
            .where((e) => e != null && '$e'.isNotEmpty)
            .map((e) => '$e')
      : const [];
  final tasks = job['employeeTasks'];
  return {
    ...ids(job['assignedEmployees']),
    if (tasks is Iterable)
      for (final task in tasks)
        if (task is Map) ...ids(task['assignedTo']),
  };
}

/// The time a job holds, or null when it has no date.
({DateTime start, DateTime end})? jobBlockInterval(Map<String, dynamic> job) {
  var start = _date(job['scheduledAt']);
  if (start == null) {
    final date = _date(job['scheduledDate']);
    if (date == null) return null;
    final time = RegExp(
      r'^(\d{1,2}):(\d{2})',
    ).firstMatch('${job['scheduledTime'] ?? ''}');
    start = DateTime(
      date.year,
      date.month,
      date.day,
      time == null ? 0 : int.parse(time[1]!),
      time == null ? 0 : int.parse(time[2]!),
    );
  }
  final end = _date(job['scheduledEndAt']);

  if (job['noTimeRequired'] == true) {
    final from = _day(start);
    return (
      start: from,
      end: _nextDay(end != null && end.isAfter(from) ? end : from),
    );
  }

  final raw =
      job['durationMinutes'] ??
      job['estimatedDurationMinutes'] ??
      job['duration'];
  final minutes = num.tryParse('${raw ?? ''}');
  if (minutes != null && minutes > 0) {
    return (start: start, end: start.add(Duration(minutes: minutes.round())));
  }

  if (end != null && end.isAfter(start)) {
    // 23:59:59 on the start day is a date-only end, not a finish time.
    final endOfDay = end.hour == 23 && end.minute == 59 && end.second >= 59;
    if (_day(end) != _day(start) || !endOfDay) return (start: start, end: end);
  }
  return (start: start, end: start.add(const Duration(hours: 1)));
}

bool privateEventAppliesToJob(PrivateEvent event, Map<String, dynamic> job) {
  if (event.isBusiness) return true;
  final assignees = jobAssigneeIds(job);
  if (assignees.isEmpty) return event.coversUnassigned;
  return assignees.contains(event.createdBy);
}

/// Events that apply to [job] and overlap the time it holds. Touching ends do
/// not count.
List<PrivateEvent> jobPrivateEventConflicts(
  Map<String, dynamic> job,
  Iterable<PrivateEvent> events,
) {
  final slot = jobBlockInterval(job);
  if (slot == null) return const [];
  return events
      .where(
        (e) =>
            privateEventAppliesToJob(e, job) &&
            slot.start.isBefore(e.endAt) &&
            e.startAt.isBefore(slot.end),
      )
      .toList();
}

/// Events that should stop [job] being saved. A slot [previous] already holds
/// (allowed over an event earlier) can still move to the next status.
List<PrivateEvent> blockingJobConflicts(
  Map<String, dynamic> job,
  Iterable<PrivateEvent> events, {
  Map<String, dynamic>? previous,
}) {
  if (job['jobKind'] == 'site_visit') return const [];
  final conflicts = jobPrivateEventConflicts(job, events);
  if (conflicts.isEmpty || previous == null) return conflicts;

  final status = '${previous['status'] ?? ''}'.toLowerCase();
  if (status == 'cancelled' ||
      status == 'skipped' ||
      previous['jobKind'] == 'site_visit') {
    return conflicts;
  }
  final held = jobBlockInterval(previous);
  if (held == null || jobBlockInterval(job) != held) return conflicts;
  final already = jobPrivateEventConflicts(
    previous,
    events,
  ).map((e) => e.id).toSet();
  return conflicts.where((e) => !already.contains(e.id)).toList();
}

/// Open jobs an event being saved would sit on top of. They are only listed,
/// never changed.
List<Map<String, dynamic>> jobsUnderEvent(
  PrivateEvent event,
  Iterable<Map<String, dynamic>> jobs,
) => jobs.where((job) {
  final status = '${job['status'] ?? ''}'.toLowerCase();
  if (const ['completed', 'cancelled', 'skipped'].contains(status)) {
    return false;
  }
  return jobPrivateEventConflicts(job, [event]).isNotEmpty;
}).toList();
