import 'dart:math' as math;

import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/model/calendar_time_grid.dart';
import 'package:day_done/widget/calendar/calendar_entry.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

const int _maxChips = 3;
const double _chipHeight = 16;
const double _minCellHeight = 92;

/// Full month grid with every booking shown inside its date. Tapping a date
/// opens that day; "+N" lists everything booked on it. Swipe to change month.
class ScheduleMonthView extends StatelessWidget {
  final DateTime month;

  /// One entry per cell, for the dates in [monthGridDates].
  final List<ScheduleDay> days;
  final ValueChanged<DateTime> onDayTap;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;

  const ScheduleMonthView({
    super.key,
    required this.month,
    required this.days,
    required this.onDayTap,
    required this.onPreviousMonth,
    required this.onNextMonth,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final weeks = days.length ~/ 7;

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.15,
      child: GestureDetector(
        onHorizontalDragEnd: (details) {
          final velocity = details.primaryVelocity ?? 0;
          if (velocity > 200) onPreviousMonth();
          if (velocity < -200) onNextMonth();
        },
        child: Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.MstrokeColor),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 32,
                child: Row(
                  children: [
                    for (final name in const [
                      'Sun',
                      'Mon',
                      'Tue',
                      'Wed',
                      'Thu',
                      'Fri',
                      'Sat',
                    ])
                      Expanded(
                        child: Center(
                          child: Text(
                            name,
                            style: outfitMedium(
                              fontSize: 11,
                              color: theme.MsecondaryText,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final height = math.max(
                      _minCellHeight,
                      constraints.maxHeight / weeks,
                    );
                    return SingleChildScrollView(
                      child: Column(
                        children: [
                          for (var w = 0; w < weeks; w++)
                            SizedBox(
                              height: height,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  for (var d = 0; d < 7; d++)
                                    Expanded(
                                      child: _cell(
                                        context,
                                        theme,
                                        days[w * 7 + d],
                                        showLeftBorder: d > 0,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cell(
    BuildContext context,
    ThemeConfig theme,
    ScheduleDay day, {
    required bool showLeftBorder,
  }) {
    final inMonth = day.date.month == month.month;
    final today = DateUtils.isSameDay(day.date, DateTime.now());
    final visible = day.entries.take(_maxChips).toList();
    final hidden = day.entries.length - visible.length;
    final side = BorderSide(color: theme.MstrokeColor);

    return Material(
      color: inMonth
          ? (today ? primary.withValues(alpha: 0.06) : Colors.transparent)
          : theme.MsecondaryBackground.withValues(alpha: 0.5),
      child: InkWell(
        key: ValueKey('month-day-${DateFormat('yyyy-MM-dd').format(day.date)}'),
        onTap: () => onDayTap(day.date),
        child: Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            border: Border(
              top: side,
              left: showLeftBorder ? side : BorderSide.none,
            ),
          ),
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: Column(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: today ? primary : null,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${day.date.day}',
                    style: outfitMedium(
                      fontSize: 11,
                      color: today
                          ? white
                          : inMonth
                          ? theme.MprimaryText
                          : theme.MdisabledText,
                    ),
                  ),
                ),
                for (final entry in visible) _chip(theme, entry),
                if (hidden > 0)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _showDaySheet(context, day),
                    child: SizedBox(
                      height: 18,
                      width: double.infinity,
                      child: Center(
                        child: Text(
                          '+$hidden more',
                          maxLines: 1,
                          style: outfitBold(fontSize: 9, color: primary),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Narrow phone cells only have room for the time; the colour says what it is.
  Widget _chip(ThemeConfig theme, CalendarEntry entry) {
    final label = switch (entry.kind) {
      CalendarEntryKind.holiday => 'Holiday',
      _ when entry.bounds.isAllDay => entry.bounds.label,
      _ => formatGridMinutes(entry.bounds.startMinutes!),
    };

    return Container(
      height: _chipHeight - 2,
      width: double.infinity,
      margin: const EdgeInsets.only(top: 2),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: entry.fill(theme),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          Container(width: 3, color: entry.accent ?? entry.color),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1),
                child: Text(
                  label,
                  style: outfitMedium(fontSize: 9, color: entry.ink(theme)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showDaySheet(BuildContext context, ScheduleDay day) {
    final theme = ThemeConfig(context);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: theme.McardBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheet) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheet).size.height * 0.75,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: theme.MstrokeColor,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  DateFormat('EEEE, d MMMM').format(day.date),
                  style: outfitBold(fontSize: 18, color: theme.MprimaryText),
                ),
                Text(
                  '${day.entries.length} bookings',
                  style: outfitRegular(
                    fontSize: 13,
                    color: theme.MsecondaryText,
                  ),
                ),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: day.entries.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) =>
                        _sheetRow(sheet, theme, day.entries[i]),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      Navigator.of(sheet).pop();
                      onDayTap(day.date);
                    },
                    child: Text(
                      'Open day',
                      style: outfitBold(fontSize: 14, color: white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sheetRow(BuildContext sheet, ThemeConfig theme, CalendarEntry entry) {
    return Material(
      color: entry.fill(theme),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: entry.onTap == null
            ? null
            : () {
                Navigator.of(sheet).pop();
                entry.onTap!();
              },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 4,
                height: 32,
                decoration: BoxDecoration(
                  color: entry.accent ?? entry.color,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: outfitBold(fontSize: 14, color: entry.ink(theme)),
                    ),
                    Text(
                      [
                        entry.bounds.label,
                        if (entry.subtitle.isNotEmpty) entry.subtitle,
                      ].join(' · '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: outfitRegular(
                        fontSize: 12,
                        color: theme.MsecondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              if (entry.onTap != null)
                Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: theme.MsecondaryText,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
