/// Private Event card, add/edit sheet and the "time is blocked" alert, shared by
/// the owner and employee calendars.
library;

import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/model/private_event.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/services/private_event_service.dart';
import 'package:day_done/widget/confirmation_dialog.dart';
import 'package:day_done/widget/custom_button.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

const Color kPrivateEventColor = Color(0xFF4F46E5);

String get _role => (AppPreferences.getRole() ?? '').toLowerCase();

/// Shown when a job or site visit cannot be saved over a Private Event.
Future<void> showTimeBlockedDialog(String message) async {
  final context = Get.context;
  if (context == null) return;
  final theme = ThemeConfig(context);
  await showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: theme.McardBackground,
      icon: const Icon(Icons.event_busy, color: kPrivateEventColor, size: 32),
      title: Text(
        'This time is blocked',
        textAlign: TextAlign.center,
        style: outfitBold(fontSize: 18, color: theme.MprimaryText),
      ),
      content: Text(
        message,
        textAlign: TextAlign.center,
        style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

/// Adds a Private Event on the calendar's selected day.
class PrivateEventButton extends StatelessWidget {
  final DateTime Function() date;

  const PrivateEventButton({super.key, required this.date});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    // Shorter on small phones and large text, so the field beside it stays usable.
    final compact =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(10) > 11.5;
    return Semantics(
      button: true,
      label: 'New Private Event',
      excludeSemantics: true,
      child: Material(
        color: theme.MsecondaryBackground,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => showPrivateEventSheet(context, date: date()),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.add, size: 18, color: primary),
                const SizedBox(width: 4),
                Text(
                  compact ? 'Private' : 'Private Event',
                  style: outfitMedium(fontSize: 13, color: primary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class PrivateEventCard extends StatelessWidget {
  final PrivateEvent event;
  final DateTime date;

  const PrivateEventCard({super.key, required this.event, required this.date});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return GestureDetector(
      onTap: () => showPrivateEventSheet(context, event: event, date: date),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: kPrivateEventColor.withValues(
            alpha: theme.isDarkMode ? 0.22 : 0.08,
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: kPrivateEventColor.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(
              event.isBusiness ? Icons.business : Icons.lock_outline,
              size: 18,
              color: kPrivateEventColor,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: outfitBold(fontSize: 14, color: theme.MprimaryText),
                  ),
                  Text(
                    '${event.timeLabelFor(date)} · ${event.isBusiness ? 'Entire business' : 'Personal'}',
                    style: outfitRegular(
                      fontSize: 12,
                      color: theme.MsecondaryText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Opens [event] for editing, or a new one on [date].
Future<void> showPrivateEventSheet(
  BuildContext context, {
  PrivateEvent? event,
  required DateTime date,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: ThemeConfig(context).McardBackground,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder: (_) => _PrivateEventSheet(event: event, date: date),
);

class _PrivateEventSheet extends StatefulWidget {
  final PrivateEvent? event;
  final DateTime date;

  const _PrivateEventSheet({this.event, required this.date});

  @override
  State<_PrivateEventSheet> createState() => _PrivateEventSheetState();
}

class _PrivateEventSheetState extends State<_PrivateEventSheet> {
  late final TextEditingController _title;
  late final TextEditingController _notes;
  late String _scope;
  late DateTime _start;
  late DateTime _end;
  bool _saving = false;
  String _error = '';

  @override
  void initState() {
    super.initState();
    final event = widget.event;
    // A new event starts at the next full hour on the chosen day.
    final d = widget.date;
    final fallback = DateTime(
      d.year,
      d.month,
      d.day,
      (DateTime.now().hour + 1).clamp(0, 22),
    );
    _start = event?.startAt ?? fallback;
    _end = event?.endAt ?? fallback.add(const Duration(hours: 1));
    _scope = event?.scope ?? 'personal';
    _title = TextEditingController(
      text: event == null || event.title == kPrivateEventDefaultTitle
          ? ''
          : event.title,
    );
    _notes = TextEditingController(text: event?.notes ?? '');
  }

  @override
  void dispose() {
    _title.dispose();
    _notes.dispose();
    super.dispose();
  }

  bool get _isOwner => _role == 'owner';
  bool get _canBusiness => _isOwner || _role == 'manager';
  bool get _canManage =>
      widget.event == null ||
      _canBusiness ||
      widget.event!.createdBy == AppPreferences.getUserId();

  /// Moving the start past the end carries the end along, keeping the length.
  void _setStart(DateTime value) {
    final length = _end.difference(_start);
    setState(() {
      _start = value;
      if (!_end.isAfter(value)) {
        _end = value.add(
          length > Duration.zero ? length : const Duration(hours: 1),
        );
      }
      _error = '';
    });
  }

  void _setEnd(DateTime value) => setState(() {
    if (value.isAfter(_start)) {
      _end = value;
      _error = '';
    } else {
      _error = 'End date and time must be after the start.';
    }
  });

  Future<void> _pickDate(DateTime current, {required bool isStart}) async {
    final first = isStart ? DateTime(2020) : DateUtils.dateOnly(_start);
    final picked = await showDatePicker(
      context: context,
      initialDate: current.isBefore(first) ? first : current,
      firstDate: first,
      lastDate: DateTime(2035, 12, 31),
      builder: (context, child) =>
          Theme(data: _pickerTheme(context), child: child!),
    );
    if (picked == null) return;
    final value = DateTime(
      picked.year,
      picked.month,
      picked.day,
      current.hour,
      current.minute,
    );
    if (isStart) return _setStart(value);
    // Same day as the start with an earlier time: give it an hour instead.
    setState(() {
      _end = value.isAfter(_start)
          ? value
          : _start.add(const Duration(hours: 1));
      _error = '';
    });
  }

  Future<void> _pickTime(DateTime current, {required bool isStart}) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
        child: Theme(data: _pickerTheme(context), child: child!),
      ),
    );
    if (picked == null) return;
    final value = DateTime(
      current.year,
      current.month,
      current.day,
      picked.hour,
      picked.minute,
    );
    isStart ? _setStart(value) : _setEnd(value);
  }

  Future<void> _save() async {
    final tenantId = AppPreferences.getTenantId();
    final userId = AppPreferences.getUserId();
    if (tenantId == null || userId == null) return;
    if (!_end.isAfter(_start)) {
      setState(() => _error = 'End date and time must be after the start.');
      return;
    }
    final old = widget.event;
    final draft = PrivateEvent(
      id: old?.id ?? '',
      tenantId: tenantId,
      createdBy: old?.createdBy ?? userId,
      scope: _scope,
      title: _title.text,
      notes: _notes.text,
      startAt: _start,
      endAt: _end,
      coversUnassigned: old == null || old.createdBy == userId
          ? _isOwner
          : old.coversUnassigned,
    );

    setState(() {
      _saving = true;
      _error = '';
    });
    try {
      final clashes = await PrivateEventService.jobsOverlapping(draft);
      if (clashes.isNotEmpty && !(await _allowAnyway(clashes))) return;
      await PrivateEventService.save(draft);
      if (!mounted) return;
      Navigator.pop(context);
      AppSnackbar().show(
        title: 'Success',
        message: old == null
            ? 'Private Event created.'
            : 'Private Event updated.',
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint('Failed to save Private Event: $e');
      if (mounted) setState(() => _error = 'Failed to save Private Event.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _allowAnyway(List<Map<String, dynamic>> jobs) async {
    if (!mounted) return false;
    final theme = ThemeConfig(context);
    String describe(Map<String, dynamic> job) {
      final name = [
        job['jobReference'] ?? job['title'],
        job['customerName'],
      ].where((v) => v != null && '$v'.isNotEmpty).join(' · ');
      final slot = jobBlockInterval(job);
      return slot == null
          ? name
          : '$name\n${DateFormat('dd/MM/yyyy, HH:mm').format(slot.start)}';
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.McardBackground,
        title: Text(
          'Existing jobs overlap this event',
          style: outfitBold(fontSize: 18, color: theme.MprimaryText),
        ),
        content: SingleChildScrollView(
          child: Text(
            'Allowing the event will not move, cancel or change these jobs.'
            '\n\n${jobs.map(describe).join('\n\n')}',
            style: outfitRegular(fontSize: 13, color: theme.MsecondaryText),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Go Back'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Allow Anyway'),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _delete() async {
    final confirmed = await ConfirmationDialog.show(
      context: context,
      title: 'Delete event?',
      message: 'Delete this Private Event and free the blocked time?',
      confirmText: 'Delete',
      cancelText: 'Keep event',
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;
    setState(() => _saving = true);
    try {
      await PrivateEventService.delete(widget.event!.id);
      if (!mounted) return;
      Navigator.pop(context);
      AppSnackbar().show(
        title: 'Success',
        message: 'Private Event deleted.',
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint('Failed to delete Private Event: $e');
      if (mounted) {
        setState(() {
          _saving = false;
          _error = 'Failed to delete Private Event.';
        });
      }
    }
  }

  ThemeData _pickerTheme(BuildContext context) {
    final theme = ThemeConfig(context);
    WidgetStateColor selected(Color on, Color off) =>
        WidgetStateColor.resolveWith(
          (states) => states.contains(WidgetState.selected) ? on : off,
        );
    final base = theme.isDarkMode
        ? const ColorScheme.dark(primary: primary, onPrimary: white)
        : const ColorScheme.light(primary: primary, onPrimary: white);
    return Theme.of(context).copyWith(
      colorScheme: base.copyWith(
        secondary: primary,
        surface: theme.McardBackground,
        onSurface: theme.MprimaryText,
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: primary),
      ),
      dialogTheme: DialogThemeData(backgroundColor: theme.McardBackground),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: theme.McardBackground,
        dayPeriodColor: selected(primary, Colors.transparent),
        dayPeriodTextColor: selected(white, theme.MprimaryText),
      ),
    );
  }

  Widget _label(ThemeConfig theme, String text) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Text(
      text,
      style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
    ),
  );

  Widget _input(
    ThemeConfig theme,
    TextEditingController controller,
    String hint, {
    required int maxLength,
    int lines = 1,
  }) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: color),
    );
    return TextField(
      controller: controller,
      enabled: _canManage,
      maxLength: maxLength,
      minLines: lines,
      maxLines: lines,
      textCapitalization: TextCapitalization.sentences,
      style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
        counterText: '',
        filled: true,
        fillColor: theme.MsecondaryBackground,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 12,
        ),
        border: border(theme.MstrokeColor),
        enabledBorder: border(theme.MstrokeColor),
        disabledBorder: border(theme.MstrokeColor),
        focusedBorder: border(primary),
      ),
    );
  }

  Widget _scopeOption(
    ThemeConfig theme, {
    required String value,
    required IconData icon,
    required String title,
    required String description,
    required bool enabled,
  }) {
    final selected = _scope == value;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        button: true,
        selected: selected,
        enabled: enabled,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: enabled ? () => setState(() => _scope = value) : null,
          child: Opacity(
            opacity: enabled || selected ? 1 : 0.45,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: selected
                    ? primary.withValues(alpha: theme.isDarkMode ? 0.18 : 0.07)
                    : theme.MsecondaryBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: selected ? primary : theme.MstrokeColor,
                  width: selected ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 20,
                    color: selected ? primary : theme.MsecondaryText,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: outfitBold(
                            fontSize: 14,
                            color: theme.MprimaryText,
                          ),
                        ),
                        Text(
                          description,
                          style: outfitRegular(
                            fontSize: 12,
                            color: theme.MsecondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    size: 22,
                    color: selected ? primary : theme.MsecondaryText,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(
    ThemeConfig theme,
    IconData icon,
    String value,
    VoidCallback onTap,
  ) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: _canManage ? onTap : null,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
      decoration: BoxDecoration(
        color: theme.MsecondaryBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: theme.MsecondaryText),
          const SizedBox(width: 8),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _when(ThemeConfig theme, DateTime value, bool isStart) => Row(
    children: [
      Expanded(
        flex: 6,
        child: _field(
          theme,
          Icons.calendar_today,
          DateFormat('EEE, d MMM yyyy').format(value),
          () => _pickDate(value, isStart: isStart),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        flex: 5,
        child: _field(
          theme,
          Icons.access_time,
          DateFormat('hh:mm a').format(value),
          () => _pickTime(value, isStart: isStart),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final muted = outfitRegular(fontSize: 12, color: theme.MsecondaryText);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_clock_outlined,
                  color: primary,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  widget.event == null ? 'New Private Event' : 'Private Event',
                  style: outfitBold(fontSize: 20, color: theme.MprimaryText),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.pop(context),
                tooltip: 'Close',
                icon: Icon(Icons.close, color: theme.MsecondaryText, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Blocks this time without creating a job or contacting customers.',
            style: muted,
          ),
          Divider(height: 24, color: theme.MstrokeColor),
          Text(
            'Who is this for?',
            style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
          ),
          const SizedBox(height: 8),
          _scopeOption(
            theme,
            value: 'personal',
            icon: Icons.lock_outline,
            title: 'Personal',
            description: _isOwner
                ? 'Blocks your own and unassigned work'
                : 'Blocks jobs assigned to you',
            enabled: _canManage,
          ),
          _scopeOption(
            theme,
            value: 'business',
            icon: Icons.business,
            title: 'Entire Business',
            description: _canBusiness
                ? 'Blocks jobs and site visits for the whole team'
                : 'Only the owner or a manager can choose this',
            enabled: _canManage && _canBusiness,
          ),
          _label(theme, 'Title (optional)'),
          _input(
            theme,
            _title,
            'e.g. Dentist appointment',
            maxLength: kPrivateEventMaxTitle,
          ),
          _label(theme, 'Starts'),
          _when(theme, _start, true),
          _label(theme, 'Ends'),
          _when(theme, _end, false),
          _label(theme, 'Notes (optional)'),
          _input(
            theme,
            _notes,
            'Visible to your team',
            maxLength: kPrivateEventMaxNotes,
            lines: 3,
          ),
          if (_error.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(_error, style: outfitRegular(fontSize: 13, color: Colors.red)),
          ],
          const SizedBox(height: 20),
          if (!_canManage)
            Text(
              'Only the creator, business owner or active manager can edit this event.',
              style: muted,
            )
          else ...[
            CustomButton(
              text: widget.event == null ? 'Create Event' : 'Save Changes',
              height: 48,
              boxColor: primary,
              isLoading: _saving,
              onTap: _save,
            ),
            if (widget.event != null)
              TextButton.icon(
                onPressed: _saving ? null : _delete,
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('Delete event'),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
              ),
          ],
        ],
      ),
    );
  }
}
