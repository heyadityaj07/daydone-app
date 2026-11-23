import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class _NoteEntry {
  final String timestamp;
  final String name;
  final String body;
  _NoteEntry({required this.timestamp, required this.name, required this.body});
}

List<_NoteEntry> _parseNotes(String raw) {
  if (raw.trim().isEmpty) return [];
  final RegExp headerRe = RegExp(
    r'^(\d{2}/\d{2}/\d{4}, \d{2}:\d{2}:\d{2}) — (.+)$',
    multiLine: true,
  );
  final matches = headerRe.allMatches(raw).toList();
  if (matches.isEmpty) return [];
  final List<_NoteEntry> entries = [];
  for (int i = 0; i < matches.length; i++) {
    final m = matches[i];
    final timestamp = m.group(1)!.trim();
    final name = m.group(2)!.trim();
    final bodyStart = m.end;
    final bodyEnd = (i + 1 < matches.length)
        ? matches[i + 1].start
        : raw.length;
    final body = raw.substring(bodyStart, bodyEnd).trim();
    entries.add(_NoteEntry(timestamp: timestamp, name: name, body: body));
  }
  entries.sort((a, b) {
    DateTime parse(String t) {
      try {
        final parts = t.split(', ');
        final d = parts[0].split('/').map(int.parse).toList();
        final time = parts[1].split(':').map(int.parse).toList();
        return DateTime(d[2], d[1], d[0], time[0], time[1], time[2]);
      } catch (_) {
        return DateTime(1970);
      }
    }

    return parse(b.timestamp).compareTo(parse(a.timestamp));
  });
  return entries;
}

class EmployeeJobNotesTab extends StatefulWidget {
  final HomeJobModel job;
  final bool isSiteVisit;

  const EmployeeJobNotesTab({
    super.key,
    required this.job,
    this.isSiteVisit = false,
  });

  @override
  State<EmployeeJobNotesTab> createState() => _EmployeeJobNotesTabState();
}

class _EmployeeJobNotesTabState extends State<EmployeeJobNotesTab> {
  final TextEditingController _noteCtrl = TextEditingController();
  bool _isSaving = false;
  late HomeJobModel _job;

  @override
  void initState() {
    super.initState();
    _job = widget.job;
  }

  @override
  void didUpdateWidget(covariant EmployeeJobNotesTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.job != widget.job) setState(() => _job = widget.job);
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveNote() async {
    final body = _noteCtrl.text.trim();
    if (body.isEmpty) return;
    setState(() => _isSaving = true);
    try {
      final displayName = AppPreferences.getDisplayName() ?? 'Employee';
      final now = DateTime.now();
      final timestamp = DateFormat('dd/MM/yyyy, HH:mm:ss').format(now);
      final entry = '$timestamp — $displayName\n$body';
      final existing = _job.employeeJobNotes.trim();
      final updated = existing.isEmpty ? entry : '$existing\n\n$entry';
      await FirebaseFirestore.instance.collection('jobs').doc(_job.id).update({
        'employeeJobNotes': updated,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      setState(() => _job = _job.copyWith(employeeJobNotes: updated));
      _noteCtrl.clear();
      AppSnackbar().show(
        title: 'Note Saved',
        message: 'Your note has been added.',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to save note. Please try again.',
        type: SnackType.error,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final isDark = theme.isDarkMode;
    final accentColor = widget.isSiteVisit
        ? const Color(0xFF9333EA)
        : primaryTheme;
    final currentUserName = AppPreferences.getDisplayName() ?? '';
    final allNotes = _parseNotes(_job.employeeJobNotes);
    final myNotes = allNotes.where((n) => n.name == currentUserName).toList();
    final isWide = MediaQuery.of(context).size.width > 700;

    final notesPanel = _buildMyNotes(theme, isDark, myNotes, accentColor);
    final addPanel = _buildAddNote(theme, accentColor);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Container(
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: theme.MstrokeColor),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.description_outlined, color: accentColor, size: 20),
                const SizedBox(width: 10),
                Text(
                  widget.isSiteVisit
                      ? 'Employee Site Visit Notes'
                      : 'Employee Job Notes',
                  style: outfitBold(fontSize: 18, color: theme.MprimaryText),
                ),
              ],
            ),
            const SizedBox(height: 20),
            isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 5, child: notesPanel),
                      const SizedBox(width: 24),
                      Expanded(flex: 5, child: addPanel),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      notesPanel,
                      const SizedBox(height: 24),
                      addPanel,
                    ],
                  ),
          ],
        ),
      ),
    );
  }

  Widget _buildMyNotes(
    ThemeConfig theme,
    bool isDark,
    List<_NoteEntry> myNotes,
    Color accentColor,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'My Notes',
          style: outfitMedium(fontSize: 14, color: theme.MsecondaryText),
        ),
        const SizedBox(height: 12),
        if (myNotes.isEmpty)
          Text(
            'No notes yet.',
            style: outfitRegular(
              fontSize: 14,
              color: theme.MsecondaryText,
            ).copyWith(fontStyle: FontStyle.italic),
          )
        else
          Column(
            children: myNotes
                .map((n) => _noteCard(n, theme, isDark, accentColor))
                .toList(),
          ),
      ],
    );
  }

  Widget _noteCard(
    _NoteEntry note,
    ThemeConfig theme,
    bool isDark,
    Color accentColor,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? Colors.grey.shade900 : const Color(0xFFF8F9FA),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: accentColor.withValues(alpha: 0.15),
                child: Text(
                  note.name.isNotEmpty ? note.name[0].toUpperCase() : '?',
                  style: outfitBold(fontSize: 12, color: accentColor),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  note.name,
                  style: outfitMedium(fontSize: 13, color: theme.MprimaryText),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            note.body,
            style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
          ),
          const SizedBox(height: 6),
          Text(
            note.timestamp,
            style: outfitRegular(fontSize: 11, color: theme.MsecondaryText),
          ),
        ],
      ),
    );
  }

  Widget _buildAddNote(ThemeConfig theme, Color accentColor) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Add Note',
          style: outfitMedium(fontSize: 14, color: theme.MsecondaryText),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _noteCtrl,
          maxLines: 5,
          enabled: !_isSaving,
          style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
          decoration: InputDecoration(
            hintText:
                'Add notes about this job (what you did, measurements, issues, etc.)',
            hintStyle: outfitRegular(fontSize: 13, color: theme.MsecondaryText),
            filled: true,
            fillColor: theme.MprimaryBackground,
            contentPadding: const EdgeInsets.all(14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: theme.MstrokeColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: theme.MstrokeColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(color: accentColor, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _job.employeeJobNotes.trim().isEmpty
                  ? 'Your first note will be added.'
                  : 'Your note will be appended.',
              style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
            ),
            SizedBox(
              height: 40,
              child: ElevatedButton(
                onPressed: _isSaving ? null : _saveNote,
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text(
                        'Save Note',
                        style: outfitMedium(fontSize: 14, color: Colors.white),
                      ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
