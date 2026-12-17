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
  backgroundColor: ThemeConfig(context).McardBackground,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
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
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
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
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete event?'),
        content: const Text(
          'Delete this Private Event and free the blocked time?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep event'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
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

  Widget _when(ThemeConfig theme, String label, DateTime value, bool isStart) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Text(
              label,
              style: outfitMedium(fontSize: 13, color: theme.MsecondaryText),
            ),
          ),
          Expanded(
            flex: 3,
            child: OutlinedButton(
              onPressed: _canManage
                  ? () => _pickDate(value, isStart: isStart)
                  : null,
              child: Text(DateFormat('EEE, d MMM yyyy').format(value)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: OutlinedButton(
              onPressed: _canManage
                  ? () => _pickTime(value, isStart: isStart)
                  : null,
              child: Text(DateFormat('HH:mm').format(value)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final text = outfitRegular(fontSize: 14, color: theme.MprimaryText);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.event == null ? 'New Private Event' : 'Private Event',
              style: outfitBold(fontSize: 18, color: theme.MprimaryText),
            ),
            const SizedBox(height: 4),
            Text(
              'Blocks availability without creating a job or sending any customer communication.',
              style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Personal'),
                  selected: _scope == 'personal',
                  onSelected: _canManage
                      ? (_) => setState(() => _scope = 'personal')
                      : null,
                ),
                ChoiceChip(
                  label: const Text('Entire Business'),
                  selected: _scope == 'business',
                  onSelected: _canManage && _canBusiness
                      ? (_) => setState(() => _scope = 'business')
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              _scope == 'business'
                  ? 'Blocks jobs and site visits for the whole team.'
                  : _isOwner
                  ? 'Blocks your jobs and site visits, and unassigned ones.'
                  : 'Blocks jobs assigned to you.',
              style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _title,
              enabled: _canManage,
              maxLength: kPrivateEventMaxTitle,
              style: text,
              decoration: const InputDecoration(
                labelText: 'Title (optional)',
                counterText: '',
              ),
            ),
            const SizedBox(height: 12),
            _when(theme, 'Start', _start, true),
            _when(theme, 'End', _end, false),
            TextField(
              controller: _notes,
              enabled: _canManage,
              maxLength: kPrivateEventMaxNotes,
              maxLines: 3,
              style: text,
              decoration: const InputDecoration(
                labelText: 'Notes (optional, team-visible)',
                counterText: '',
              ),
            ),
            if (_error.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                _error,
                style: outfitRegular(fontSize: 13, color: Colors.red),
              ),
            ],
            const SizedBox(height: 12),
            if (!_canManage)
              Text(
                'Only the creator, business owner or active manager can edit this event.',
                style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
              )
            else
              Row(
                children: [
                  if (widget.event != null)
                    IconButton(
                      onPressed: _saving ? null : _delete,
                      icon: const Icon(Icons.delete_outline, color: Colors.red),
                    ),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primary,
                        foregroundColor: white,
                      ),
                      onPressed: _saving ? null : _save,
                      child: Text(
                        _saving
                            ? 'Saving…'
                            : widget.event == null
                            ? 'Create Event'
                            : 'Save Changes',
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
