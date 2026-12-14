/// Pure layout rules for the schedule calendar, mirroring the web's
/// `timeGridUtils.js`.
library;

/// Block length when a job has a start time but no end time.
const int kDefaultEventMinutes = 60;

/// Hour window shown even when there is nothing booked.
const int kGridStartHour = 7;
const int kGridEndHour = 19;

/// Short events still reserve this much room when packing overlaps.
const int kMinLayoutMinutes = 30;

const int _minutesPerDay = 24 * 60;

/// Where an item sits in the grid. A null [startMinutes] means it belongs in
/// the all-day lane (multi-day, or no time set).
class TimeBounds {
  final int? startMinutes;
  final int? endMinutes;
  final bool hasExplicitEnd;
  final bool multiDay;

  const TimeBounds.allDay({this.multiDay = false})
    : startMinutes = null,
      endMinutes = null,
      hasExplicitEnd = false;

  const TimeBounds.timed(
    int this.startMinutes,
    int this.endMinutes, {
    this.hasExplicitEnd = false,
  }) : multiDay = false;

  bool get isAllDay => startMinutes == null;

  /// "09:00", "09:00 – 11:30", "All day" or "Any time".
  String get label {
    if (isAllDay) return multiDay ? 'All day' : 'Any time';
    final start = formatGridMinutes(startMinutes!);
    return hasExplicitEnd
        ? '$start – ${formatGridMinutes(endMinutes!)}'
        : start;
  }
}

String formatGridMinutes(int minutes) {
  final m = minutes.clamp(0, _minutesPerDay);
  return '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';
}

/// Parses "H:mm". Returns null for anything else, e.g. "No time set".
int? parseClockMinutes(String value) {
  final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(value.trim());
  if (match == null) return null;
  final hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  if (hour > 23 || minute > 59) return null;
  return hour * 60 + minute;
}

bool _isLaterDay(DateTime a, DateTime b) =>
    DateTime(a.year, a.month, a.day).isAfter(DateTime(b.year, b.month, b.day));

/// [timeLabel] is the time the classic views already show for the item, so both
/// layouts always agree. [start] and [end] are the stored schedule instants.
TimeBounds resolveTimeBounds({
  required String timeLabel,
  DateTime? start,
  DateTime? end,
}) {
  final localStart = start?.toLocal();
  final localEnd = end?.toLocal();

  if (localStart != null &&
      localEnd != null &&
      _isLaterDay(localEnd, localStart)) {
    return const TimeBounds.allDay(multiDay: true);
  }

  final startMinutes = parseClockMinutes(timeLabel);
  if (startMinutes == null) return const TimeBounds.allDay();

  // An end only counts when it is a real same-day time: 23:59 is how a
  // date-only end is stored.
  if (localStart != null &&
      localEnd != null &&
      !_isLaterDay(localStart, localEnd)) {
    final endMinutes = localEnd.hour * 60 + localEnd.minute;
    if (endMinutes > startMinutes && endMinutes < _minutesPerDay - 1) {
      return TimeBounds.timed(startMinutes, endMinutes, hasExplicitEnd: true);
    }
  }

  final fallbackEnd = startMinutes + kDefaultEventMinutes;
  return TimeBounds.timed(
    startMinutes,
    fallbackEnd > _minutesPerDay ? _minutesPerDay : fallbackEnd,
  );
}

/// Visible hours: the business day, stretched to fit every timed item.
({int startHour, int endHour}) gridHourRange(Iterable<TimeBounds> bounds) {
  var startHour = kGridStartHour;
  var endHour = kGridEndHour;
  for (final b in bounds) {
    if (b.isAllDay) continue;
    final from = b.startMinutes! ~/ 60;
    // Leave room for the minimum block height of a late, short event.
    final minEnd = b.startMinutes! + kMinLayoutMinutes;
    final to = ((b.endMinutes! > minEnd ? b.endMinutes! : minEnd) / 60).ceil();
    if (from < startHour) startHour = from;
    if (to > endHour) endHour = to;
  }
  return (startHour: startHour, endHour: endHour > 24 ? 24 : endHour);
}

class PlacedEvent<T> {
  final T item;
  final TimeBounds bounds;
  int column = 0;
  int columnCount = 1;

  PlacedEvent(this.item, this.bounds);

  int get _start => bounds.startMinutes!;
  int get _end {
    final min = _start + kMinLayoutMinutes;
    return bounds.endMinutes! > min ? bounds.endMinutes! : min;
  }
}

/// Packs overlapping timed events side by side so none is hidden.
List<PlacedEvent<T>> layoutOverlapping<T>(
  Iterable<T> items,
  TimeBounds Function(T) boundsOf,
) {
  final events =
      [
        for (final item in items)
          if (!boundsOf(item).isAllDay) PlacedEvent<T>(item, boundsOf(item)),
      ]..sort(
        (a, b) => a._start != b._start ? a._start - b._start : b._end - a._end,
      );

  var cluster = <PlacedEvent<T>>[];
  var clusterEnd = 0;
  final columnEnds = <int>[];

  void flush() {
    for (final e in cluster) {
      e.columnCount = columnEnds.length;
    }
    cluster = [];
    columnEnds.clear();
    clusterEnd = 0;
  }

  for (final event in events) {
    if (cluster.isNotEmpty && event._start >= clusterEnd) flush();
    var column = columnEnds.indexWhere((end) => end <= event._start);
    if (column == -1) {
      column = columnEnds.length;
      columnEnds.add(event._end);
    } else {
      columnEnds[column] = event._end;
    }
    event.column = column;
    cluster.add(event);
    if (event._end > clusterEnd) clusterEnd = event._end;
  }
  flush();
  return events;
}

/// "Customer · Job title", or whichever of the two exists.
String formatCalendarJobIdentity({
  required String title,
  required String jobReference,
  required String customerName,
}) {
  final ref = (title.trim().isNotEmpty ? title : jobReference).trim();
  var customer = customerName.trim();
  if (customer == 'Unknown Customer') customer = '';
  if (customer.isNotEmpty &&
      ref.isNotEmpty &&
      customer.toLowerCase() != ref.toLowerCase()) {
    return '$customer · $ref';
  }
  return customer.isNotEmpty ? customer : ref;
}
