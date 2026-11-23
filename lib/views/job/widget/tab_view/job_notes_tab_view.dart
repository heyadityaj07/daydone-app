import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/job_details_controller.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

// Helper model to represent a parsed employee note
class EmployeeNoteEntry {
  final String employeeName;
  final String timestamp;
  final String body;

  EmployeeNoteEntry({
    required this.employeeName,
    required this.timestamp,
    required this.body,
  });
}

// Grouped employee notes representation
class EmployeeNoteGroup {
  final String name;
  final List<EmployeeNoteEntry> notes;
  final int count;
  final String lastUpdated;
  final DateTime lastUpdatedDate;

  EmployeeNoteGroup({
    required this.name,
    required this.notes,
    required this.count,
    required this.lastUpdated,
    required this.lastUpdatedDate,
  });
}

// Parses raw string notes matching: "DD/MM/YYYY, HH:MM:SS — Employee Name"
List<EmployeeNoteEntry>? parseEmployeeNotes(String raw) {
  if (raw.trim().isEmpty) return null;

  final RegExp headerRegExp = RegExp(
    r'^(\d{2}/\d{2}/\d{4}, \d{2}:\d{2}:\d{2}) — (.+)$',
    multiLine: true,
  );
  final List<RegExpMatch> matches = headerRegExp.allMatches(raw).toList();

  if (matches.isEmpty) return null;

  final List<EmployeeNoteEntry> entries = [];
  for (int i = 0; i < matches.length; i++) {
    final RegExpMatch match = matches[i];
    final String timestamp = match.group(1)!.trim();
    final String name = match.group(2)!.trim();

    final int bodyStart = match.end;
    final int bodyEnd = (i + 1 < matches.length)
        ? matches[i + 1].start
        : raw.length;
    final String body = raw.substring(bodyStart, bodyEnd).trim();

    entries.add(
      EmployeeNoteEntry(employeeName: name, timestamp: timestamp, body: body),
    );
  }

  return entries;
}

DateTime parseTimestamp(String t) {
  try {
    final parts = t.split(', ');
    final dateParts = parts[0].split('/').map(int.parse).toList();
    final timeParts = parts[1].split(':').map(int.parse).toList();
    return DateTime(
      dateParts[2], // year
      dateParts[1], // month
      dateParts[0], // day
      timeParts[0], // hour
      timeParts[1], // minute
      timeParts[2], // second
    );
  } catch (_) {
    return DateTime(1970);
  }
}

class JobNotesTabView extends StatefulWidget {
  const JobNotesTabView({super.key});

  @override
  State<JobNotesTabView> createState() => _JobNotesTabViewState();
}

class _JobNotesTabViewState extends State<JobNotesTabView> {
  final JobDetailsController controller = Get.find<JobDetailsController>();

  // Text Editing Controllers
  late TextEditingController _descCtrl;
  late TextEditingController _internalNotesCtrl;
  late TextEditingController _customerNotesCtrl;
  final TextEditingController _tagInputCtrl = TextEditingController();
  final TextEditingController _searchCtrl = TextEditingController();

  // Focus Nodes to handle blur save
  final FocusNode _descFocus = FocusNode();
  final FocusNode _internalFocus = FocusNode();
  final FocusNode _customerFocus = FocusNode();

  // Expanded employee sections tracking
  final RxSet<String> _expandedEmployees = <String>{}.obs;
  final RxString _searchQuery = "".obs;

  @override
  void initState() {
    super.initState();
    final job = controller.jobData.value;
    _descCtrl = TextEditingController(text: job?.description ?? '');
    final initialInternalNotes = (job?.internalNotes.isNotEmpty == true)
        ? job!.internalNotes
        : ((job?.isSiteVisit == true) ? (job?.siteVisitNotes ?? '') : '');
    _internalNotesCtrl = TextEditingController(text: initialInternalNotes);
    _customerNotesCtrl = TextEditingController(text: job?.customerNotes ?? '');

    // Setup auto-save focus change listeners
    _descFocus.addListener(
      () => _saveOnBlur(_descFocus, 'description', _descCtrl.text),
    );
    _internalFocus.addListener(
      () =>
          _saveOnBlur(_internalFocus, 'internalNotes', _internalNotesCtrl.text),
    );
    _customerFocus.addListener(
      () =>
          _saveOnBlur(_customerFocus, 'customerNotes', _customerNotesCtrl.text),
    );

    _searchCtrl.addListener(() {
      _searchQuery.value = _searchCtrl.text;
    });

    // Keep fields synchronized with Firestore changes (if updated remotely)
    ever(controller.jobData, (HomeJobModel? job) {
      if (job != null) {
        if (!_descFocus.hasFocus && _descCtrl.text != job.description) {
          _descCtrl.text = job.description;
        }
        final currentInternalNotes = (job.internalNotes.isNotEmpty)
            ? job.internalNotes
            : (job.isSiteVisit ? job.siteVisitNotes : '');
        if (!_internalFocus.hasFocus &&
            _internalNotesCtrl.text != currentInternalNotes) {
          _internalNotesCtrl.text = currentInternalNotes;
        }
        if (!_customerFocus.hasFocus &&
            _customerNotesCtrl.text != job.customerNotes) {
          _customerNotesCtrl.text = job.customerNotes;
        }
      }
    });
  }

  void _saveOnBlur(FocusNode node, String fieldName, String value) {
    if (!node.hasFocus) {
      final job = controller.jobData.value;
      if (job != null) {
        // Only trigger update if the field actually changed
        final String oldValue = fieldName == 'description'
            ? job.description
            : (fieldName == 'internalNotes'
                  ? (job.internalNotes.isNotEmpty
                        ? job.internalNotes
                        : (job.isSiteVisit ? job.siteVisitNotes : ''))
                  : job.customerNotes);
        if (value.trim() != oldValue.trim()) {
          final updates = <String, dynamic>{fieldName: value.trim()};
          if (fieldName == 'internalNotes' && job.isSiteVisit) {
            updates['siteVisitNotes'] = value.trim();
          }
          controller.updateJobFields(updates);
        }
      }
    }
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    _internalNotesCtrl.dispose();
    _customerNotesCtrl.dispose();
    _tagInputCtrl.dispose();
    _searchCtrl.dispose();

    _descFocus.dispose();
    _internalFocus.dispose();
    _customerFocus.dispose();
    super.dispose();
  }

  void _toggleShowDescription(HomeJobModel job) {
    controller.updateJobFields({
      'showDescriptionToEmployees': !(job.showDescriptionToEmployees),
    });
  }

  void _handleAddTag(HomeJobModel job) {
    final tagText = _tagInputCtrl.text.trim();
    if (tagText.isNotEmpty) {
      final currentTags = List<String>.from(job.tags ?? []);
      if (!currentTags.contains(tagText)) {
        currentTags.add(tagText);
        controller.updateJobFields({'tags': currentTags});
      }
      _tagInputCtrl.clear();
    }
  }

  void _handleRemoveTag(HomeJobModel job, String tagToRemove) {
    final currentTags = List<String>.from(job.tags ?? []);
    currentTags.remove(tagToRemove);
    controller.updateJobFields({'tags': currentTags});
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final isDark = theme.isDarkMode;

    return Obx(() {
      final job = controller.jobData.value;
      if (job == null) {
        return Center(
          child: CircularProgressIndicator(
            color: controller.jobData.value?.isSiteVisit == true
                ? const Color(0xFF8200DB)
                : theme.activeColor,
          ),
        );
      }

      final isLocked = controller.isJobFullyPaidAndCompleted;

      // Group and parse employee notes
      final rawEmployeeNotes = job.employeeJobNotes;
      final parsedEmployeeNotes = parseEmployeeNotes(rawEmployeeNotes);
      final hasEmployeeNotes = rawEmployeeNotes.trim().isNotEmpty;

      final rawSiteVisitNotes = job.siteVisitNotes;
      final hasSiteVisitNotes = rawSiteVisitNotes.trim().isNotEmpty;

      List<EmployeeNoteGroup> employeeGroups = [];
      if (parsedEmployeeNotes != null) {
        final Map<String, List<EmployeeNoteEntry>> groupsMap = {};
        for (var note in parsedEmployeeNotes) {
          groupsMap.putIfAbsent(note.employeeName, () => []).add(note);
        }

        employeeGroups = groupsMap.entries.map((e) {
          final sortedNotes = List<EmployeeNoteEntry>.from(e.value);
          sortedNotes.sort(
            (a, b) => parseTimestamp(
              b.timestamp,
            ).compareTo(parseTimestamp(a.timestamp)),
          );
          final lastNote = sortedNotes.first;
          return EmployeeNoteGroup(
            name: e.key,
            notes: sortedNotes,
            count: sortedNotes.length,
            lastUpdated: lastNote.timestamp,
            lastUpdatedDate: parseTimestamp(lastNote.timestamp),
          );
        }).toList();

        // Sort groups by last updated date descending
        employeeGroups.sort(
          (a, b) => b.lastUpdatedDate.compareTo(a.lastUpdatedDate),
        );
      }

      final query = _searchQuery.value.toLowerCase();
      final filteredGroups = employeeGroups
          .where((g) => g.name.toLowerCase().contains(query))
          .toList();

      final bool isWide = MediaQuery.of(context).size.width > 900;

      // LEFT COLUMN widgets (Editable description, notes, tags)
      final leftColumn = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ─── 1. Internal Notes Section ─────────────────────────
          _buildSectionCard(
            theme: theme,
            title: "Internal Notes",
            icon: Icons.people_outline,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _internalNotesCtrl,
                  focusNode: _internalFocus,
                  maxLines: 3,
                  enabled: !isLocked,
                  style: TextStyle(color: theme.MprimaryText, fontSize: 14),
                  decoration: InputDecoration(
                    hintText:
                        "Notes for team members (e.g. gate codes, specific operational details)...",
                    hintStyle: TextStyle(
                      color: theme.MsecondaryText,
                      fontSize: 14,
                    ),
                    filled: true,
                    fillColor: isLocked
                        ? theme.MprimaryBackground
                        : theme.McardBackground,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: theme.MstrokeColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: theme.MstrokeColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: primary, width: 1.5),
                    ),
                  ),
                ),
                8.height,
                Text(
                  "Internal notes are visible to admins and assigned team members. They are not visible to the customer.",
                  style: TextStyle(color: theme.MsecondaryText, fontSize: 11),
                ),
              ],
            ),
          ),
          20.height,

          // ─── 3. Customer Notes Section ─────────────────────────
          _buildSectionCard(
            theme: theme,
            title: "Customer Notes",
            icon: Icons.description_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _customerNotesCtrl,
                  focusNode: _customerFocus,
                  maxLines: 3,
                  enabled: !isLocked,
                  style: TextStyle(color: theme.MprimaryText, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: "Notes specifically intended for the customer...",
                    hintStyle: TextStyle(
                      color: theme.MsecondaryText,
                      fontSize: 14,
                    ),
                    filled: true,
                    fillColor: isLocked
                        ? theme.MprimaryBackground
                        : theme.McardBackground,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: theme.MstrokeColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: theme.MstrokeColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: primary, width: 1.5),
                    ),
                  ),
                ),
                8.height,
                Text(
                  "Customer notes can be included on invoices, quotes, or customer-facing portals.",
                  style: TextStyle(color: theme.MsecondaryText, fontSize: 11),
                ),
              ],
            ),
          ),
          20.height,

          // ─── 4. Tags Section ───────────────────────────────────
          Builder(
            builder: (context) {
              final isSiteVisit = job.isSiteVisit;
              final tagColor = isSiteVisit ? const Color(0xFF8200DB) : primary;
              final chipBg = isSiteVisit
                  ? (isDark
                        ? const Color(0xFF8200DB).withValues(alpha: 0.15)
                        : const Color(0xFFF3E8FF))
                  : const Color(0xFFDBEAFE);
              final chipBorder = isSiteVisit
                  ? const Color(0xFF8200DB)
                  : const Color(0xFFBFDBFE);
              final chipTextColor = isSiteVisit
                  ? const Color(0xFF8200DB)
                  : const Color(0xFF1E40AF);

              return _buildSectionCard(
                theme: theme,
                title: "Tags",
                icon: Icons.local_offer_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _tagInputCtrl,
                      enabled: !isLocked,
                      style: TextStyle(color: theme.MprimaryText, fontSize: 14),
                      textInputAction: TextInputAction.go,
                      onSubmitted: (_) => _handleAddTag(job),
                      decoration: InputDecoration(
                        hintText: "Type a tag and press Enter",
                        hintStyle: TextStyle(
                          color: theme.MsecondaryText,
                          fontSize: 14,
                        ),
                        filled: true,
                        fillColor: isLocked
                            ? theme.MprimaryBackground
                            : theme.McardBackground,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: theme.MstrokeColor),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: theme.MstrokeColor),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: tagColor, width: 1.5),
                        ),
                        suffixIcon: isLocked
                            ? null
                            : IconButton(
                                icon: Icon(Icons.add, color: tagColor),
                                onPressed: () => _handleAddTag(job),
                              ),
                      ),
                    ),
                    if ((job.tags ?? []).isNotEmpty) ...[
                      12.height,
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.grey.shade900
                              : Colors.grey.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: theme.MstrokeColor),
                        ),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: (job.tags ?? []).map<Widget>((tag) {
                            return Chip(
                              label: Text(
                                tag.toString(),
                                style: TextStyle(
                                  color: chipTextColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              backgroundColor: chipBg,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                                side: BorderSide(color: chipBorder),
                              ),
                              deleteIcon: Icon(
                                Icons.close,
                                size: 14,
                                color: chipTextColor,
                              ),
                              onDeleted: isLocked
                                  ? null
                                  : () => _handleRemoveTag(job, tag.toString()),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      );

      // RIGHT COLUMN widgets (Employee notes accordion, Site visit notes)
      final rightColumn = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ─── 5. Employee Notes (Grouped/Parsed) ─────────────────
          if (hasEmployeeNotes) ...[
            Container(
              decoration: BoxDecoration(
                color: theme.McardBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.MstrokeColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.people,
                              color: theme.MsecondaryText,
                              size: 20,
                            ),
                            8.width,
                            Text(
                              "Employee Notes (${parsedEmployeeNotes?.length ?? 0})",
                              style: AppStyle.tx14W4001111.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: theme.MprimaryText,
                              ),
                            ),
                          ],
                        ),
                        if (parsedEmployeeNotes != null) ...[
                          12.height,
                          TextField(
                            controller: _searchCtrl,
                            style: TextStyle(
                              color: theme.MprimaryText,
                              fontSize: 13,
                            ),
                            decoration: InputDecoration(
                              hintText: "Search by employee name...",
                              hintStyle: TextStyle(
                                color: theme.MsecondaryText,
                                fontSize: 13,
                              ),
                              prefixIcon: Icon(
                                Icons.search,
                                color: theme.MsecondaryText,
                                size: 18,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                vertical: 8,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: theme.MstrokeColor,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: theme.MstrokeColor,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: const BorderSide(color: primary),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: parsedEmployeeNotes != null
                        ? Column(
                            children: [
                              ...filteredGroups.map((group) {
                                final isExpanded = _expandedEmployees.contains(
                                  group.name,
                                );
                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: theme.MstrokeColor,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Column(
                                    children: [
                                      GestureDetector(
                                        onTap: () {
                                          if (isExpanded) {
                                            _expandedEmployees.remove(
                                              group.name,
                                            );
                                          } else {
                                            _expandedEmployees.add(group.name);
                                          }
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 10,
                                          ),
                                          color: isDark
                                              ? Colors.grey.shade900
                                              : Colors.grey.shade50,
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Row(
                                                  children: [
                                                    Icon(
                                                      isExpanded
                                                          ? Icons
                                                                .keyboard_arrow_down
                                                          : Icons
                                                                .keyboard_arrow_right,
                                                      color:
                                                          theme.MsecondaryText,
                                                      size: 18,
                                                    ),
                                                    8.width,
                                                    Flexible(
                                                      child: Text(
                                                        group.name,
                                                        style: TextStyle(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          color: theme
                                                              .MprimaryText,
                                                          fontSize: 13,
                                                        ),
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    ),
                                                    8.width,
                                                    Container(
                                                      padding:
                                                          const EdgeInsets.symmetric(
                                                            horizontal: 6,
                                                            vertical: 2,
                                                          ),
                                                      decoration: BoxDecoration(
                                                        color:
                                                            theme.MstrokeColor,
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              10,
                                                            ),
                                                      ),
                                                      child: Text(
                                                        "${group.count} ${group.count == 1 ? 'note' : 'notes'}",
                                                        style: TextStyle(
                                                          fontSize: 10,
                                                          color: theme
                                                              .MsecondaryText,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Text(
                                                "Last: ${group.lastUpdated.split(', ')[0]}",
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  color: theme.MsecondaryText,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      if (isExpanded) ...[
                                        const Divider(height: 1),
                                        Container(
                                          padding: const EdgeInsets.all(12),
                                          color: theme.McardBackground,
                                          child: Column(
                                            children: group.notes.map((entry) {
                                              return Container(
                                                margin: const EdgeInsets.only(
                                                  bottom: 8,
                                                ),
                                                width: double.infinity,
                                                child: _buildNoteCard(
                                                  entry,
                                                  theme,
                                                ),
                                              );
                                            }).toList(),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                );
                              }),
                              if (filteredGroups.isEmpty && query.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 16,
                                  ),
                                  child: Text(
                                    "No employees match \"$query\"",
                                    style: TextStyle(
                                      color: theme.MsecondaryText,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ),
                            ],
                          )
                        : Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? Colors.amber.withOpacity(0.05)
                                  : Colors.amber.shade50,
                              border: Border.all(
                                color: isDark
                                    ? Colors.amber.withOpacity(0.2)
                                    : Colors.amber.shade200,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              rawEmployeeNotes,
                              style: TextStyle(
                                color: isDark
                                    ? Colors.amber.shade200
                                    : Colors.amber.shade900,
                                fontSize: 13,
                              ),
                            ),
                          ),
                  ),
                ],
              ),
            ),
            20.height,
          ],

          // ─── 6. Site Visit Notes Section ───────────────────────
          if (!job.isSiteVisit && hasSiteVisitNotes) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.purple.withOpacity(0.05)
                    : const Color(0xFFFAF5FF),
                border: Border.all(
                  color: isDark
                      ? Colors.purple.withOpacity(0.2)
                      : const Color(0xFFE9D5FF),
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.location_on_outlined,
                        color: Colors.purple,
                        size: 20,
                      ),
                      8.width,
                      Text(
                        "Site Visit Notes",
                        style: AppStyle.tx14W4001111.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: isDark
                              ? Colors.purple.shade200
                              : const Color(0xFF581C87),
                        ),
                      ),
                    ],
                  ),
                  12.height,
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? Colors.purple.withOpacity(0.08)
                          : Colors.white,
                      border: Border.all(
                        color: isDark
                            ? Colors.purple.withOpacity(0.12)
                            : const Color(0xFFF3E8FF),
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      rawSiteVisitNotes,
                      style: TextStyle(
                        color: isDark
                            ? Colors.purple.shade100
                            : const Color(0xFF6B21A8),
                        fontSize: 13,
                      ),
                    ),
                  ),
                  8.height,
                  Text(
                    "These notes were recorded during the site visit and are for reference only.",
                    style: TextStyle(
                      color: isDark
                          ? Colors.purple.shade300
                          : const Color(0xFF7E22CE),
                      fontSize: 11,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
              ),
            ),
            20.height,
          ],

          // ─── 7. Empty State (If no notes at all) ───────────────
          if (!hasEmployeeNotes && (!hasSiteVisitNotes || job.isSiteVisit))
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
              decoration: BoxDecoration(
                color: theme.McardBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.MstrokeColor),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.MprimaryBackground,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.people_outline,
                      color: theme.MsecondaryText,
                      size: 28,
                    ),
                  ),
                  12.height,
                  Text(
                    "No Field Notes",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: theme.MprimaryText,
                      fontSize: 14,
                    ),
                  ),
                  4.height,
                  Text(
                    "Employee notes and site visit notes recorded in the field will appear here.",
                    style: TextStyle(color: theme.MsecondaryText, fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
        ],
      );

      // MAIN RESPONSIVE RENDER
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        child: isWide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 7, child: leftColumn),
                  24.width,
                  Expanded(flex: 3, child: rightColumn),
                ],
              )
            : Column(children: [leftColumn, rightColumn]),
      );
    });
  }

  // Visual NoteCard widget helper matching react styling
  Widget _buildNoteCard(EmployeeNoteEntry entry, ThemeConfig theme) {
    final isDark = theme.isDarkMode;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.amber.withOpacity(0.06)
            : const Color(0xFFFEF3C7),
        border: Border.all(
          color: isDark
              ? Colors.amber.withOpacity(0.18)
              : const Color(0xFFFDE68A),
        ),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  entry.employeeName,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isDark
                        ? Colors.amber.shade200
                        : const Color(0xFF78350F),
                    fontSize: 12,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(
                entry.timestamp,
                style: TextStyle(
                  color: isDark
                      ? Colors.amber.shade300
                      : const Color(0xFFB45309),
                  fontSize: 10,
                ),
              ),
            ],
          ),
          8.height,
          Text(
            entry.body,
            style: TextStyle(
              color: isDark ? Colors.amber.shade100 : const Color(0xFF92400E),
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  // Custom widget card helper
  Widget _buildSectionCard({
    required ThemeConfig theme,
    required String title,
    required IconData icon,
    Widget? headerSuffix,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(icon, color: theme.MsecondaryText, size: 20),
                  8.width,
                  Text(
                    title,
                    style: AppStyle.tx14W4001111.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: theme.MprimaryText,
                    ),
                  ),
                ],
              ),
              if (headerSuffix != null) headerSuffix,
            ],
          ),
          16.height,
          child,
        ],
      ),
    );
  }
}
