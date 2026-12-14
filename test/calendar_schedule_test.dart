import 'package:day_done/model/calendar_time_grid.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/widget/calendar/calendar_entry.dart';
import 'package:day_done/widget/calendar/calendar_layout_toggle.dart';
import 'package:day_done/widget/calendar/schedule_month_view.dart';
import 'package:day_done/widget/calendar/time_grid_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

CalendarEntry _entry(String id, {String time = '09:00', VoidCallback? onTap}) =>
    CalendarEntry.job(
      HomeJobModel(
        id: id,
        jobid: id,
        title: 'Job $id',
        customerName: 'A customer with a very long name',
        isRecurring: true,
      ),
      timeLabel: time,
      details: ['Alex Smith, Sam Jones', '12 Long Street Name, Town'],
      accent: Colors.orange,
      onTap: onTap,
    );

Future<void> _pumpPhone(WidgetTester tester, Widget child, {double text = 1}) {
  tester.view.physicalSize = const Size(320, 480);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  return tester.pumpWidget(
    MaterialApp(
      builder: (context, app) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(text)),
        child: app!,
      ),
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  group('time bounds', () {
    test('a start time without an end gets a one hour slot', () {
      final b = resolveTimeBounds(
        timeLabel: '09:30',
        start: DateTime(2026, 3, 2, 9, 30),
      );
      expect([b.startMinutes, b.endMinutes], [570, 630]);
      expect(b.label, '09:30');
    });

    test('a same-day end time is used', () {
      final b = resolveTimeBounds(
        timeLabel: '09:00',
        start: DateTime(2026, 3, 2, 9),
        end: DateTime(2026, 3, 2, 11, 30),
      );
      expect(b.label, '09:00 – 11:30');
    });

    test('end-of-day end is not a real end time', () {
      final b = resolveTimeBounds(
        timeLabel: '09:00',
        start: DateTime(2026, 3, 2, 9),
        end: DateTime(2026, 3, 2, 23, 59, 59),
      );
      expect(b.endMinutes, 600);
    });

    test('multi-day and untimed items go to the all-day lane', () {
      final multi = resolveTimeBounds(
        timeLabel: '09:00',
        start: DateTime(2026, 3, 2, 9),
        end: DateTime(2026, 3, 4),
      );
      expect(multi.isAllDay, true);
      expect(multi.label, 'All day');
      expect(resolveTimeBounds(timeLabel: 'No time set').label, 'Any time');
    });

    test('late events never run past midnight', () {
      expect(resolveTimeBounds(timeLabel: '23:45').endMinutes, 1440);
    });
  });

  test('hour range covers the business day and stretches for outliers', () {
    expect(gridHourRange([]), (startHour: 7, endHour: 19));
    expect(
      gridHourRange(const [
        TimeBounds.timed(300, 360),
        TimeBounds.timed(1260, 1320),
      ]),
      (startHour: 5, endHour: 22),
    );
  });

  test('overlapping events sit side by side, later ones reuse the width', () {
    final placed = layoutOverlapping<TimeBounds>(const [
      TimeBounds.timed(540, 600),
      TimeBounds.timed(570, 630),
      TimeBounds.timed(720, 780),
    ], (b) => b);
    expect(placed.map((p) => p.column), [0, 1, 0]);
    expect(placed.map((p) => p.columnCount), [2, 2, 1]);
  });

  test('job identity shows the customer and the title once', () {
    String id(String title, String customer, [String ref = '']) =>
        formatCalendarJobIdentity(
          title: title,
          jobReference: ref,
          customerName: customer,
        );
    expect(id('Boiler service', 'Jo Bloggs'), 'Jo Bloggs · Boiler service');
    expect(id('Jo Bloggs', 'jo bloggs'), 'jo bloggs');
    expect(id('', 'Jo Bloggs', 'J-12'), 'Jo Bloggs · J-12');
    expect(id('Boiler service', 'Unknown Customer'), 'Boiler service');
  });

  test('week and month dates are whole Sunday-first weeks', () {
    final week = weekOf(DateTime(2026, 3, 31, 15));
    expect(week.first, DateTime(2026, 3, 29));
    expect(week.last, DateTime(2026, 4, 4));
    // Spans the UK clock change without skipping or repeating a date.
    expect(week.map((d) => d.day), [29, 30, 31, 1, 2, 3, 4]);
    final month = monthGridDates(DateTime(2026, 3, 15));
    expect(month.length % 7, 0);
    expect(month.first.weekday, DateTime.sunday);
    expect(month.where((d) => d.month == 3).length, 31);
  });

  for (final scale in [1.0, 2.0]) {
    testWidgets('daily and weekly grids fit a small phone at text x$scale', (
      tester,
    ) async {
      ScheduleDay day(DateTime date) => ScheduleDay(
        date: date,
        total: 12345.5,
        entries: [
          for (var i = 0; i < 4; i++) _entry('t$i'),
          for (var i = 0; i < 6; i++) _entry('a$i', time: ''),
          _entry('late', time: '23:50'),
        ],
      );
      await _pumpPhone(
        tester,
        TimeGridView(days: [day(DateTime(2026, 3, 2))]),
        text: scale,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await _pumpPhone(
        tester,
        TimeGridView(
          key: const ValueKey('week'),
          days: weekOf(DateTime(2026, 3, 2)).map(day).toList(),
        ),
        text: scale,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      // Let the one-off font load finish before teardown.
      await tester.runAsync(GoogleFonts.pendingFonts);
      await tester.pump(const Duration(seconds: 1));
    });
  }

  testWidgets('tapping a block opens it and a header opens that day', (
    tester,
  ) async {
    var opened = false;
    DateTime? day;
    await _pumpPhone(
      tester,
      TimeGridView(
        days: [
          for (final date in weekOf(DateTime(2026, 3, 2)))
            ScheduleDay(
              date: date,
              entries: [
                if (date.weekday == DateTime.sunday)
                  _entry('1', onTap: () => opened = true),
              ],
            ),
        ],
        onDayTap: (d) => day = d,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Job 1'));
    await tester.tap(find.text('MON'));
    expect(opened, true);
    expect(day, DateTime(2026, 3, 2));
  });

  testWidgets('month view: day tap, overflow sheet and swipe', (tester) async {
    DateTime? day;
    var opened = false;
    var next = 0;
    final month = DateTime(2026, 3);
    await _pumpPhone(
      tester,
      ScheduleMonthView(
        month: month,
        days: [
          for (final date in monthGridDates(month))
            ScheduleDay(
              date: date,
              entries: [
                if (date == DateTime(2026, 3, 3))
                  for (var i = 0; i < 5; i++)
                    _entry('$i', onTap: () => opened = true),
              ],
            ),
        ],
        onDayTap: (d) => day = d,
        onPreviousMonth: () {},
        onNextMonth: () => next++,
      ),
    );
    expect(tester.takeException(), isNull);

    await tester.tap(find.byKey(const ValueKey('month-day-2026-03-04')));
    expect(day, DateTime(2026, 3, 4));

    await tester.tap(find.text('+2 more'));
    await tester.pumpAndSettle();
    expect(find.text('5 bookings'), findsOneWidget);
    await tester.tap(find.text('Job 0'));
    await tester.pumpAndSettle();
    expect(opened, true);
    expect(find.text('5 bookings'), findsNothing);

    await tester.fling(
      find.byType(ScheduleMonthView),
      const Offset(-200, 0),
      800,
    );
    expect(next, 1);
  });

  testWidgets('layout toggle reports the chosen layout', (tester) async {
    CalendarLayout? chosen;
    await _pumpPhone(
      tester,
      CalendarLayoutToggle(
        value: CalendarLayout.classic,
        onChanged: (v) => chosen = v,
      ),
    );
    await tester.tap(find.byTooltip('Schedule layout'));
    expect(chosen, CalendarLayout.schedule);
  });
}
