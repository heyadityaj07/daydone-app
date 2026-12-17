import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/model/calendar_time_grid.dart';
import 'package:day_done/model/holiday_request_model.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/model/private_event.dart';
import 'package:day_done/model/site_visit_model.dart';
import 'package:day_done/widget/calendar/private_event_widgets.dart';
import 'package:flutter/material.dart';

const Color kSiteVisitColor = Color(0xFF7C3AED);
const Color kHolidayColor = Color(0xFF10B981);

enum CalendarEntryKind { holiday, privateEvent, siteVisit, job }

/// One thing on the schedule calendar, ready to draw.
class CalendarEntry {
  final String id;
  final CalendarEntryKind kind;
  final String title;
  final String subtitle;

  /// Extra lines shown when a block is tall enough.
  final List<String> details;
  final TimeBounds bounds;
  final Color color;

  /// Payment status stripe (owner only).
  final Color? accent;
  final IconData? icon;
  final bool cancelled;
  final VoidCallback? onTap;

  const CalendarEntry({
    required this.id,
    required this.kind,
    required this.title,
    required this.bounds,
    required this.color,
    this.subtitle = '',
    this.details = const [],
    this.accent,
    this.icon,
    this.cancelled = false,
    this.onTap,
  });

  factory CalendarEntry.job(
    HomeJobModel job, {
    required String timeLabel,
    List<String> details = const [],
    Color? accent,
    VoidCallback? onTap,
  }) {
    final reference = job.jobReference.trim();
    final title = job.title.trim();
    var customer = job.customerName.trim();
    if (customer == 'Unknown Customer') customer = '';
    final primaryLabel = reference.isNotEmpty
        ? reference
        : title.isNotEmpty
        ? title
        : customer.isNotEmpty
        ? customer
        : 'Job';
    final secondary = [customer, title].firstWhere(
      (s) => s.isNotEmpty && s.toLowerCase() != primaryLabel.toLowerCase(),
      orElse: () => '',
    );
    final status = job.status.toLowerCase();

    return CalendarEntry(
      id: 'job-${job.id}',
      kind: CalendarEntryKind.job,
      title: primaryLabel,
      subtitle: secondary,
      details: details.where((d) => d.isNotEmpty).toList(),
      bounds: resolveTimeBounds(
        timeLabel: timeLabel,
        start: job.scheduledAt ?? job.flexibleDateStart,
        end: job.endDate ?? job.flexibleDateEnd,
      ),
      color: job.isSiteVisit ? kSiteVisitColor : _jobStatusColor(status),
      accent: accent,
      icon: job.isRecurring ? Icons.sync : null,
      cancelled: status == 'cancelled',
      onTap: onTap,
    );
  }

  factory CalendarEntry.siteVisit(
    SiteVisit visit, {
    required String timeLabel,
    VoidCallback? onTap,
  }) {
    return CalendarEntry(
      id: 'visit-${visit.id}',
      kind: CalendarEntryKind.siteVisit,
      title: visit.customerName.trim().isNotEmpty
          ? visit.customerName.trim()
          : 'Site Visit',
      subtitle: 'Site Visit',
      details: [
        if (visit.customerAddress.trim().isNotEmpty)
          visit.customerAddress.trim(),
      ],
      bounds: visit.noTimeRequired
          ? const TimeBounds.allDay()
          : resolveTimeBounds(timeLabel: timeLabel),
      color: switch (visit.status) {
        'converted' => kHolidayColor,
        'completed' => primary,
        _ => kSiteVisitColor,
      },
      icon: Icons.content_paste_go,
      onTap: onTap,
    );
  }

  factory CalendarEntry.holiday(HolidayRequest holiday, {VoidCallback? onTap}) {
    final name = holiday.employeeName.trim();
    return CalendarEntry(
      id: 'holiday-${holiday.id}',
      kind: CalendarEntryKind.holiday,
      title: name.isNotEmpty ? 'Holiday · $name' : 'Holiday',
      bounds: const TimeBounds.allDay(multiDay: true),
      color: kHolidayColor,
      icon: Icons.beach_access_rounded,
      onTap: onTap,
    );
  }

  factory CalendarEntry.privateEvent(
    PrivateEvent event,
    DateTime date, {
    VoidCallback? onTap,
  }) {
    final slice = event.sliceFor(date);
    int minutes(DateTime d) => d.hour * 60 + d.minute;
    return CalendarEntry(
      id: 'private-${event.id}',
      kind: CalendarEntryKind.privateEvent,
      title: event.title,
      subtitle: event.isBusiness ? 'Entire business' : 'Personal',
      bounds: slice.allDay
          ? const TimeBounds.allDay(multiDay: true)
          : TimeBounds.timed(
              minutes(slice.start),
              slice.end.day == slice.start.day ? minutes(slice.end) : 24 * 60,
              hasExplicitEnd: true,
            ),
      color: kPrivateEventColor,
      icon: event.isBusiness ? Icons.business : Icons.lock_outline,
      onTap: onTap,
    );
  }

  static Color _jobStatusColor(String status) => switch (status) {
    'completed' => const Color(0xFF16A34A),
    'in_progress' => const Color(0xFFEA580C),
    'pending' || 'created' => const Color(0xFF9333EA),
    'overdue' => const Color(0xFFDC2626),
    'cancelled' => const Color(0xFF6B7280),
    _ => primary,
  };

  Color fill(ThemeConfig theme) => Color.alphaBlend(
    color.withValues(alpha: theme.isDarkMode ? 0.28 : 0.11),
    theme.McardBackground,
  );

  Color ink(ThemeConfig theme) => Color.lerp(
    color,
    theme.isDarkMode ? Colors.white : Colors.black,
    theme.isDarkMode ? 0.6 : 0.25,
  )!;
}

/// All-day items first (holidays, then visits, then jobs), then by start time.
List<CalendarEntry> sortCalendarEntries(List<CalendarEntry> entries) {
  return [...entries]..sort((a, b) {
    final byTime = (a.bounds.startMinutes ?? -1).compareTo(
      b.bounds.startMinutes ?? -1,
    );
    return byTime != 0 ? byTime : a.kind.index.compareTo(b.kind.index);
  });
}

class ScheduleDay {
  final DateTime date;
  final List<CalendarEntry> entries;

  /// Day's job value; null hides it (employees never see money).
  final double? total;

  ScheduleDay({
    required this.date,
    required List<CalendarEntry> entries,
    this.total,
  }) : entries = sortCalendarEntries(entries);
}

/// The seven dates of the Sunday-first week containing [date].
List<DateTime> weekOf(DateTime date) => List.generate(
  7,
  (i) => DateTime(date.year, date.month, date.day - date.weekday % 7 + i),
);

/// Whole Sunday-first weeks covering [month], including adjacent-month days.
List<DateTime> monthGridDates(DateTime month) {
  final leading = DateTime(month.year, month.month).weekday % 7;
  final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
  return List.generate(
    ((leading + daysInMonth) / 7).ceil() * 7,
    (i) => DateTime(month.year, month.month, i - leading + 1),
  );
}
