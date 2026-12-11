import 'dart:async';
import 'dart:math' as math;

import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/model/calendar_time_grid.dart';
import 'package:day_done/widget/calendar/calendar_entry.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

const double _axisWidth = 48;
const double _hourHeight = 64;
const double _minDayWidth = 104;
const double _minBlockHeight = 30;
const double _chipHeight = 26;
const int _maxWeekChips = 3;
const double _topGap = 8;

/// Hours down the side, one column per day. Used for both the Daily (one day)
/// and Weekly (seven days, scrolls sideways) schedule layouts.
class TimeGridView extends StatefulWidget {
  final List<ScheduleDay> days;

  /// Called when a week header or "+N more" is tapped.
  final ValueChanged<DateTime>? onDayTap;

  const TimeGridView({super.key, required this.days, this.onDayTap});

  @override
  State<TimeGridView> createState() => _TimeGridViewState();
}

class _TimeGridViewState extends State<TimeGridView> {
  final _headerScroll = ScrollController();
  final _bodyScroll = ScrollController();
  ScrollController? _verticalScroll;
  late Timer _clock;
  DateTime _now = DateTime.now();
  bool _scrolledToToday = false;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(
      const Duration(minutes: 1),
      (_) => setState(() => _now = DateTime.now()),
    );
    _headerScroll.addListener(() => _mirror(_headerScroll, _bodyScroll));
    _bodyScroll.addListener(() => _mirror(_bodyScroll, _headerScroll));
  }

  void _mirror(ScrollController from, ScrollController to) {
    if (!from.hasClients || !to.hasClients) return;
    if ((to.offset - from.offset).abs() < 0.5) return;
    to.jumpTo(from.offset.clamp(0, to.position.maxScrollExtent));
  }

  @override
  void dispose() {
    _clock.cancel();
    _headerScroll.dispose();
    _bodyScroll.dispose();
    _verticalScroll?.dispose();
    super.dispose();
  }

  bool _isToday(DateTime d) => DateUtils.isSameDay(d, _now);

  @override
  Widget build(BuildContext context) {
    // The grid has fixed geometry, so very large system text is capped.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: Builder(builder: _buildGrid),
    );
  }

  Widget _buildGrid(BuildContext context) {
    final theme = ThemeConfig(context);
    final days = widget.days;
    final isWeek = days.length > 1;
    final range = gridHourRange([
      for (final day in days)
        for (final e in day.entries) e.bounds,
    ]);
    final gridHeight = (range.endHour - range.startHour) * _hourHeight;

    // Open on the first booking of the day rather than on empty hours.
    if (_verticalScroll == null) {
      final starts = [
        for (final day in days)
          for (final e in day.entries)
            if (!e.bounds.isAllDay) e.bounds.startMinutes!,
      ];
      final target = starts.isEmpty
          ? 0.0
          : (starts.reduce(math.min) / 60 - range.startHour) * _hourHeight - 8;
      _verticalScroll = ScrollController(
        initialScrollOffset: math.max(0, target),
      );
    }

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final available = constraints.maxWidth - _axisWidth;
          final dayWidth = isWeek
              ? math.max(_minDayWidth, available / days.length)
              : available;

          if (isWeek && !_scrolledToToday) {
            _scrolledToToday = true;
            final today = days.indexWhere((d) => _isToday(d.date));
            if (today > 0) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted || !_bodyScroll.hasClients) return;
                _bodyScroll.jumpTo(
                  math.min(
                    today * dayWidth,
                    _bodyScroll.position.maxScrollExtent,
                  ),
                );
              });
            }
          }

          final allDayCounts = [
            for (final d in days)
              d.entries.where((e) => e.bounds.isAllDay).length,
          ];
          final most = allDayCounts.fold(0, math.max);
          final rows = isWeek
              ? math.min(most, _maxWeekChips + 1)
              : math.min(most, 3);
          final allDayHeight = rows == 0 ? 0.0 : rows * _chipHeight + 6;

          return Column(
            children: [
              if (isWeek || rows > 0)
                DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(color: theme.MstrokeColor),
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      SizedBox(
                        width: _axisWidth,
                        height: allDayHeight,
                        child: rows == 0
                            ? null
                            : Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  'All day',
                                  textAlign: TextAlign.center,
                                  style: outfitMedium(
                                    fontSize: 10,
                                    color: theme.MsecondaryText,
                                  ),
                                ),
                              ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          controller: _headerScroll,
                          scrollDirection: Axis.horizontal,
                          physics: const ClampingScrollPhysics(),
                          child: Row(
                            children: [
                              for (final day in days)
                                SizedBox(
                                  width: dayWidth,
                                  child: Column(
                                    children: [
                                      if (isWeek) _dayHeader(day, theme),
                                      if (rows > 0)
                                        SizedBox(
                                          height: allDayHeight,
                                          child: _allDayLane(
                                            day,
                                            theme,
                                            isWeek,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              Expanded(
                child: SingleChildScrollView(
                  controller: _verticalScroll,
                  padding: const EdgeInsets.symmetric(vertical: _topGap),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _hourAxis(range.startHour, range.endHour, theme),
                      Expanded(
                        child: SingleChildScrollView(
                          controller: _bodyScroll,
                          scrollDirection: Axis.horizontal,
                          physics: const ClampingScrollPhysics(),
                          clipBehavior: Clip.hardEdge,
                          child: Row(
                            children: [
                              for (final day in days)
                                _dayColumn(
                                  day,
                                  theme,
                                  dayWidth,
                                  gridHeight,
                                  range.startHour,
                                  range.endHour,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _dayHeader(ScheduleDay day, ThemeConfig theme) {
    final today = _isToday(day.date);
    return InkWell(
      onTap: widget.onDayTap == null ? null : () => widget.onDayTap!(day.date),
      child: Container(
        height: day.total == null ? 58 : 72,
        width: double.infinity,
        decoration: BoxDecoration(
          color: today ? primary.withValues(alpha: 0.07) : null,
          border: Border(left: BorderSide(color: theme.MstrokeColor)),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                DateFormat('E').format(day.date).toUpperCase(),
                style: outfitMedium(
                  fontSize: 10,
                  color: today ? primary : theme.MsecondaryText,
                ),
              ),
              const SizedBox(height: 2),
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: today ? primary : null,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  '${day.date.day}',
                  style: outfitBold(
                    fontSize: 14,
                    color: today ? white : theme.MprimaryText,
                  ),
                ),
              ),
              if (day.total != null)
                Text(
                  day.total! > 0 ? '£${day.total!.toStringAsFixed(2)}' : '',
                  style: outfitMedium(
                    fontSize: 10,
                    color: theme.MsecondaryText,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _allDayLane(ScheduleDay day, ThemeConfig theme, bool isWeek) {
    final all = day.entries.where((e) => e.bounds.isAllDay).toList();
    // The single-day lane scrolls; week columns collapse into "+N more".
    final visible = isWeek && all.length > _maxWeekChips + 1
        ? all.take(_maxWeekChips).toList()
        : all;
    final hidden = all.length - visible.length;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: theme.MstrokeColor)),
      ),
      child: ListView(
        primary: false,
        padding: const EdgeInsets.all(3),
        physics: isWeek ? const NeverScrollableScrollPhysics() : null,
        children: [
          for (final entry in visible) _allDayChip(entry, theme),
          if (hidden > 0)
            InkWell(
              onTap: widget.onDayTap == null
                  ? null
                  : () => widget.onDayTap!(day.date),
              child: SizedBox(
                height: _chipHeight,
                child: Center(
                  child: Text(
                    '+$hidden more',
                    style: outfitMedium(fontSize: 11, color: primary),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _allDayChip(CalendarEntry entry, ThemeConfig theme) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 3),
      child: _EntrySurface(
        entry: entry,
        child: SizedBox(
          height: _chipHeight - 3,
          child: Row(
            children: [
              if (entry.icon != null) ...[
                Icon(entry.icon, size: 12, color: entry.ink(theme)),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  entry.subtitle.isEmpty
                      ? entry.title
                      : '${entry.title} · ${entry.subtitle}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _titleStyle(entry, theme, 11),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _hourAxis(int startHour, int endHour, ThemeConfig theme) {
    return SizedBox(
      width: _axisWidth,
      height: (endHour - startHour) * _hourHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var h = startHour; h < endHour; h++)
            Positioned(
              top: (h - startHour) * _hourHeight - 7,
              left: 0,
              right: 6,
              child: Text(
                formatGridMinutes(h * 60),
                textAlign: TextAlign.right,
                style: outfitRegular(fontSize: 10, color: theme.MsecondaryText),
              ),
            ),
        ],
      ),
    );
  }

  Widget _dayColumn(
    ScheduleDay day,
    ThemeConfig theme,
    double width,
    double height,
    int startHour,
    int endHour,
  ) {
    final today = _isToday(day.date);
    final placed = layoutOverlapping<CalendarEntry>(
      day.entries,
      (e) => e.bounds,
    );
    final nowMinutes = _now.hour * 60 + _now.minute;
    final showNow =
        today && nowMinutes >= startHour * 60 && nowMinutes <= endHour * 60;

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: today ? primary.withValues(alpha: 0.04) : null,
        border: Border(left: BorderSide(color: theme.MstrokeColor)),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var h = startHour; h < endHour; h++)
            Positioned(
              top: (h - startHour) * _hourHeight,
              left: 0,
              right: 0,
              child: Divider(
                height: 1,
                thickness: 1,
                color: theme.MstrokeColor.withValues(alpha: 0.6),
              ),
            ),
          for (final event in placed)
            _timedBlock(event, theme, width - 1, startHour),
          if (showNow)
            Positioned(
              top: (nowMinutes - startHour * 60) / 60 * _hourHeight - 4,
              left: 0,
              right: 0,
              child: const IgnorePointer(child: _NowLine()),
            ),
        ],
      ),
    );
  }

  Widget _timedBlock(
    PlacedEvent<CalendarEntry> event,
    ThemeConfig theme,
    double dayWidth,
    int startHour,
  ) {
    final entry = event.item;
    final bounds = event.bounds;
    final top = (bounds.startMinutes! - startHour * 60) / 60 * _hourHeight;
    final height = math.max(
      _minBlockHeight,
      (bounds.endMinutes! - bounds.startMinutes!) / 60 * _hourHeight,
    );
    final width = dayWidth / event.columnCount;
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 1.2);
    // How many ~16px text lines fit inside the block.
    final lines = math.max(1, ((height - 8) / (16 * scale)).floor());
    final ink = entry.ink(theme);

    final text = <Widget>[
      if (lines >= 2)
        Row(
          children: [
            if (entry.icon != null && width > 40) ...[
              Icon(entry.icon, size: 11, color: ink),
              const SizedBox(width: 3),
            ],
            Expanded(child: _line(bounds.label, ink, 10)),
          ],
        ),
      Text(
        entry.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: _titleStyle(entry, theme, 12),
      ),
      if (lines >= 3 && entry.subtitle.isNotEmpty)
        _line(entry.subtitle, ink, 11),
      for (final detail in entry.details.take(math.max(0, lines - 3)))
        _line(detail, ink.withValues(alpha: 0.8), 10),
    ];

    return Positioned(
      top: top + 1,
      left: event.column * width + 2,
      width: math.max(0, width - 3),
      height: height - 2,
      child: Semantics(
        button: entry.onTap != null,
        label: '${entry.title} ${bounds.label}',
        child: _EntrySurface(
          entry: entry,
          child: SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: text,
            ),
          ),
        ),
      ),
    );
  }

  Widget _line(String value, Color color, double size) => Text(
    value,
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: outfitRegular(fontSize: size, color: color),
  );

  TextStyle _titleStyle(CalendarEntry entry, ThemeConfig theme, double size) {
    return outfitBold(
      fontSize: size,
      color: entry.ink(theme),
    ).copyWith(decoration: entry.cancelled ? TextDecoration.lineThrough : null);
  }
}

/// Tinted, tappable rounded box with the optional payment stripe.
class _EntrySurface extends StatelessWidget {
  final CalendarEntry entry;
  final Widget child;

  const _EntrySurface({required this.entry, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Material(
      color: entry.fill(theme),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: entry.color.withValues(alpha: 0.35)),
      ),
      child: InkWell(
        onTap: entry.onTap,
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            Padding(
              padding: EdgeInsets.only(
                left: entry.accent == null ? 5 : 8,
                right: 3,
              ),
              child: child,
            ),
            if (entry.accent != null)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 3,
                child: ColoredBox(color: entry.accent!),
              ),
          ],
        ),
      ),
    );
  }
}

class _NowLine extends StatelessWidget {
  const _NowLine();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      height: 8,
      child: Stack(
        alignment: Alignment.centerLeft,
        children: [
          Divider(height: 1.5, thickness: 1.5, color: Colors.red),
          CircleAvatar(radius: 4, backgroundColor: Colors.red),
        ],
      ),
    );
  }
}
