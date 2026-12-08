import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/interactive_tour_controller.dart';
import 'package:day_done/controller/owner/job/job_details_controller.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/model/task_model.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/views/job/widget/dialogs/copy_quote_items_dialog.dart';
import 'package:day_done/widget/check_box.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

double? _lineVatRate(Map<String, dynamic> task) {
  final value = task['vatRate'] ?? task['vat'] ?? task['vat_rate'];
  if (value == null || (value is String && value.trim().isEmpty)) return null;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString());
}

class LineItemGroup {
  final String id;
  String name;

  LineItemGroup({required this.id, required this.name});

  factory LineItemGroup.fromMap(Map<String, dynamic> map) {
    return LineItemGroup(
      id: (map['id'] ?? '').toString(),
      name: (map['name'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() => {'id': id, 'name': name};
}

class InlineQuoteEditor extends StatefulWidget {
  final JobDetailsController controller;
  final bool isLocked;

  const InlineQuoteEditor({
    super.key,
    required this.controller,
    required this.isLocked,
  });

  @override
  State<InlineQuoteEditor> createState() => _InlineQuoteEditorState();
}

class _InlineQuoteEditorState extends State<InlineQuoteEditor> {
  late List<JobTask> _tasks;
  Timer? _debounce;
  // Guard: only auto-save after the USER has actually edited something.
  // Without this, initState fired saveLineItems on every screen open,
  // which recalculated VAT before tenantData loaded → wiped VAT to 0.
  bool _hasUserEdited = false;

  /// Ordered list of groups.
  final List<LineItemGroup> _groups = [];

  /// Which group IDs are currently collapsed.
  final Set<String> _collapsedGroups = {};

  /// Tracks tasks that should be initially expanded in the UI.
  final Set<JobTask> _expandedTasks = {};

  /// Constant key for ungrouped items.
  static const String _otherItemsKey = 'Other Items';

  Worker? _tourWorker;

  @override
  void dispose() {
    _debounce?.cancel();
    _tourWorker?.dispose();
    super.dispose();
  }

  void _checkAndShowTour() {
    if (Get.isRegistered<InteractiveTourController>() &&
        InteractiveTourController.to.isActive.value &&
        InteractiveTourController.to.currentStep.value ==
            InteractiveTourStep.addLineItem) {
      InteractiveTourController.to.showTutorial(
        context: context,
        targets: [
          InteractiveTourController.to.buildTarget(
            identify: "addLineItem",
            key: InteractiveTourController.to.addLineItemKey,
            title: "Line Item Details",
            description:
                "Enter a description for the service or product you're providing.",
          ),
          InteractiveTourController.to.buildTarget(
            identify: "addPrice",
            key: InteractiveTourController.to.addPriceKey,
            title: "Set the Price",
            description:
                "Specify the unit price. Once you're done editing, the tour will continue.",
          ),
        ],
        onFinish: () {
          InteractiveTourController.to.advanceTo(
            InteractiveTourStep.detailsTab,
          );
        },
      );
    }
  }

  static bool _parseBool(dynamic value, {bool defaultValue = false}) {
    if (value == null) return defaultValue;
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'true' || normalized == '1' || normalized == 'yes') {
        return true;
      }
      if (normalized == 'false' || normalized == '0' || normalized == 'no') {
        return false;
      }
    }
    return defaultValue;
  }

  static double _parseDouble(dynamic value, {double defaultValue = 0.0}) {
    if (value == null) return defaultValue;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim()) ?? defaultValue;
    return defaultValue;
  }

  JobTask _taskFromMap(Map<String, dynamic> map) {
    final groupStr = (map['groupId'] ?? '').toString().trim();
    return JobTask(
      id: map['id']?.toString(),
      name: (map['name'] ?? '').toString(),
      description: (map['description'] ?? '').toString(),
      category: (map['category'] ?? '').toString(),
      quantity: _parseDouble(map['quantity'], defaultValue: 1.0),
      price: _parseDouble(map['price']),
      completed: _parseBool(map['completed']),
      vatRate: _lineVatRate(map),
      isMandatory: _parseBool(map['isMandatory']),
      showLinePricing: _parseBool(map['showLinePricing']),
      groupId: groupStr.isEmpty ? null : groupStr,
      sourceTemplateId: (map['sourceTemplateId'] ?? '').toString().trim().isEmpty
          ? null
          : map['sourceTemplateId'].toString().trim(),
    );
  }

  @override
  void initState() {
    super.initState();
    widget.controller.ensureTaskTemplatesListening();
    widget.controller.ensureQuoteTemplatesListening();
    _rebuildGroups();

    final initialRaw = widget.controller.jobTasks.isNotEmpty
        ? widget.controller.jobTasks
        : (widget.controller.jobData.value?.effectiveTasks
                  .whereType<Map>()
                  .map((m) => Map<String, dynamic>.from(m))
                  .toList() ??
              []);

    final mapped = initialRaw.map(_taskFromMap).toList();
    final deduplicated = _deduplicateJobTasks(mapped);
    if (deduplicated.isEmpty && !widget.isLocked) {
      _tasks = [_createEmptyTask()];
    } else {
      _tasks = deduplicated;
    }

    if (Get.isRegistered<InteractiveTourController>()) {
      _tourWorker = ever(InteractiveTourController.to.currentStep, (step) {
        if (!mounted) return;
        if (step == InteractiveTourStep.addLineItem) {
          _checkAndShowTour();
        }
      });
    }

    // On init: only sync to tempTasks for local display — do NOT trigger Firestore write.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncTempTasksOnly();
      _checkAndShowTour();
    });
  }

  /// Syncs local tasks to tempTasks for display only. Does NOT write to Firestore.
  void _syncTempTasksOnly() {
    widget.controller.tempTasks.assignAll(
      _tasks.map((t) => t.toFirestore()).toList(),
    );
  }

  /// Called only when the user has actually changed a task field.
  /// Syncs tempTasks and schedules a debounced Firestore write.
  void _updateTempTasks() {
    _hasUserEdited = true;
    widget.controller.tempTasks.assignAll(
      _tasks.map((t) => t.toFirestore()).toList(),
    );

    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 1500), () {
      if (!mounted || !_hasUserEdited) return;
      final cleanTasks = _tasks.where((t) => t.name.trim().isNotEmpty).toList();
      final groupsList = _groups.map((g) => g.toMap()).toList();
      widget.controller.saveLineItems(
        cleanTasks,
        showSnackbar: false,
        lineItemGroups: groupsList,
      );
    });
  }

  List<JobTask> _deduplicateJobTasks(List<JobTask> tasks) {
    final List<JobTask> result = [];
    final Set<String> seenIds = {};

    for (var task in tasks) {
      final id = (task.id ?? '').trim();
      if (id.isNotEmpty && seenIds.contains(id)) {
        continue;
      }

      if (id.isNotEmpty) seenIds.add(id);
      result.add(task);
    }

    return result;
  }

  bool _areTasksMatchingLocal(
    List<Map<String, dynamic>> controllerTasks,
    List<JobTask> localTasks,
  ) {
    if (controllerTasks.isEmpty &&
        localTasks.length == 1 &&
        localTasks[0].name.trim().isEmpty &&
        localTasks[0].price == 0.0) {
      return true;
    }
    if (controllerTasks.length != localTasks.length) return false;
    for (int i = 0; i < controllerTasks.length; i++) {
      final cTask = controllerTasks[i];
      final lTask = localTasks[i];
      if ((cTask['name'] ?? '').toString().trim() != lTask.name.trim() ||
          (cTask['description'] ?? '').toString().trim() !=
              lTask.description.trim() ||
          (cTask['category'] ?? '').toString().trim() !=
              lTask.category.trim() ||
          (cTask['groupId'] ?? '').toString().trim() !=
              (lTask.groupId ?? '').trim()) {
        return false;
      }
    }
    return true;
  }

  bool _areGroupsEqual(List<dynamic> raw, List<LineItemGroup> local) {
    final validRaw = raw
        .where((g) => g is Map && (g['id'] ?? '').toString().trim().isNotEmpty)
        .toList();
    if (validRaw.length != local.length) return false;
    for (int i = 0; i < validRaw.length; i++) {
      final gMap = validRaw[i] as Map;
      if (gMap['id'].toString().trim() != local[i].id ||
          (gMap['name'] ?? '').toString() != local[i].name) {
        return false;
      }
    }
    return true;
  }

  @override
  void didUpdateWidget(covariant InlineQuoteEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    final rawGroups = widget.controller.jobData.value?.lineItemGroups ?? [];
    final groupsChanged = !_areGroupsEqual(rawGroups, _groups);
    final tasksDiffer = !_areTasksMatchingLocal(
      widget.controller.jobTasks,
      _tasks,
    );

    if ((tasksDiffer || groupsChanged) &&
        !_hasUserEdited &&
        !widget.controller.isSavingTasks.value) {
      final mapped = widget.controller.jobTasks.map(_taskFromMap).toList();

      _rebuildGroups();
      final deduplicated = _deduplicateJobTasks(mapped);
      if (deduplicated.isEmpty && !widget.isLocked) {
        _tasks = [_createEmptyTask()];
      } else {
        _tasks = deduplicated;
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _syncTempTasksOnly();
      });
    }
  }

  /// Rebuild the _groups list from `lineItemGroups` on the job (source of truth).
  void _rebuildGroups() {
    _groups.clear();
    final rawGroups = widget.controller.jobData.value?.lineItemGroups ?? [];
    for (final g in rawGroups) {
      if (g is Map) {
        final id = (g['id'] ?? '').toString().trim();
        final name = (g['name'] ?? '').toString();
        if (id.isNotEmpty && !_groups.any((item) => item.id == id)) {
          _groups.add(LineItemGroup(id: id, name: name));
        }
      }
    }
  }

  JobTask _createEmptyTask({String? groupId}) {
    final vatMeta = widget.controller.getJobVatMeta();
    final defaultRate = vatMeta['defaultRate'] is num
        ? (vatMeta['defaultRate'] as num).toDouble()
        : 0.0;
    return JobTask(
      name: '',
      description: '',
      category: '',
      quantity: 1.0,
      price: 0.0,
      vatRate: defaultRate,
      isMandatory: false,
      showLinePricing: true,
      groupId: groupId,
    );
  }

  void _addNewTask({String? groupId}) {
    final newTask = _createEmptyTask(groupId: groupId);
    setState(() {
      _tasks.add(newTask);
      _expandedTasks.add(newTask);
    });
    _updateTempTasks();
  }

  void _removeTask(int index) {
    if (index < 0 || index >= _tasks.length) return;
    setState(() {
      final removed = _tasks.removeAt(index);
      _expandedTasks.remove(removed);
    });
    _updateTempTasks();
  }

  void _addGroup() {
    int nextNum = _groups.length + 1;
    final existingNumbers = _groups.map((g) {
      final match = RegExp(
        r'^Group\s*(\d+)$',
        caseSensitive: false,
      ).firstMatch(g.name.trim());
      return match != null ? int.tryParse(match.group(1)!) ?? 0 : 0;
    }).toSet();
    while (existingNumbers.contains(nextNum)) {
      nextNum++;
    }
    final newName = 'Group $nextNum';
    final newId = FirebaseFirestore.instance.collection('jobs').doc().id;

    setState(() {
      _groups.add(LineItemGroup(id: newId, name: newName));
      // If there is only one empty placeholder task with no group, assign it to this first group
      if (_tasks.length == 1 &&
          _tasks[0].name.trim().isEmpty &&
          _tasks[0].groupId == null) {
        _tasks[0].groupId = newId;
      }
    });
    _updateTempTasks();
  }

  void _removeGroup(String groupId) {
    setState(() {
      // Detach items from this group to "Other Items" (null groupId)
      for (final t in _tasks) {
        if (t.groupId == groupId) {
          t.groupId = null;
        }
      }
      _groups.removeWhere((g) => g.id == groupId);
      _collapsedGroups.remove(groupId);
    });
    _updateTempTasks();
  }

  void _renameGroup(String groupId, String newName) {
    setState(() {
      final grp = _groups.firstWhereOrNull((g) => g.id == groupId);
      if (grp != null) {
        grp.name = newName.trim();
      }
    });
    _updateTempTasks();
  }

  void _showTemplatePicker(BuildContext context, ThemeConfig theme) {
    final isSiteVisit = widget.controller.jobData.value?.isSiteVisit == true;
    final pickerPrimary = isSiteVisit ? const Color(0xFF9333EA) : primary;
    String searchQuery = '';
    String selectedCategory = 'All Categories';
    final Set<String> selectedTemplateIds = {};

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return Obx(() {
            final templates = widget.controller.taskTemplates;

            bool hasUncategorized = false;
            final Set<String> uniqueCategories = {};
            for (var t in templates) {
              final cat = (t['category'] ?? '').toString().trim();
              if (cat.isEmpty) {
                hasUncategorized = true;
              } else {
                uniqueCategories.add(cat);
              }
            }
            final sortedCategories = uniqueCategories.toList()
              ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
            final categories = [
              'All Categories',
              ...sortedCategories,
              if (hasUncategorized) 'Uncategorized',
            ];

            if (!categories.contains(selectedCategory)) {
              selectedCategory = 'All Categories';
            }

            final q = searchQuery.trim().toLowerCase();
            final filtered = templates.where((t) {
              final name = (t['name'] ?? '').toString().toLowerCase();
              final desc = (t['description'] ?? '').toString().toLowerCase();
              final cat = (t['category'] ?? '').toString().trim();

              final matchesSearch =
                  q.isEmpty || name.contains(q) || desc.contains(q);
              final bool matchesCat;
              if (selectedCategory == 'All Categories') {
                matchesCat = true;
              } else if (selectedCategory == 'Uncategorized') {
                matchesCat = cat.isEmpty;
              } else {
                matchesCat =
                    cat.toLowerCase() == selectedCategory.toLowerCase();
              }
              return matchesSearch && matchesCat;
            }).toList();

            return Dialog(
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 40,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              backgroundColor: theme.McardBackground,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 12, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Select Line Item Templates',
                                style: AppStyle.tx16W500White.copyWith(
                                  color: theme.MprimaryText,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              4.height,
                              Text(
                                selectedTemplateIds.isEmpty
                                    ? 'Choose pre-built line items to add to your job'
                                    : '${selectedTemplateIds.length} template${selectedTemplateIds.length == 1 ? '' : 's'} selected',
                                style: AppStyle.tx14W4001111.copyWith(
                                  color: theme.MsecondaryText,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: Icon(Icons.close, color: theme.MsecondaryText),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: TextField(
                      onChanged: (v) => setDialogState(() => searchQuery = v),
                      style: AppStyle.tx14W4001111.copyWith(
                        color: theme.MprimaryText,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search templates by name or description...',
                        hintStyle: AppStyle.tx14W4001111.copyWith(
                          color: theme.MsecondaryText,
                          fontSize: 13,
                        ),
                        prefixIcon: Icon(
                          Icons.search,
                          color: theme.MsecondaryText,
                          size: 20,
                        ),
                        filled: true,
                        fillColor: theme.McardBackground,
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: theme.MstrokeColor),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: pickerPrimary,
                            width: 1.5,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Icon(
                          Icons.local_offer_outlined,
                          color: theme.MsecondaryText,
                          size: 18,
                        ),
                        8.width,
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey(selectedCategory),
                            initialValue: selectedCategory,
                            isExpanded: true,
                            decoration: InputDecoration(
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                  color: theme.MstrokeColor,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                  color: theme.MstrokeColor,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide: BorderSide(
                                  color: pickerPrimary,
                                  width: 1.5,
                                ),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                            ),
                            items: categories
                                .map(
                                  (c) => DropdownMenuItem(
                                    value: c,
                                    child: Text(
                                      c,
                                      style: AppStyle.tx14W4001111.copyWith(
                                        color: theme.MprimaryText,
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) => setDialogState(
                              () => selectedCategory = v ?? 'All Categories',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                    child: RichText(
                      text: TextSpan(
                        style: AppStyle.tx14W4001111.copyWith(
                          color: theme.MsecondaryText,
                          fontSize: 12,
                        ),
                        children: [
                          const TextSpan(text: 'Total: '),
                          TextSpan(
                            text: '${templates.length}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const TextSpan(text: '   Showing: '),
                          TextSpan(
                            text: '${filtered.length}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 300),
                    child:
                        widget.controller.isLoading.value && templates.isEmpty
                        ? const Center(child: CircularProgressIndicator())
                        : filtered.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(24),
                              child: Text(
                                'No templates found.',
                                style: AppStyle.tx14W4001111.copyWith(
                                  color: theme.MsecondaryText,
                                ),
                              ),
                            ),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            itemCount: filtered.length,
                            separatorBuilder: (_, __) =>
                                const SizedBox(height: 6),
                            itemBuilder: (_, i) {
                              final t = filtered[i];
                              final tid = (t['id'] ?? i.toString()).toString();
                              final tname = (t['name'] ?? '').toString().trim();
                              final isSelected = selectedTemplateIds.contains(
                                tid,
                              );
                              final rawPrice = t['price'];
                              final double? parsedPrice = rawPrice is num
                                  ? rawPrice.toDouble()
                                  : (rawPrice is String &&
                                          rawPrice.trim().isNotEmpty)
                                      ? double.tryParse(rawPrice.trim())
                                      : null;
                              final cat =
                                  (t['category'] ?? '').toString().trim();
                              final desc =
                                  (t['description'] ?? '').toString().trim();

                              return GestureDetector(
                                onTap: () => setDialogState(() {
                                  if (isSelected) {
                                    selectedTemplateIds.remove(tid);
                                  } else {
                                    selectedTemplateIds.add(tid);
                                  }
                                }),
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? pickerPrimary.withValues(alpha: 0.05)
                                        : theme.McardBackground,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(
                                      color: isSelected
                                          ? pickerPrimary
                                          : theme.MstrokeColor,
                                      width: isSelected ? 1.5 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    tname,
                                                    style: AppStyle.tx14W4001111
                                                        .copyWith(
                                                          color: theme
                                                              .MprimaryText,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                  ),
                                                ),
                                                if (parsedPrice != null)
                                                  Container(
                                                    margin:
                                                        const EdgeInsets.only(
                                                          left: 8,
                                                        ),
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 8,
                                                          vertical: 2,
                                                        ),
                                                    decoration: BoxDecoration(
                                                      color: const Color(
                                                        0xFFDCFCE7,
                                                      ),
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                            6,
                                                          ),
                                                    ),
                                                    child: Text(
                                                      '£${parsedPrice.toStringAsFixed(2)}',
                                                      style: const TextStyle(
                                                        color: Color(
                                                          0xFF16A34A,
                                                        ),
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                            if (desc.isNotEmpty) ...[
                                              4.height,
                                              Text(
                                                desc,
                                                style: AppStyle.tx14W4001111
                                                    .copyWith(
                                                      color:
                                                          theme.MsecondaryText,
                                                      fontSize: 12,
                                                    ),
                                                maxLines: 3,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ],
                                            if (cat.isNotEmpty) ...[
                                              6.height,
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 3,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: theme
                                                      .MsecondaryBackground,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                        6,
                                                      ),
                                                ),
                                                child: Text(
                                                  cat,
                                                  style: AppStyle
                                                      .tx14W4001111
                                                      .copyWith(
                                                        fontSize: 11,
                                                        color: theme
                                                            .MsecondaryText,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      8.width,
                                      if (isSelected)
                                        Icon(
                                          Icons.check_circle,
                                          color: pickerPrimary,
                                          size: 22,
                                        )
                                      else
                                        Icon(
                                          Icons.circle_outlined,
                                          color: Colors.grey.shade300,
                                          size: 22,
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              side: BorderSide(color: theme.MstrokeColor),
                            ),
                            child: Text(
                              'Cancel',
                              style: AppStyle.tx14W4001111.copyWith(
                                color: theme.MprimaryText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        16.width,
                        Expanded(
                          child: ElevatedButton(
                            onPressed: selectedTemplateIds.isEmpty
                                ? null
                                : () {
                                    final defaultRate =
                                        (widget.controller
                                                        .getJobVatMeta()['defaultRate']
                                                    as num? ??
                                                0.0)
                                            .toDouble();

                                    final List<JobTask> newTasks = [];
                                    for (final id in selectedTemplateIds) {
                                      final selected = templates.firstWhere(
                                        (t) => (t['id'] ?? '').toString() == id,
                                        orElse: () => {},
                                      );
                                      if (selected.isEmpty) continue;
                                      final rawP = selected['price'];
                                      final double p = rawP is num
                                          ? rawP.toDouble()
                                          : (rawP is String &&
                                                  rawP.trim().isNotEmpty)
                                              ? (double.tryParse(rawP.trim()) ??
                                                  0.0)
                                              : 0.0;
                                      newTasks.add(
                                        JobTask(
                                          name: (selected['name'] ?? '')
                                              .toString()
                                              .trim(),
                                          description:
                                              (selected['description'] ?? '')
                                                  .toString()
                                                  .trim(),
                                          category: (selected['category'] ?? '')
                                              .toString()
                                              .trim(),
                                          price: p,
                                          quantity: 1.0,
                                          completed: false,
                                          isMandatory: false,
                                          showLinePricing: true,
                                          vatRate: defaultRate,
                                          sourceTemplateId: id,
                                        ),
                                      );
                                    }

                                    if (newTasks.isNotEmpty) {
                                      setState(() {
                                        final bool isUntouched =
                                            _tasks.isEmpty ||
                                            _tasks.every(
                                              (t) =>
                                                  t.name.trim().isEmpty &&
                                                  t.description
                                                      .trim()
                                                      .isEmpty &&
                                                  (t.price == 0.0 ||
                                                      t.price.isNaN) &&
                                                  (t.quantity == 1.0 ||
                                                      t.quantity == 0.0),
                                            );

                                        if (isUntouched) {
                                          final String? firstGroupId =
                                              _tasks.isNotEmpty
                                                  ? _tasks.first.groupId
                                                  : null;
                                          if (firstGroupId != null) {
                                            for (var nt in newTasks) {
                                              nt.groupId = firstGroupId;
                                            }
                                          }
                                          _tasks.clear();
                                        }

                                        _tasks.addAll(newTasks);
                                        _expandedTasks.addAll(newTasks);
                                      });
                                      _updateTempTasks();
                                    }

                                    Navigator.of(ctx).pop();
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF2563EB),
                              disabledBackgroundColor:
                                  const Color(0xFFF3F4F6),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              elevation: 0,
                            ),
                            child: Text(
                              selectedTemplateIds.isEmpty
                                  ? 'Add Templates'
                                  : 'Add ${selectedTemplateIds.length} Template${selectedTemplateIds.length == 1 ? '' : 's'}',
                              style: AppStyle.tx14W4001111.copyWith(
                                color: selectedTemplateIds.isEmpty
                                    ? const Color(0xFF9CA3AF)
                                    : Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          });
        },
      ),
    );
  }

  void _showQuoteTemplatePicker(BuildContext context, ThemeConfig theme) {
    widget.controller.ensureQuoteTemplatesListening();
    final isSiteVisit = widget.controller.jobData.value?.isSiteVisit == true;
    final pickerPrimary =
        isSiteVisit ? const Color(0xFF9333EA) : const Color(0xFF2563EB);
    String searchQuery = '';
    String? selectedTemplateId;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return Obx(() {
            final templates = widget.controller.quoteTemplates;
            final q = searchQuery.trim().toLowerCase();

            final filtered = templates.where((t) {
              final name =
                  (t['name'] ?? t['title'] ?? '').toString().toLowerCase();
              final desc = (t['description'] ?? '').toString().toLowerCase();
              return q.isEmpty || name.contains(q) || desc.contains(q);
            }).toList();

            return Dialog(
              insetPadding: const EdgeInsets.symmetric(
                horizontal: 20,
                vertical: 40,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              backgroundColor: theme.McardBackground,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 12, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Use Quote Template',
                                style: AppStyle.tx16W500White.copyWith(
                                  color: theme.MprimaryText,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              4.height,
                              Text(
                                'Choose a saved group of line items to populate this quotation',
                                style: AppStyle.tx14W4001111.copyWith(
                                  color: theme.MsecondaryText,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: Icon(Icons.close, color: theme.MsecondaryText),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: TextField(
                      onChanged: (v) => setDialogState(() => searchQuery = v),
                      style: AppStyle.tx14W4001111.copyWith(
                        color: theme.MprimaryText,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search templates by name or description...',
                        hintStyle: AppStyle.tx14W4001111.copyWith(
                          color: theme.MsecondaryText,
                          fontSize: 13,
                        ),
                        prefixIcon: Icon(
                          Icons.search,
                          color: theme.MsecondaryText,
                          size: 20,
                        ),
                        filled: true,
                        fillColor: theme.McardBackground,
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: theme.MstrokeColor),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(
                            color: pickerPrimary,
                            width: 1.5,
                          ),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: RichText(
                      text: TextSpan(
                        style: AppStyle.tx14W4001111.copyWith(
                          color: theme.MsecondaryText,
                          fontSize: 12,
                        ),
                        children: [
                          const TextSpan(text: 'Total: '),
                          TextSpan(
                            text: '${templates.length}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          const TextSpan(text: '   Showing: '),
                          TextSpan(
                            text: '${filtered.length}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxHeight: 320),
                    child: widget.controller.isLoading.value && templates.isEmpty
                        ? const Center(child: CircularProgressIndicator())
                        : filtered.isEmpty
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(24),
                                  child: Text(
                                    'No quote templates found.',
                                    style: AppStyle.tx14W4001111.copyWith(
                                      color: theme.MsecondaryText,
                                    ),
                                  ),
                                ),
                              )
                            : ListView.separated(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 4,
                                ),
                                shrinkWrap: true,
                                itemCount: filtered.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 10),
                                itemBuilder: (_, i) {
                                  final t = filtered[i];
                                  final tid =
                                      (t['id'] ?? i.toString()).toString();
                                  final tname =
                                      (t['name'] ?? t['title'] ?? '')
                                          .toString()
                                          .trim();
                                  final desc =
                                      (t['description'] ?? '')
                                          .toString()
                                          .trim();
                                  final isSelected = selectedTemplateId == tid;

                                  final rawTasks =
                                      (t['lineItems'] ?? t['tasks'] ?? [])
                                          as List;
                                  final rawGroups =
                                      (t['lineItemGroups'] ?? t['groups'] ?? [])
                                          as List;

                                  final int lineItemCount = rawTasks.length;
                                  final int groupCount = rawGroups.length;

                                  final int packagesCount =
                                      (t['packagesCount'] as num?)?.toInt() ??
                                      rawTasks
                                          .where(
                                            (tk) =>
                                                tk is Map &&
                                                (tk['isPackage'] == true ||
                                                    tk['packageType'] != null),
                                          )
                                          .length;
                                  final int requiredCount =
                                      (t['requiredCount'] as num?)?.toInt() ??
                                      rawTasks
                                          .where(
                                            (tk) =>
                                                tk is Map &&
                                                tk['isRequired'] == true,
                                          )
                                          .length;
                                  final int mandatoryCount =
                                      (t['mandatoryCount'] as num?)?.toInt() ??
                                      rawTasks
                                          .where(
                                            (tk) =>
                                                tk is Map &&
                                                tk['isMandatory'] == true,
                                          )
                                          .length;

                                  return GestureDetector(
                                    onTap: () => setDialogState(() {
                                      selectedTemplateId =
                                          isSelected ? null : tid;
                                    }),
                                    child: Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? pickerPrimary.withValues(
                                                alpha: 0.05,
                                              )
                                            : theme.McardBackground,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                          color: isSelected
                                              ? pickerPrimary
                                              : theme.MstrokeColor,
                                          width: isSelected ? 1.5 : 1,
                                        ),
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Row(
                                                  children: [
                                                    Flexible(
                                                      child: Text(
                                                        tname,
                                                        style: AppStyle
                                                            .tx14W4001111
                                                            .copyWith(
                                                              color: theme
                                                                  .MprimaryText,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                              fontSize: 14,
                                                            ),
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
                                                        color: const Color(
                                                          0xFFF3F4F6,
                                                        ),
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              4,
                                                            ),
                                                      ),
                                                      child: Text(
                                                        '$lineItemCount line items',
                                                        style: const TextStyle(
                                                          fontSize: 10,
                                                          color: Color(
                                                            0xFF4B5563,
                                                          ),
                                                          fontWeight:
                                                            FontWeight.w500,
                                                        ),
                                                      ),
                                                    ),
                                                    if (groupCount > 0) ...[
                                                      6.width,
                                                      Container(
                                                        padding:
                                                            const EdgeInsets.symmetric(
                                                              horizontal: 6,
                                                              vertical: 2,
                                                            ),
                                                        decoration: BoxDecoration(
                                                          color: const Color(
                                                            0xFFF3F4F6,
                                                          ),
                                                          borderRadius:
                                                              BorderRadius.circular(
                                                                4,
                                                              ),
                                                        ),
                                                        child: Text(
                                                          '$groupCount groups',
                                                          style: const TextStyle(
                                                            fontSize: 10,
                                                            color: Color(
                                                              0xFF4B5563,
                                                            ),
                                                            fontWeight:
                                                              FontWeight.w500,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                                if (desc.isNotEmpty) ...[
                                                  6.height,
                                                  Text(
                                                    desc,
                                                    style: AppStyle
                                                        .tx14W4001111
                                                        .copyWith(
                                                          color: theme
                                                              .MsecondaryText,
                                                          fontSize: 12,
                                                        ),
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ],
                                                if (packagesCount > 0 ||
                                                    mandatoryCount > 0) ...[
                                                  8.height,
                                                  Wrap(
                                                    spacing: 6,
                                                    runSpacing: 4,
                                                    children: [
                                                      if (packagesCount > 0)
                                                        Container(
                                                          padding:
                                                              const EdgeInsets.symmetric(
                                                                horizontal: 8,
                                                                vertical: 3,
                                                              ),
                                                          decoration:
                                                              BoxDecoration(
                                                                color:
                                                                    const Color(
                                                                      0xFFF3E8FF,
                                                                    ),
                                                                borderRadius:
                                                                    BorderRadius.circular(
                                                                      4,
                                                                    ),
                                                              ),
                                                          child: Text(
                                                            requiredCount > 0
                                                                ? '$packagesCount packages · $requiredCount required'
                                                                : '$packagesCount packages',
                                                            style:
                                                                const TextStyle(
                                                                  fontSize: 11,
                                                                  color: Color(
                                                                    0xFF9333EA,
                                                                  ),
                                                                  fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                                ),
                                                          ),
                                                        ),
                                                      if (mandatoryCount > 0)
                                                        Container(
                                                          padding:
                                                              const EdgeInsets.symmetric(
                                                                horizontal: 8,
                                                                vertical: 3,
                                                              ),
                                                          decoration:
                                                              BoxDecoration(
                                                                color:
                                                                    const Color(
                                                                      0xFFFEF3C7,
                                                                    ),
                                                                borderRadius:
                                                                    BorderRadius.circular(
                                                                      4,
                                                                    ),
                                                              ),
                                                          child: Text(
                                                            '$mandatoryCount mandatory',
                                                            style:
                                                                const TextStyle(
                                                                  fontSize: 11,
                                                                  color: Color(
                                                                    0xFFD97706,
                                                                  ),
                                                                  fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                                ),
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                          12.width,
                                          Padding(
                                            padding: const EdgeInsets.only(
                                              top: 2,
                                            ),
                                            child: Icon(
                                              isSelected
                                                  ? Icons.check_circle
                                                  : Icons.circle_outlined,
                                              color: isSelected
                                                  ? pickerPrimary
                                                  : Colors.grey.shade400,
                                              size: 22,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
                              ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(ctx).pop(),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              side: BorderSide(color: theme.MstrokeColor),
                            ),
                            child: Text(
                              'Cancel',
                              style: AppStyle.tx14W4001111.copyWith(
                                color: theme.MprimaryText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        16.width,
                        Expanded(
                          child: ElevatedButton(
                            onPressed: selectedTemplateId == null
                                ? null
                                : () {
                                    final selected = templates.firstWhere(
                                      (t) =>
                                          (t['id'] ?? '').toString() ==
                                          selectedTemplateId,
                                      orElse: () => {},
                                    );
                                    Navigator.of(ctx).pop();
                                    if (selected.isNotEmpty) {
                                      _applyQuoteTemplate(selected);
                                    }
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: pickerPrimary,
                              disabledBackgroundColor: const Color(0xFFF3F4F6),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              elevation: 0,
                            ),
                            child: Text(
                              'Apply Template',
                              style: AppStyle.tx14W4001111.copyWith(
                                color: selectedTemplateId == null
                                    ? const Color(0xFF9CA3AF)
                                    : Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          });
        },
      ),
    );
  }

  void _applyQuoteTemplate(Map<String, dynamic> template) {
    final rawTasks =
        (template['lineItems'] ?? template['tasks'] ?? []) as List;
    final rawGroups =
        (template['lineItemGroups'] ?? template['groups'] ?? []) as List;
    final templateName =
        (template['name'] ?? template['title'] ?? 'Template').toString();

    final defaultRate =
        (widget.controller.getJobVatMeta()['defaultRate'] as num? ?? 0.0)
            .toDouble();

    final List<JobTask> templateTasks = [];
    for (int i = 0; i < rawTasks.length; i++) {
      final item = rawTasks[i];
      if (item is! Map) continue;
      final rawP = item['price'];
      final double p = rawP is num
          ? rawP.toDouble()
          : (rawP is String && rawP.trim().isNotEmpty)
              ? (double.tryParse(rawP.trim()) ?? 0.0)
              : 0.0;
      final rawQ = item['quantity'];
      final double q = rawQ is num
          ? rawQ.toDouble()
          : (rawQ is String && rawQ.trim().isNotEmpty)
              ? (double.tryParse(rawQ.trim()) ?? 1.0)
              : 1.0;

      templateTasks.add(
        JobTask(
          id: DateTime.now().millisecondsSinceEpoch.toString() + i.toString(),
          name: (item['name'] ?? '').toString().trim(),
          description: (item['description'] ?? '').toString().trim(),
          category: (item['category'] ?? '').toString().trim(),
          price: p,
          quantity: q,
          completed: false,
          isMandatory: item['isMandatory'] == true,
          showLinePricing: item['showLinePricing'] != false,
          vatRate: item['vatRate'] is num
              ? (item['vatRate'] as num).toDouble()
              : defaultRate,
          groupId: item['groupId']?.toString(),
          sourceTemplateId: item['sourceTemplateId']?.toString() ??
              (template['id'] ?? '').toString(),
        ),
      );
    }

    final List<LineItemGroup> templateGroups = [];
    for (var g in rawGroups) {
      if (g is Map) {
        templateGroups.add(LineItemGroup.fromMap(Map<String, dynamic>.from(g)));
      }
    }

    final bool isUntouched = _tasks.isEmpty ||
        _tasks.every(
          (t) =>
              t.name.trim().isEmpty &&
              t.description.trim().isEmpty &&
              (t.price == 0.0 || t.price.isNaN) &&
              (t.quantity == 1.0 || t.quantity == 0.0),
        );

    if (isUntouched) {
      setState(() {
        _tasks.clear();
        _groups.clear();
        _groups.addAll(templateGroups);
        _tasks.addAll(templateTasks);
        _expandedTasks.addAll(templateTasks);
      });
      _updateTempTasks();
      AppSnackbar().show(
        title: 'Success',
        message: 'Applied quote template: $templateName',
        type: SnackType.success,
      );
    } else {
      Get.dialog(
        AlertDialog(
          title: const Text('Apply Quote Template'),
          content: Text(
            'This quote template has ${templateTasks.length} line items. Do you want to replace existing line items or append to them?',
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Get.back();
                setState(() {
                  final existingGroupIds = _groups.map((g) => g.id).toSet();
                  for (var tg in templateGroups) {
                    if (!existingGroupIds.contains(tg.id)) {
                      _groups.add(tg);
                    }
                  }
                  _tasks.addAll(templateTasks);
                  _expandedTasks.addAll(templateTasks);
                });
                _updateTempTasks();
                AppSnackbar().show(
                  title: 'Success',
                  message: 'Appended quote template: $templateName',
                  type: SnackType.success,
                );
              },
              child: const Text('Append'),
            ),
            ElevatedButton(
              onPressed: () {
                Get.back();
                setState(() {
                  _tasks.clear();
                  _groups.clear();
                  _groups.addAll(templateGroups);
                  _tasks.addAll(templateTasks);
                  _expandedTasks.addAll(templateTasks);
                });
                _updateTempTasks();
                AppSnackbar().show(
                  title: 'Success',
                  message: 'Replaced with quote template: $templateName',
                  type: SnackType.success,
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF2563EB),
                foregroundColor: Colors.white,
              ),
              child: const Text('Replace'),
            ),
          ],
        ),
      );
    }
  }

  Widget _buildUseTemplateButton(
    BuildContext context,
    ThemeConfig theme,
    Color primaryColor, {
    bool isFooter = false,
  }) {
    if (widget.isLocked) return const SizedBox.shrink();

    return PopupMenuButton<String>(
      color: theme.McardBackground,
      elevation: 8,
      offset: const Offset(0, 36),
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.MstrokeColor),
      ),
      onSelected: (value) {
        if (value == 'line_item_template') {
          _showTemplatePicker(context, theme);
        } else if (value == 'quote_template') {
          _showQuoteTemplatePicker(context, theme);
        }
      },
      itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
        PopupMenuItem<String>(
          value: 'line_item_template',
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  Icons.description_outlined,
                  size: 16,
                  color: Color(0xFF16A34A),
                ),
              ),
              10.width,
              Text(
                'Line Item Template',
                style: AppStyle.tx14W4001111.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: theme.MprimaryText,
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(height: 1),
        PopupMenuItem<String>(
          value: 'quote_template',
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF3E8FF),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Icon(
                  Icons.view_quilt_outlined,
                  size: 16,
                  color: Color(0xFF9333EA),
                ),
              ),
              10.width,
              Text(
                'Quote Template',
                style: AppStyle.tx14W4001111.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: theme.MprimaryText,
                ),
              ),
            ],
          ),
        ),
      ],
      child: isFooter
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.space_dashboard_outlined,
                  size: 15,
                  color: primaryColor,
                ),
                6.width,
                Text(
                  'Add from template',
                  style: TextStyle(
                    fontSize: 12,
                    color: primaryColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                2.width,
                Icon(
                  Icons.keyboard_arrow_down,
                  size: 15,
                  color: primaryColor,
                ),
              ],
            )
          : Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 6,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFF2563EB),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.space_dashboard_outlined,
                    size: 14,
                    color: Colors.white,
                  ),
                  6.width,
                  const Text(
                    'Use Template',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  4.width,
                  const Icon(
                    Icons.keyboard_arrow_down,
                    size: 16,
                    color: Colors.white,
                  ),
                ],
              ),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final isSiteVisit = widget.controller.jobData.value?.isSiteVisit == true;
    final quotePrimaryColor = isSiteVisit ? const Color(0xFF9333EA) : primary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.description_outlined,
                    size: 18,
                    color: theme.MprimaryText,
                  ),
                  8.width,
                  Text(
                    'Line Items',
                    style: AppStyle.tx14W4001111.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: theme.MprimaryText,
                    ),
                  ),
                ],
              ),
              if (widget.isLocked)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.lock_outline,
                        size: 14,
                        color: Colors.orange.shade700,
                      ),
                      4.width,
                      Text(
                        'Locked (Scheduled)',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.orange.shade700,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildUseTemplateButton(context, theme, quotePrimaryColor),
                    8.width,
                    PopupMenuButton<String>(
                      color: theme.McardBackground,
                      elevation: 8,
                      offset: const Offset(0, 36),
                      position: PopupMenuPosition.under,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: theme.MstrokeColor),
                      ),
                      onSelected: (value) {
                        if (value == 'manage_line_item_templates') {
                          Get.toNamed(Routes.manageTaskTemplates);
                        } else if (value == 'manage_quote_templates') {
                          Get.toNamed(Routes.manageQuoteTemplates);
                        } else if (value == 'mandatory') {
                          bool allMandatory = _tasks.every(
                            (t) => t.isMandatory,
                          );
                          setState(() {
                            for (var t in _tasks) {
                              t.isMandatory = !allMandatory;
                            }
                          });
                        } else if (value == 'pricing') {
                          bool allPricing = _tasks.every(
                            (t) => t.showLinePricing,
                          );
                          setState(() {
                            for (var t in _tasks) {
                              t.showLinePricing = !allPricing;
                            }
                          });
                        } else if (value == 'copy') {
                          int lineItemsFound = _tasks
                              .where((t) => t.name.trim().isNotEmpty)
                              .length;
                          int willBeCopied = lineItemsFound;
                          if (willBeCopied > 0) {
                            final currentTodos =
                                (widget.controller.jobData.value?.todos ?? [])
                                    .map(
                                      (t) =>
                                          Map<String, dynamic>.from(t as Map),
                                    )
                                    .toList();
                            showCopyQuoteItemsDialog(
                              context: context,
                              lineItemsFound: lineItemsFound,
                              willBeCopied: willBeCopied,
                              existingTodosCount: currentTodos.length,
                              onConfirm: (bool replace) {
                                int copied = 0;
                                List<Map<String, dynamic>> newTodos = [];
                                for (var t in _tasks) {
                                  final name = t.name.trim();
                                  final description = t.description.trim();
                                  if (name.isNotEmpty) {
                                    final text = description.isNotEmpty
                                        ? '$name - $description'
                                        : name;
                                    newTodos.add({
                                      'id':
                                          DateTime.now().millisecondsSinceEpoch
                                              .toString() +
                                          copied.toString(),
                                      'title': text,
                                      'notes': '',
                                      'priority': 'medium',
                                      'completed': false,
                                      'createdAt': DateTime.now()
                                          .toIso8601String(),
                                    });
                                    copied++;
                                  }
                                }
                                if (copied > 0) {
                                  List<Map<String, dynamic>> finalTodos =
                                      replace
                                      ? newTodos
                                      : [...currentTodos, ...newTodos];
                                  widget.controller.updateTodos(finalTodos);
                                  Get.snackbar(
                                    'Success',
                                    '$copied line item(s) copied to To-Dos',
                                    snackPosition: SnackPosition.BOTTOM,
                                    backgroundColor: Colors.green.withValues(
                                      alpha: 0.1,
                                    ),
                                    colorText: Colors.green,
                                  );
                                }
                              },
                            );
                          }
                        }
                      },
                      itemBuilder: (BuildContext context) =>
                          <PopupMenuEntry<String>>[
                            PopupMenuItem<String>(
                              value: 'manage_line_item_templates',
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.description_outlined,
                                    size: 15,
                                    color: Color(0xFF16A34A),
                                  ),
                                  8.width,
                                  Text(
                                    'Manage Line Item Templates',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.MprimaryText,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuItem<String>(
                              value: 'manage_quote_templates',
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.view_quilt_outlined,
                                    size: 15,
                                    color: Color(0xFF9333EA),
                                  ),
                                  8.width,
                                  Text(
                                    'Manage Quote Templates',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.MprimaryText,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const PopupMenuDivider(),
                            PopupMenuItem<String>(
                              value: 'mandatory',
                              child: Row(
                                children: [
                                  Icon(
                                    _tasks.isNotEmpty &&
                                            _tasks.every((t) => t.isMandatory)
                                        ? Icons.check_box
                                        : Icons.check_box_outline_blank,
                                    size: 15,
                                    color: primary,
                                  ),
                                  8.width,
                                  Text(
                                    'All Line Items Mandatory',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            PopupMenuItem<String>(
                              value: 'pricing',
                              child: Row(
                                children: [
                                  Icon(
                                    _tasks.isNotEmpty &&
                                            _tasks.every(
                                              (t) => t.showLinePricing,
                                            )
                                        ? Icons.visibility
                                        : Icons.visibility_off_outlined,
                                    size: 15,
                                    color: primary,
                                  ),
                                  8.width,
                                  Text(
                                    'Show Pricing For All Line Items',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const PopupMenuDivider(),
                            PopupMenuItem<String>(
                              value: 'copy',
                              enabled: _tasks.any(
                                (t) => t.name.trim().isNotEmpty,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.copy_rounded,
                                    size: 15,
                                    color:
                                        _tasks.any(
                                          (t) => t.name.trim().isNotEmpty,
                                        )
                                        ? quotePrimaryColor
                                        : Colors.grey,
                                  ),
                                  8.width,
                                  Text(
                                    'Copy Line Items → To-Dos',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color:
                                          _tasks.any(
                                            (t) => t.name.trim().isNotEmpty,
                                          )
                                          ? quotePrimaryColor
                                          : Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: theme.MsecondaryBackground,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: theme.MstrokeColor),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              "Actions",
                              style: TextStyle(
                                fontSize: 11,
                                color: theme.MprimaryText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            4.width,
                            Icon(
                              Icons.keyboard_arrow_down,
                              size: 14,
                              color: theme.MprimaryText,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
          if (!widget.isLocked) ...[
            if (_groups.isNotEmpty) ...[
              8.height,
              Text(
                'Organise line items into sections. Drag a line item onto another group to move it.',
                style: TextStyle(
                  fontSize: 11,
                  color: theme.MsecondaryText,
                  height: 1.3,
                ),
              ),
            ],
            10.height,
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: _addGroup,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: quotePrimaryColor.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: quotePrimaryColor.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.add_circle_outline,
                          size: 15,
                          color: quotePrimaryColor,
                        ),
                        6.width,
                        Text(
                          _groups.isEmpty
                              ? 'Group line items'
                              : 'Add another group',
                          style: TextStyle(
                            fontSize: 12,
                            color: quotePrimaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  color: theme.McardBackground,
                  elevation: 8,
                  offset: const Offset(0, 36),
                  position: PopupMenuPosition.under,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: theme.MstrokeColor),
                  ),
                  onSelected: (value) {
                    if (value == 'manage_line_item_templates') {
                      Get.toNamed(Routes.manageTaskTemplates);
                    } else if (value == 'manage_quote_templates') {
                      Get.toNamed(Routes.manageQuoteTemplates);
                    }
                  },
                  itemBuilder: (BuildContext context) =>
                      <PopupMenuEntry<String>>[
                    PopupMenuItem<String>(
                      value: 'manage_line_item_templates',
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFDCFCE7),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(
                              Icons.description_outlined,
                              size: 16,
                              color: Color(0xFF16A34A),
                            ),
                          ),
                          10.width,
                          Text(
                            'Manage Line Item Templates',
                            style: AppStyle.tx14W4001111.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: theme.MprimaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const PopupMenuDivider(height: 1),
                    PopupMenuItem<String>(
                      value: 'manage_quote_templates',
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF3E8FF),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Icon(
                              Icons.view_quilt_outlined,
                              size: 16,
                              color: Color(0xFF9333EA),
                            ),
                          ),
                          10.width,
                          Text(
                            'Manage Quote Templates',
                            style: AppStyle.tx14W4001111.copyWith(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: theme.MprimaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: quotePrimaryColor.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: quotePrimaryColor.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.settings_outlined,
                          size: 13,
                          color: quotePrimaryColor,
                        ),
                        5.width,
                        Text(
                          "Manage Templates",
                          style: TextStyle(
                            fontSize: 11,
                            color: quotePrimaryColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        2.width,
                        Icon(
                          Icons.keyboard_arrow_down,
                          size: 14,
                          color: quotePrimaryColor,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
          14.height,
          Builder(
            builder: (context) {
              final flattened = _getFlattenedItems();
              if (flattened.isEmpty) {
                return Text(
                  'No line items added yet.',
                  style: TextStyle(fontSize: 13, color: theme.MsecondaryText),
                );
              }
              return ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                onReorder: widget.isLocked ? (o, n) {} : _onReorderFlattened,
                itemCount: flattened.length,
                itemBuilder: (context, index) {
                  final item = flattened[index];
                  final type = item['type'];
                  final groupId = (item['groupId'] ?? '').toString();
                  final groupName = (item['groupName'] ?? '').toString();
                  final isOther = groupId == _otherItemsKey;

                  if (type == 'header') {
                    final itemCount = item['count'] as int;
                    final isCollapsed = _collapsedGroups.contains(groupId);
                    final canDelete = !isOther;

                    return Container(
                      key: ValueKey('header_$groupId'),
                      margin: const EdgeInsets.only(bottom: 12),
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            if (isCollapsed) {
                              _collapsedGroups.remove(groupId);
                            } else {
                              _collapsedGroups.add(groupId);
                            }
                          });
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: isOther
                                ? theme.MsecondaryBackground
                                : const Color(0xFFF3E8FF), // Light purple
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                isCollapsed
                                    ? Icons.keyboard_arrow_down
                                    : Icons.keyboard_arrow_up,
                                size: 20,
                                color: isOther
                                    ? theme.MsecondaryText
                                    : const Color(0xFF9333EA), // Purple
                              ),
                              6.width,
                              Expanded(
                                child: isOther
                                    ? Text(
                                        groupName,
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: theme.MsecondaryText,
                                        ),
                                      )
                                    : _GroupHeaderEditor(
                                        initialName: groupName,
                                        theme: theme,
                                        isLocked: widget.isLocked,
                                        onRename: (newName) {
                                          if (newName != groupName &&
                                              newName.isNotEmpty) {
                                            _renameGroup(groupId, newName);
                                          }
                                        },
                                      ),
                              ),
                              Text(
                                '$itemCount line item${itemCount == 1 ? '' : 's'}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isOther
                                      ? theme.MsecondaryText
                                      : const Color(
                                          0xFF9333EA,
                                        ).withValues(alpha: 0.7),
                                ),
                              ),
                              if (canDelete && !widget.isLocked) ...[
                                8.width,
                                GestureDetector(
                                  onTap: () => _removeGroup(groupId),
                                  child: Icon(
                                    Icons.close,
                                    size: 16,
                                    color: isOther
                                        ? theme.MsecondaryText
                                        : const Color(0xFF9333EA),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    );
                  } else if (type == 'empty') {
                    return Container(
                      key: ValueKey('empty_$groupId'),
                      padding: const EdgeInsets.only(
                        left: 12,
                        right: 12,
                        top: 8,
                        bottom: 12,
                      ),
                      child: Text(
                        'No line items in this group.',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.MsecondaryText,
                        ),
                      ),
                    );
                  } else if (type == 'task') {
                    final task = item['task'] as JobTask;
                    return Container(
                      key: ObjectKey(task),
                      margin: const EdgeInsets.only(bottom: 10),
                      child: _InlineLineItemRow(
                        index: index,
                        task: task,
                        theme: theme,
                        isLocked: widget.isLocked,
                        controller: widget.controller,
                        initialExpanded: _expandedTasks.contains(task),
                        onRemove: () => _removeTask(_tasks.indexOf(task)),
                        canRemove: true,
                        canDrag: _tasks.length > 1 || _groups.isNotEmpty,
                        onChanged: () {
                          _updateTempTasks();
                          setState(() {});
                        },
                        groupName: isOther ? _otherItemsKey : groupName,
                        availableGroups: _groups,
                      ),
                    );
                  } else if (type == 'add_button' ||
                      type == 'global_add_button') {
                    if (widget.isLocked) {
                      return SizedBox.shrink(key: const ValueKey('add_global'));
                    }
                    return Container(
                      key: const ValueKey('add_global'),
                      padding: const EdgeInsets.only(
                        left: 4,
                        top: 12,
                        bottom: 16,
                      ),
                      child: Wrap(
                        spacing: 20,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          GestureDetector(
                            onTap: () => _addNewTask(),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.add_circle_outline,
                                  size: 16,
                                  color: quotePrimaryColor,
                                ),
                                6.width,
                                Text(
                                  _tasks.isEmpty
                                      ? 'Add line item'
                                      : 'Add another line item',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: quotePrimaryColor,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          _buildUseTemplateButton(
                            context,
                            theme,
                            quotePrimaryColor,
                            isFooter: true,
                          ),
                        ],
                      ),
                    );
                  }
                  return SizedBox.shrink(key: ValueKey('unknown_$index'));
                },
              );
            },
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _getFlattenedItems() {
    List<Map<String, dynamic>> items = [];

    if (_groups.isEmpty) {
      // Flat list mode (no headers)
      for (var t in _tasks) {
        items.add({
          'type': 'task',
          'task': t,
          'groupId': null,
          'groupName': '',
        });
      }
      items.add({'type': 'global_add_button', 'groupId': null});
      return items;
    }

    // Grouped mode
    final Map<String, List<JobTask>> buckets = {};
    for (var g in _groups) {
      buckets[g.id] = [];
    }
    final List<JobTask> otherTasks = [];

    for (var t in _tasks) {
      final gid = t.groupId;
      if (gid != null && buckets.containsKey(gid)) {
        buckets[gid]!.add(t);
      } else {
        otherTasks.add(t);
      }
    }

    for (var group in _groups) {
      final groupTasks = buckets[group.id]!;
      items.add({
        'type': 'header',
        'groupId': group.id,
        'groupName': group.name,
        'count': groupTasks.length,
      });

      if (!_collapsedGroups.contains(group.id)) {
        if (groupTasks.isEmpty) {
          items.add({
            'type': 'empty',
            'groupId': group.id,
            'groupName': group.name,
          });
        } else {
          for (var t in groupTasks) {
            items.add({
              'type': 'task',
              'task': t,
              'groupId': group.id,
              'groupName': group.name,
            });
          }
        }
      }
    }

    // Other Items (only show if there are ungrouped tasks)
    if (otherTasks.isNotEmpty) {
      items.add({
        'type': 'header',
        'groupId': _otherItemsKey,
        'groupName': _otherItemsKey,
        'count': otherTasks.length,
      });
      if (!_collapsedGroups.contains(_otherItemsKey)) {
        for (var t in otherTasks) {
          items.add({
            'type': 'task',
            'task': t,
            'groupId': null,
            'groupName': _otherItemsKey,
          });
        }
      }
    }

    items.add({'type': 'global_add_button', 'groupId': null});
    return items;
  }

  void _onReorderFlattened(int oldIndex, int newIndex) {
    if (oldIndex < newIndex) {
      newIndex -= 1;
    }

    final items = _getFlattenedItems();
    final movedItem = items.removeAt(oldIndex);
    items.insert(newIndex, movedItem);

    List<JobTask> newTasks = [];
    String? currentGroupId = _groups.isNotEmpty ? _groups.first.id : null;

    for (var item in items) {
      if (item['type'] == 'header') {
        final gId = item['groupId'] as String;
        currentGroupId = (gId == _otherItemsKey) ? null : gId;
      } else if (item['type'] == 'task') {
        final JobTask task = item['task'] as JobTask;
        task.groupId = currentGroupId;
        newTasks.add(task);
      }
    }

    setState(() {
      _tasks = newTasks;
    });
    _updateTempTasks();
  }
}

class _InlineLineItemRow extends StatefulWidget {
  final int index;
  final JobTask task;
  final ThemeConfig theme;
  final bool isLocked;
  final VoidCallback onRemove;
  final VoidCallback onChanged;
  final JobDetailsController controller;
  final String? groupName;
  final List<LineItemGroup> availableGroups;
  final bool canRemove;
  final bool canDrag;
  final bool initialExpanded;

  const _InlineLineItemRow({
    required this.index,
    required this.task,
    required this.theme,
    required this.isLocked,
    required this.onRemove,
    required this.onChanged,
    required this.controller,
    required this.availableGroups,
    this.canRemove = true,
    this.canDrag = true,
    this.initialExpanded = false,
    this.groupName,
  });

  @override
  State<_InlineLineItemRow> createState() => _InlineLineItemRowState();
}

class _InlineLineItemRowState extends State<_InlineLineItemRow> {
  late TextEditingController _nameCtrl;
  late TextEditingController _descCtrl;
  late TextEditingController _categoryCtrl;
  late TextEditingController _qtyCtrl;
  late TextEditingController _priceCtrl;
  late TextEditingController _vatRateCtrl;

  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initialExpanded || widget.task.name.isEmpty;
    _nameCtrl = TextEditingController(text: widget.task.name);
    _descCtrl = TextEditingController(text: widget.task.description);
    _categoryCtrl = TextEditingController(text: widget.task.category);
    _qtyCtrl = TextEditingController(
      text: widget.task.quantity == 0
          ? ''
          : widget.task.quantity.toStringAsFixed(0),
    );
    _priceCtrl = TextEditingController(
      text: widget.task.price == 0 ? '' : widget.task.price.toStringAsFixed(2),
    );

    final vatMeta = widget.controller.getJobVatMeta();
    final defaultRate = vatMeta['defaultRate'] is num
        ? (vatMeta['defaultRate'] as num).toDouble()
        : 0.0;
    double initialVatRate = widget.task.vatRate ?? defaultRate;
    if (widget.task.name.isEmpty && initialVatRate == 0) {
      initialVatRate = defaultRate;
    }
    _vatRateCtrl = TextEditingController(text: initialVatRate.toString());

    _nameCtrl.addListener(() {
      widget.task.name = _nameCtrl.text;
      widget.onChanged();
    });
    _descCtrl.addListener(() {
      widget.task.description = _descCtrl.text;
      if (mounted) setState(() {});
      widget.onChanged();
    });
    _categoryCtrl.addListener(() {
      widget.task.category = _categoryCtrl.text;
      widget.onChanged();
    });
    _qtyCtrl.addListener(() {
      widget.task.quantity = double.tryParse(_qtyCtrl.text) ?? 1.0;
      if (mounted) setState(() {});
      widget.onChanged();
    });
    _priceCtrl.addListener(() {
      widget.task.price = double.tryParse(_priceCtrl.text) ?? 0.0;
      if (mounted) setState(() {});
      widget.onChanged();
    });
    _vatRateCtrl.addListener(() {
      widget.task.vatRate = double.tryParse(_vatRateCtrl.text) ?? 0.0;
      if (mounted) setState(() {});
      widget.onChanged();
    });
  }

  @override
  void didUpdateWidget(covariant _InlineLineItemRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialExpanded && !oldWidget.initialExpanded) {
      _isExpanded = true;
    }
    if (oldWidget.task != widget.task) {
      _nameCtrl.text = widget.task.name;
      _descCtrl.text = widget.task.description;
      _categoryCtrl.text = widget.task.category;
      _qtyCtrl.text = widget.task.quantity == 0
          ? ''
          : widget.task.quantity.toStringAsFixed(0);
      _priceCtrl.text = widget.task.price == 0
          ? ''
          : widget.task.price.toStringAsFixed(2);

      final vatMeta = widget.controller.getJobVatMeta();
      final defaultRate = vatMeta['defaultRate'] is num
          ? (vatMeta['defaultRate'] as num).toDouble()
          : 0.0;
      _vatRateCtrl.text =
          widget.task.vatRate?.toString() ?? defaultRate.toString();
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _categoryCtrl.dispose();
    _qtyCtrl.dispose();
    _priceCtrl.dispose();
    _vatRateCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = widget.theme;
    final isLocked = widget.isLocked;
    final lineTotal = widget.task.quantity * widget.task.price;
    final vatMeta = widget.controller.getJobVatMeta();
    final vatEnabled = vatMeta['vatEnabled'] ?? false;
    final pricesIncludeVAT = vatMeta['pricesIncludeVAT'] ?? false;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _isExpanded = !_isExpanded;
              });
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      if (!isLocked && widget.canDrag) ...[
                        ReorderableDragStartListener(
                          index: widget.index,
                          child: Icon(
                            Icons.drag_indicator,
                            size: 20,
                            color: theme.MsecondaryText,
                          ),
                        ),
                        8.width,
                      ],
                      Icon(
                        _isExpanded
                            ? Icons.keyboard_arrow_up
                            : Icons.keyboard_arrow_down,
                        size: 20,
                        color: theme.MsecondaryText,
                      ),
                      12.width,
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.task.name.isNotEmpty
                                  ? widget.task.name
                                  : 'Line Item #${widget.index + 1}',
                              style: AppStyle.tx14W4001111.copyWith(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: theme.MprimaryText,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (widget.task.description.isNotEmpty) ...[
                              2.height,
                              Text(
                                widget.task.description,
                                style: AppStyle.tx14W4001111.copyWith(
                                  fontSize: 11,
                                  color: theme.MsecondaryText,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                            Builder(
                              builder: (context) {
                                final category = widget.task.category.trim();
                                final hasAnyGroup =
                                    widget.availableGroups.isNotEmpty;
                                final groupName = (widget.groupName ?? '')
                                    .trim();

                                String? subtitle;
                                if (category.isNotEmpty ||
                                    (hasAnyGroup && groupName.isNotEmpty)) {
                                  if (category.isNotEmpty &&
                                      hasAnyGroup &&
                                      groupName.isNotEmpty) {
                                    subtitle = '$category · $groupName';
                                  } else if (category.isNotEmpty) {
                                    subtitle = category;
                                  } else if (hasAnyGroup &&
                                      groupName.isNotEmpty) {
                                    subtitle = groupName;
                                  }
                                }

                                if (subtitle != null) {
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Text(
                                      subtitle,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: theme.MsecondaryText,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  );
                                }
                                return const SizedBox.shrink();
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '£${lineTotal.toStringAsFixed(2)}',
                      style: AppStyle.tx14W4001111.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: theme.MprimaryText,
                      ),
                    ),
                    12.width,
                    if (!isLocked && widget.canRemove)
                      InkWell(
                        onTap: widget.onRemove,
                        child: Icon(
                          Icons.close,
                          size: 18,
                          color: theme.MsecondaryText,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (_isExpanded) ...[
            12.height,
            Divider(color: theme.MstrokeColor),
            8.height,
            Text(
              'Line Item Name',
              style: AppStyle.tx14W4001111.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: theme.MsecondaryText,
              ),
            ),
            4.height,
            Container(
              key:
                  widget.index == 0 &&
                      Get.isRegistered<InteractiveTourController>()
                  ? InteractiveTourController.to.addLineItemKey
                  : null,
              child: TextField(
                textCapitalization: TextCapitalization.sentences,
                controller: _nameCtrl,
                readOnly: isLocked,
                maxLength: 50,
                style: AppStyle.tx14W4001111.copyWith(
                  color: widget.task.completed
                      ? Colors.grey
                      : theme.MprimaryText,
                  decoration: widget.task.completed
                      ? TextDecoration.lineThrough
                      : null,
                ),
                decoration: InputDecoration(
                  counterText: '',
                  isDense: true,
                  hintText: 'e.g. Fit Socket',
                  hintStyle: TextStyle(
                    fontSize: 14,
                    color: theme.MsecondaryText.withValues(alpha: 0.5),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: theme.MstrokeColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: primary),
                  ),
                  fillColor: isLocked ? theme.MprimaryBackground : null,
                  filled: isLocked,
                ),
              ),
            ),
            8.height,
            Text(
              'Description (Optional)',
              style: AppStyle.tx14W4001111.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: theme.MsecondaryText,
              ),
            ),
            4.height,
            TextField(
              textCapitalization: TextCapitalization.sentences,
              controller: _descCtrl,
              readOnly: isLocked,
              maxLines: null,
              maxLength: 3000,
              style: AppStyle.tx14W4001111.copyWith(color: theme.MprimaryText),
              decoration: InputDecoration(
                isDense: true,
                hintText: 'Additional details for the quote...',
                hintStyle: TextStyle(
                  fontSize: 14,
                  color: theme.MsecondaryText.withValues(alpha: 0.5),
                ),
                counterText: '${_descCtrl.text.length}/3000',
                counterStyle: TextStyle(
                  fontSize: 10,
                  color: _descCtrl.text.length >= 3000
                      ? Colors.red
                      : theme.MsecondaryText,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: theme.MstrokeColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: primary),
                ),
                fillColor: isLocked ? theme.MprimaryBackground : null,
                filled: isLocked,
              ),
            ),
            12.height,
            Text(
              'Category',
              style: AppStyle.tx14W4001111.copyWith(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: theme.MsecondaryText,
              ),
            ),
            4.height,
            TextField(
              textCapitalization: TextCapitalization.sentences,
              controller: _categoryCtrl,
              readOnly: isLocked,
              maxLength: 50,
              style: AppStyle.tx14W4001111.copyWith(color: theme.MprimaryText),
              decoration: InputDecoration(
                counterText: '',
                isDense: true,
                hintText: isLocked ? '' : 'e.g., End of Tenancy',
                hintStyle: TextStyle(
                  fontSize: 14,
                  color: theme.MsecondaryText.withValues(alpha: 0.5),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: theme.MstrokeColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: const BorderSide(color: primary),
                ),
                fillColor: isLocked ? theme.MprimaryBackground : null,
                filled: isLocked,
              ),
            ),
            if (widget.availableGroups.isNotEmpty) ...[
              12.height,
              Text(
                'Group',
                style: AppStyle.tx14W4001111.copyWith(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: theme.MsecondaryText,
                ),
              ),
              4.height,
              DropdownButtonFormField<String>(
                initialValue:
                    widget.task.groupId != null &&
                        widget.availableGroups.any(
                          (g) => g.id == widget.task.groupId,
                        )
                    ? widget.task.groupId
                    : '',
                icon: Icon(Icons.arrow_drop_down, color: theme.MsecondaryText),
                dropdownColor: theme.McardBackground,
                style: AppStyle.tx14W4001111.copyWith(
                  color: theme.MprimaryText,
                ),
                decoration: InputDecoration(
                  isDense: true,
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: theme.MstrokeColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: primary),
                  ),
                  fillColor: isLocked ? theme.MprimaryBackground : null,
                  filled: isLocked,
                ),
                items: [
                  DropdownMenuItem(
                    value: '',
                    child: Text(
                      'Other Items',
                      style: TextStyle(color: theme.MsecondaryText),
                    ),
                  ),
                  ...widget.availableGroups.map(
                    (grp) => DropdownMenuItem(
                      value: grp.id,
                      child: Text(
                        grp.name.isNotEmpty ? grp.name : 'Untitled group',
                      ),
                    ),
                  ),
                ],
                onChanged: isLocked
                    ? null
                    : (val) {
                        widget.task.groupId = (val == null || val.isEmpty)
                            ? null
                            : val;
                        widget.onChanged();
                      },
              ),
            ],
            12.height,
            Row(
              children: [
                Expanded(
                  flex: 1,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Qty',
                        style: AppStyle.tx14W4001111.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: theme.MsecondaryText,
                        ),
                      ),
                      4.height,
                      TextField(
                        controller: _qtyCtrl,
                        readOnly: isLocked,
                        keyboardType: TextInputType.number,
                        style: AppStyle.tx14W4001111.copyWith(
                          color: theme.MprimaryText,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.all(12),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: BorderSide(color: theme.MstrokeColor),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                            borderSide: const BorderSide(color: primary),
                          ),
                          fillColor: isLocked ? theme.MprimaryBackground : null,
                          filled: isLocked,
                        ),
                      ),
                    ],
                  ),
                ),
                8.width,
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Unit Price${vatEnabled ? (pricesIncludeVAT ? " (inc VAT)" : " (ex VAT)") : ""}',
                        style: AppStyle.tx14W4001111.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: theme.MsecondaryText,
                        ),
                      ),
                      4.height,
                      Container(
                        key:
                            widget.index == 0 &&
                                Get.isRegistered<InteractiveTourController>()
                            ? InteractiveTourController.to.addPriceKey
                            : null,
                        child: TextField(
                          controller: _priceCtrl,
                          readOnly: isLocked,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: AppStyle.tx14W4001111.copyWith(
                            color: theme.MprimaryText,
                          ),
                          decoration: InputDecoration(
                            isDense: true,
                            prefixIcon: Padding(
                              padding: const EdgeInsets.all(12.0),
                              child: Text(
                                '£',
                                style: AppStyle.tx14W4001111.copyWith(
                                  color: theme.MsecondaryText,
                                ),
                              ),
                            ),
                            prefixIconConstraints: const BoxConstraints(
                              minWidth: 0,
                              minHeight: 0,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(color: theme.MstrokeColor),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(color: primary),
                            ),
                            fillColor: isLocked
                                ? theme.MprimaryBackground
                                : null,
                            filled: isLocked,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                8.width,
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Line Total',
                        style: AppStyle.tx14W4001111.copyWith(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: theme.MsecondaryText,
                        ),
                      ),
                      4.height,
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          vertical: 11.5,
                          horizontal: 12,
                        ),
                        decoration: BoxDecoration(
                          color: theme.MprimaryBackground,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: theme.MstrokeColor),
                        ),
                        child: Text(
                          '£${lineTotal.toStringAsFixed(2)}',
                          style: AppStyle.tx14W4001111.copyWith(
                            color: theme.MsecondaryText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (vatEnabled) ...[
              12.height,
              Row(
                children: [
                  Text(
                    "VAT Rate (%)",
                    style: AppStyle.tx14W4001111.copyWith(
                      color: theme.MsecondaryText,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (widget.controller.customerData['vatExempt'] == true ||
                      widget.controller.jobData.value?.customerVatExempt ==
                          true) ...[
                    8.width,
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.green.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text(
                        "VAT Exempt",
                        style: TextStyle(
                          color: Colors.green,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              4.height,
              Builder(
                builder: (context) {
                  final isExempt =
                      widget.controller.customerData['vatExempt'] == true ||
                      widget.controller.jobData.value?.customerVatExempt ==
                          true;
                  if (isExempt &&
                      _vatRateCtrl.text != '0' &&
                      _vatRateCtrl.text != '0.0') {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted) {
                        _vatRateCtrl.text = '0';
                        widget.task.vatRate = 0;
                        widget.onChanged();
                      }
                    });
                  }
                  return TextField(
                    controller: _vatRateCtrl,
                    readOnly: isLocked || isExempt,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                    ],
                    style: AppStyle.tx14W4001111.copyWith(
                      color: isExempt
                          ? theme.MsecondaryText
                          : theme.MprimaryText,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      contentPadding: const EdgeInsets.all(12),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: theme.MstrokeColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: const BorderSide(color: primary),
                      ),
                      disabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: theme.MstrokeColor.withValues(alpha: 0.5),
                        ),
                      ),
                      fillColor: (isLocked || isExempt)
                          ? theme.MprimaryBackground
                          : null,
                      filled: isLocked || isExempt,
                    ),
                  );
                },
              ),
            ],
            16.height,
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    AbsorbPointer(
                      absorbing: isLocked,
                      child: CustomCheckBox(
                        isChecked: widget.task.isMandatory,
                        onTap: () {
                          setState(() {
                            widget.task.isMandatory = !widget.task.isMandatory;
                          });
                          widget.onChanged();
                        },
                      ),
                    ),
                    8.width,
                    Text(
                      "Mandatory",
                      style: AppStyle.tx14W4001111.copyWith(
                        color: isLocked
                            ? theme.MsecondaryText
                            : theme.MprimaryText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                8.height,
                Row(
                  children: [
                    AbsorbPointer(
                      absorbing: isLocked,
                      child: CustomCheckBox(
                        isChecked: widget.task.showLinePricing,
                        onTap: () {
                          setState(() {
                            widget.task.showLinePricing =
                                !widget.task.showLinePricing;
                          });
                          widget.onChanged();
                        },
                      ),
                    ),
                    8.width,
                    Text(
                      "Show Pricing",
                      style: AppStyle.tx14W4001111.copyWith(
                        color: isLocked
                            ? theme.MsecondaryText
                            : theme.MprimaryText,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            if (widget.availableGroups.isNotEmpty) ...[
              14.height,
              Text(
                'Group',
                style: AppStyle.tx14W4001111.copyWith(
                  fontWeight: FontWeight.w500,
                  color: isLocked ? theme.MsecondaryText : theme.MprimaryText,
                ),
              ),
              6.height,
              DropdownButtonFormField<String?>(
                key: ValueKey('group_${widget.task.groupId}'),
                initialValue:
                    widget.availableGroups.any(
                      (g) => g.id == widget.task.groupId,
                    )
                    ? widget.task.groupId
                    : null,
                isExpanded: true,
                style: AppStyle.tx14W4001111.copyWith(
                  color: isLocked ? theme.MsecondaryText : theme.MprimaryText,
                ),
                dropdownColor: theme.McardBackground,
                decoration: InputDecoration(
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: theme.MstrokeColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: const BorderSide(color: primary),
                  ),
                  disabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: theme.MstrokeColor.withValues(alpha: 0.5),
                    ),
                  ),
                  fillColor: isLocked ? theme.MprimaryBackground : null,
                  filled: isLocked,
                ),
                items: [
                  DropdownMenuItem<String?>(
                    value: null,
                    child: Text(
                      'Other Items',
                      style: AppStyle.tx14W4001111.copyWith(
                        color: theme.MsecondaryText,
                      ),
                    ),
                  ),
                  ...widget.availableGroups.map(
                    (g) => DropdownMenuItem<String?>(
                      value: g.id,
                      child: Text(
                        g.name.trim().isEmpty ? 'Untitled group' : g.name,
                        style: AppStyle.tx14W4001111.copyWith(
                          color: theme.MprimaryText,
                        ),
                      ),
                    ),
                  ),
                ],
                onChanged: isLocked
                    ? null
                    : (val) {
                        setState(() {
                          widget.task.groupId = val;
                        });
                        widget.onChanged();
                      },
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _GroupHeaderEditor extends StatefulWidget {
  final String initialName;
  final ThemeConfig theme;
  final bool isLocked;
  final ValueChanged<String> onRename;

  const _GroupHeaderEditor({
    required this.initialName,
    required this.theme,
    required this.isLocked,
    required this.onRename,
  });

  @override
  State<_GroupHeaderEditor> createState() => _GroupHeaderEditorState();
}

class _GroupHeaderEditorState extends State<_GroupHeaderEditor> {
  late TextEditingController _controller;
  late FocusNode _focusNode;
  String _currentName = '';

  @override
  void initState() {
    super.initState();
    _currentName = widget.initialName;
    _controller = TextEditingController(text: _currentName);
    _focusNode = FocusNode();
    _focusNode.addListener(() {
      if (!_focusNode.hasFocus) {
        _commitName();
      }
    });
  }

  @override
  void didUpdateWidget(covariant _GroupHeaderEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialName != widget.initialName && !_focusNode.hasFocus) {
      _currentName = widget.initialName;
      _controller.text = _currentName;
    }
  }

  void _commitName() {
    final newName = _controller.text.trim();
    if (newName != _currentName && newName.isNotEmpty) {
      _currentName = newName;
      widget.onRename(newName);
    } else if (newName.isEmpty) {
      // Revert if empty
      _controller.text = _currentName;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      focusNode: _focusNode,
      readOnly: widget.isLocked,
      maxLength: 50,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.bold,
        color: Color(0xFF9333EA),
      ),
      decoration: const InputDecoration(
        isDense: true,
        contentPadding: EdgeInsets.zero,
        counterText: '',
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
      ),
      onSubmitted: (_) => _commitName(),
    );
  }
}
