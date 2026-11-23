import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/TodoTemplatesController.dart';
import 'package:day_done/controller/owner/job/job_details_controller.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/views/job/screen/manage_todo_templates_view.dart';
import 'package:day_done/views/job/widget/dialogs/copy_quote_items_dialog.dart';
import 'package:dotted_border/dotted_border.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class TodoTabView extends GetView<JobDetailsController> {
  const TodoTabView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Obx(() {
      final job = controller.jobData.value;
      if (job == null) return const SizedBox.shrink();

      final todos = (job.todos ?? [])
          .map((t) => Map<String, dynamic>.from(t as Map))
          .toList();
      final isLocked = controller.isJobLocked;

      if (todos.isEmpty) {
        return SingleChildScrollView(
          padding: const EdgeInsets.only(
            left: 16,
            right: 16,
            top: 8,
            bottom: 90,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeaderRow(
                theme,
                todos,
                isSiteVisit: job.isSiteVisit == true,
              ),
              if (!isLocked) ...[
                12.height,
                _buildTopActionButtons(context, theme, controller, todos),
              ],
              _buildEmptyState(context, theme, controller, isLocked),
            ],
          ),
        );
      }

      return _buildTodoList(context, theme, controller, todos, isLocked, job);
    });
  }

  // ─── Header Row ────────────────────────────────────────────────────────
  Widget _buildHeaderRow(
    ThemeConfig theme,
    List<Map<String, dynamic>> todos, {
    bool isSiteVisit = false,
  }) {
    final completedCount = todos
        .where((t) => t['status'] == 'completed' || t['completed'] == true)
        .length;
    final skippedCount = todos
        .where((t) => t['status'] == 'skipped' || t['skipped'] == true)
        .length;
    final pendingCount = todos.length - completedCount - skippedCount;
    final headerPrimaryColor = isSiteVisit
        ? (theme.isDarkMode ? const Color(0xFFD8B4FE) : const Color(0xFF9333EA))
        : (theme.isDarkMode ? const Color(0xFF93C5FD) : const Color(0xFF1E5DE7));
    final headerBgColor = isSiteVisit
        ? (theme.isDarkMode
            ? const Color(0xFF581C87).withValues(alpha: 0.3)
            : const Color(0xFFFAF5FF))
        : (theme.isDarkMode
            ? const Color(0xFF1E3A8A).withValues(alpha: 0.3)
            : const Color(0xFFF0F7FF));
    final headerBorderColor = isSiteVisit
        ? (theme.isDarkMode
            ? const Color(0xFF7E22CE).withValues(alpha: 0.4)
            : const Color(0xFFE9D5FF))
        : (theme.isDarkMode
            ? const Color(0xFF2563EB).withValues(alpha: 0.4)
            : const Color(0xFFBFDBFE));

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: headerBgColor,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: headerBorderColor),
          ),
          child: Icon(Icons.checklist_rtl_outlined, color: headerPrimaryColor),
        ),
        12.width,
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'To-Do List',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: theme.MprimaryText,
                ),
              ),
              if (todos.isNotEmpty) ...[
                4.height,
                Row(
                  children: [
                    Text(
                      '${todos.length} ${todos.length == 1 ? 'task' : 'tasks'}',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.MsecondaryText,
                      ),
                    ),
                    if (pendingCount > 0) ...[
                      4.width,
                      Text(
                        '·',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.isDarkMode
                              ? const Color(0xFFFBBF24)
                              : Colors.orange.shade800,
                        ),
                      ),
                      4.width,
                      Text(
                        '$pendingCount pending',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.isDarkMode
                              ? const Color(0xFFFBBF24)
                              : Colors.orange.shade800,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    if (completedCount > 0) ...[
                      4.width,
                      Text(
                        '·',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.isDarkMode
                              ? const Color(0xFF4ADE80)
                              : Colors.green.shade700,
                        ),
                      ),
                      4.width,
                      Text(
                        '$completedCount done',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.isDarkMode
                              ? const Color(0xFF4ADE80)
                              : Colors.green.shade700,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                    if (skippedCount > 0) ...[
                      4.width,
                      Text(
                        '·',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.MsecondaryText,
                        ),
                      ),
                      4.width,
                      Text(
                        '$skippedCount skipped',
                        style: TextStyle(
                          fontSize: 12,
                          color: theme.MsecondaryText,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // ─── Top Action Buttons matching Web ──────────────────────────────────
  Widget _buildTopActionButtons(
    BuildContext context,
    ThemeConfig theme,
    JobDetailsController controller,
    List<Map<String, dynamic>> todos,
  ) {
    final isSiteVisit = controller.jobData.value?.isSiteVisit == true;
    final primaryActionColor = isSiteVisit
        ? const Color(0xFF9333EA)
        : const Color(0xFF1E5DE7);
    final secondaryBgColor = isSiteVisit
        ? (theme.isDarkMode
            ? const Color(0xFF581C87).withValues(alpha: 0.25)
            : const Color(0xFFFAF5FF))
        : (theme.isDarkMode
            ? const Color(0xFF1E3A8A).withValues(alpha: 0.25)
            : const Color(0xFFEFF6FF));
    final secondaryBorderColor = isSiteVisit
        ? (theme.isDarkMode
            ? const Color(0xFF7E22CE).withValues(alpha: 0.4)
            : const Color(0xFFE9D5FF))
        : (theme.isDarkMode
            ? const Color(0xFF2563EB).withValues(alpha: 0.4)
            : const Color(0xFFBFDBFE));
    final secondaryTextColor = isSiteVisit
        ? (theme.isDarkMode ? const Color(0xFFD8B4FE) : const Color(0xFF9333EA))
        : (theme.isDarkMode ? const Color(0xFF93C5FD) : const Color(0xFF1D4ED8));

    final templateBgColor = theme.isDarkMode
        ? const Color(0xFF064E3B).withValues(alpha: 0.25)
        : const Color(0xFFECFDF5);
    final templateBorderColor = theme.isDarkMode
        ? const Color(0xFF059669).withValues(alpha: 0.4)
        : const Color(0xFFA7F3D0);
    final templateTextColor = theme.isDarkMode
        ? const Color(0xFF34D399)
        : const Color(0xFF047857);

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        InkWell(
          onTap: () {
            _showTemplatePicker(context, theme, controller, todos);
          },
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: templateBgColor,
              border: Border.all(color: templateBorderColor),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.description_outlined,
                  color: templateTextColor,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  "Use Templates",
                  style: TextStyle(
                    color: templateTextColor,
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
        InkWell(
          onTap: () {
            Get.to(() => const ManageTodoTemplatesView());
          },
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: secondaryBgColor,
              border: Border.all(color: secondaryBorderColor),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.description_outlined,
                  color: secondaryTextColor,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  "Manage Templates",
                  style: TextStyle(
                    color: secondaryTextColor,
                    fontWeight: FontWeight.w500,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (controller.jobTasks.any(
              (t) => (t['name'] ?? '').toString().trim().isNotEmpty,
            ) &&
            todos.isNotEmpty)
          InkWell(
            onTap: () => _handleCopyQuoteItems(context, controller, todos),
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: secondaryBgColor,
                border: Border.all(color: secondaryBorderColor),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.content_paste_outlined,
                    color: secondaryTextColor,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    "Import from Quote",
                    style: TextStyle(
                      color: secondaryTextColor,
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        InkWell(
          onTap: () => _showAddTodoSheet(context, controller, todos),
          borderRadius: BorderRadius.circular(8),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: primaryActionColor,
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                  color: primaryActionColor.withValues(alpha: 0.2),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.add, color: Colors.white, size: 16),
                SizedBox(width: 4),
                Text(
                  "Add To-Do",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ─── Warning Banner matching Web ──────────────────────────────────────
  Widget _buildNoEmployeesBanner(
    ThemeConfig theme,
    dynamic job,
    List<Map<String, dynamic>> todos,
  ) {
    final jobAssigned = (job.assignedEmployees ?? []);
    if (jobAssigned.isEmpty && todos.isNotEmpty) {
      final isSiteVisit = job.isSiteVisit == true;
      final bannerBgColor = theme.isDarkMode
          ? const Color(0xFF78350F).withValues(alpha: 0.25)
          : const Color(0xFFFFFBEB);
      final bannerBorderColor = theme.isDarkMode
          ? const Color(0xFFD97706).withValues(alpha: 0.4)
          : const Color(0xFFFDE68A);
      final bannerTextColor = theme.isDarkMode
          ? const Color(0xFFFCD34D)
          : const Color(0xFFB45309);

      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: bannerBgColor,
          border: Border.all(color: bannerBorderColor),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              Icons.info_outline,
              size: 16,
              color: bannerTextColor,
            ),
            8.width,
            Expanded(
              child: Text(
                isSiteVisit
                    ? "No employees assigned to this site visit. Assign employees in the Details tab to enable To-Do assignment."
                    : "No employees assigned to this job. Assign employees in the Details tab to enable To-Do assignment.",
                style: TextStyle(
                  fontSize: 12,
                  color: bannerTextColor,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return const SizedBox.shrink();
  }

  // ── Empty State ────────────────────────────────────────────────────────
  Widget _buildEmptyState(
    BuildContext context,
    ThemeConfig theme,
    JobDetailsController c,
    bool isLocked,
  ) {
    final isSiteVisit = c.jobData.value?.isSiteVisit == true;
    final primaryActionColor = isSiteVisit ? const Color(0xFF9333EA) : primary;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 20),
      child: DottedBorder(
        options: RoundedRectDottedBorderOptions(
          color: theme.MstrokeColor,
          strokeWidth: 1,
          dashPattern: const [6, 4],
          radius: const Radius.circular(12),
          padding: EdgeInsets.zero,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 24),
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: primaryActionColor.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.checklist_rounded,
                  color: primaryActionColor,
                  size: 32,
                ),
              ),
              20.height,
              Text(
                'No To-Do Tasks yet',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: theme.MprimaryText,
                ),
              ),
              8.height,
              Text(
                'Create To-Do Tasks and assign them to team members to track progress.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: theme.MsecondaryText),
              ),
              if (!isLocked) ...[
                20.height,
                GestureDetector(
                  onTap: () => _showAddTodoSheet(context, c, []),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: primaryActionColor,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.add, size: 16, color: Colors.white),
                        6.width,
                        const Text(
                          'Create First To-Do',
                          style: TextStyle(
                            fontSize: 13,
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        height: 1,
                        width: 40,
                        color: theme.MstrokeColor,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Text(
                          "or",
                          style: TextStyle(
                            color: theme.MsecondaryText,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Container(
                        height: 1,
                        width: 40,
                        color: theme.MstrokeColor,
                      ),
                    ],
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _handleCopyQuoteItems(context, c, []),
                  icon: Icon(
                    Icons.content_copy,
                    size: 16,
                    color: primaryActionColor,
                  ),
                  label: Text(
                    "Copy Quote Line Items",
                    style: TextStyle(
                      color: primaryActionColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: primaryActionColor.withValues(alpha: 0.5),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    backgroundColor: primaryActionColor.withValues(alpha: 0.05),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _showTemplatePicker(
    BuildContext context,
    ThemeConfig theme,
    JobDetailsController controller,
    List<Map<String, dynamic>> currentTodos,
  ) {
    final isSiteVisit = controller.jobData.value?.isSiteVisit == true;
    final primaryActionColor = isSiteVisit ? const Color(0xFF9333EA) : primary;
    String searchQuery = '';
    String selectedCategory = 'All Categories';
    final Set<String> selectedTemplateIds = {};
    final todoTemplatesCtrl = Get.put(TodoTemplatesController());

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final templates = todoTemplatesCtrl.templates;

          final Set<String> categorySet = {'All Categories'};
          for (var t in templates) {
            final cat = t.category.trim();
            if (cat.isNotEmpty) categorySet.add(cat);
          }
          final categories = categorySet.toList();

          final filtered = templates.where((t) {
            final name = t.name.toLowerCase();
            final desc = t.description.toLowerCase();
            final cat = t.category;
            final q = searchQuery.toLowerCase();

            final matchesSearch =
                q.isEmpty || name.contains(q) || desc.contains(q);
            final matchesCat =
                selectedCategory == 'All Categories' || cat == selectedCategory;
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
                              'Select Templates',
                              style: AppStyle.tx16W500White.copyWith(
                                color: theme.MprimaryText,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            4.height,
                            Text(
                              selectedTemplateIds.isEmpty
                                  ? 'Choose pre-built templates to add to your To-Do Tasks'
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
                          color: primaryActionColor,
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
                          initialValue: selectedCategory,
                          isExpanded: true,
                          dropdownColor: theme.McardBackground,
                          decoration: InputDecoration(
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
                              borderSide: BorderSide(
                                color: primaryActionColor,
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
                  child: filtered.isEmpty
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
                            final isSelected = selectedTemplateIds.contains(
                              t.id,
                            );

                            return GestureDetector(
                              onTap: () => setDialogState(() {
                                if (isSelected) {
                                  selectedTemplateIds.remove(t.id);
                                } else {
                                  selectedTemplateIds.add(t.id);
                                }
                              }),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? primaryActionColor.withValues(
                                          alpha: 0.05,
                                        )
                                      : theme.McardBackground,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isSelected
                                        ? primaryActionColor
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
                                          Text(
                                            t.name,
                                            style: AppStyle.tx14W4001111
                                                .copyWith(
                                                  color: theme.MprimaryText,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                          if (t.description.isNotEmpty) ...[
                                            4.height,
                                            Text(
                                              t.description,
                                              style: AppStyle.tx14W4001111
                                                  .copyWith(
                                                    color: theme.MsecondaryText,
                                                    fontSize: 12,
                                                  ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    8.width,
                                    if (isSelected)
                                      Icon(
                                        Icons.check_circle,
                                        color: primaryActionColor,
                                        size: 22,
                                      )
                                    else
                                      Icon(
                                        Icons.circle_outlined,
                                        color: theme.isDarkMode
                                            ? Colors.white30
                                            : Colors.grey.shade300,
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
                                  final List<Map<String, dynamic>> updated =
                                      List.from(currentTodos);
                                  final assignedJobEmpIds =
                                      controller
                                          .jobData
                                          .value
                                          ?.assignedEmployees ??
                                      [];
                                  final assignedNames = assignedJobEmpIds
                                      .map((id) {
                                        final emp = controller.employees
                                            .firstWhereOrNull(
                                              (e) => e['id'] == id,
                                            );
                                        return (emp?['fullName'] ??
                                                emp?['name'] ??
                                                'Unknown')
                                            .toString();
                                      })
                                      .where((n) => n != 'Unknown')
                                      .toList();

                                  final assignedJobEmpObjects =
                                      assignedJobEmpIds.map((id) {
                                        final emp = controller.employees
                                            .firstWhereOrNull(
                                              (e) => e['id'] == id,
                                            );
                                        return {
                                          'id': id,
                                          'name':
                                              (emp?['fullName'] ??
                                                      emp?['name'] ??
                                                      'Unknown')
                                                  .toString(),
                                        };
                                      }).toList();

                                  var insertIndex = 0;
                                  for (final id in selectedTemplateIds) {
                                    final selected = filtered.firstWhere(
                                      (t) => t.id == id,
                                    );
                                    updated.insert(insertIndex++, {
                                      'id':
                                          DateTime.now().millisecondsSinceEpoch
                                              .toString() +
                                          insertIndex.toString(),
                                      'title': selected.name,
                                      'text': selected.name,
                                      'description': selected.description,
                                      'notes': selected.description,
                                      'priority': '',
                                      'assignees': assignedJobEmpIds,
                                      'assignedEmployees':
                                          assignedJobEmpObjects,
                                      'assignedTo': assignedNames.isNotEmpty
                                          ? assignedNames.join(', ')
                                          : '',
                                      'completed': false,
                                      'skipped': false,
                                      'skippedReason': '',
                                      'status': 'pending',
                                      'createdAt': DateTime.now()
                                          .toIso8601String(),
                                    });
                                  }

                                  controller.updateTodos(updated);
                                  Navigator.of(ctx).pop();
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: selectedTemplateIds.isEmpty
                                ? theme.MsecondaryBackground
                                : primaryActionColor,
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
                                  ? theme.MsecondaryText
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
        },
      ),
    );
  }

  // ── Todo List ─────────────────────────────────────────────────────────
  Widget _buildTodoList(
    BuildContext context,
    ThemeConfig theme,
    JobDetailsController c,
    List<Map<String, dynamic>> todos,
    bool isLocked,
    dynamic job,
  ) {
    return ReorderableListView.builder(
      padding: const EdgeInsets.only(left: 16, right: 16, top: 8, bottom: 90),
      header: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeaderRow(theme, todos, isSiteVisit: job?.isSiteVisit == true),
          if (!isLocked) ...[
            12.height,
            _buildTopActionButtons(context, theme, c, todos),
          ],
          20.height,
          _buildNoEmployeesBanner(theme, job, todos),
        ],
      ),
      buildDefaultDragHandles: false,
      proxyDecorator: (child, index, animation) {
        return AnimatedBuilder(
          animation: animation,
          builder: (context, _) {
            final anim = CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOut,
            );
            final double elevation = Tween<double>(
              begin: 0,
              end: 8,
            ).evaluate(anim);
            return Material(
              elevation: elevation,
              color: Colors.transparent,
              shadowColor: Colors.black26,
              borderRadius: BorderRadius.circular(10),
              child: child,
            );
          },
        );
      },
      onReorder: isLocked
          ? (oldIndex, newIndex) {}
          : (oldIndex, newIndex) {
              if (oldIndex < newIndex) {
                newIndex -= 1;
              }
              if (newIndex < 0) newIndex = 0;
              if (newIndex >= todos.length) newIndex = todos.length - 1;
              if (oldIndex == newIndex) return;

              final updated = List<Map<String, dynamic>>.from(todos);
              final movedItem = updated.removeAt(oldIndex);
              updated.insert(newIndex, movedItem);
              _saveTodos(c, updated);
            },
      itemCount: todos.length,
      itemBuilder: (context, index) {
        final todo = todos[index];
        final id = (todo['id'] ?? '').toString();
        final keyString = id.isNotEmpty
            ? 'todo_$id'
            : 'todo_${todo['title']}_${todo['createdAt']}_$index';

        return Container(
          key: ValueKey(keyString),
          margin: const EdgeInsets.only(bottom: 10),
          child: _buildTodoItem(
            context,
            theme,
            c,
            todo,
            index,
            todos,
            isLocked,
          ),
        );
      },
    );
  }

  // ── Single Todo Item ──────────────────────────────────────────────────
  Widget _buildTodoItem(
    BuildContext context,
    ThemeConfig theme,
    JobDetailsController c,
    Map<String, dynamic> todo,
    int index,
    List<Map<String, dynamic>> allTodos,
    bool isLocked,
  ) {
    final rawTitle = (todo['title'] ?? todo['text'] ?? 'Untitled').toString();
    final rawNotes = (todo['description'] ?? todo['notes'] ?? '').toString();

    String displayTitle = rawTitle;
    String displayDesc = rawNotes;

    // If description/notes is empty but title contains newlines (e.g. multi-line quote item copied into title)
    if (displayDesc.isEmpty && displayTitle.contains('\n')) {
      final firstNewline = displayTitle.indexOf('\n');
      displayDesc = displayTitle.substring(firstNewline).trim();
      displayTitle = displayTitle.substring(0, firstNewline).trim();
    } else if (displayTitle.contains('\n')) {
      final firstNewline = displayTitle.indexOf('\n');
      displayTitle = displayTitle.substring(0, firstNewline).trim();
    }

    String trimmedDesc = '';
    if (displayDesc.isNotEmpty) {
      final clean = displayDesc.replaceAll(RegExp(r'\s+'), ' ').trim();
      const int maxChars = 90;
      if (clean.length > maxChars) {
        int cut = maxChars;
        final lastSpace = clean.lastIndexOf(' ', maxChars);
        if (lastSpace > (maxChars * 0.7).toInt()) {
          cut = lastSpace;
        }
        trimmedDesc = '${clean.substring(0, cut).trimRight()}...';
      } else {
        trimmedDesc = clean;
      }
    }

    final completed =
        todo['completed'] == true || todo['status'] == 'completed';
    final skipped = todo['skipped'] == true || todo['status'] == 'skipped';
    final skippedReason = (todo['skipReason'] ?? todo['skippedReason'] ?? '')
        .toString();
    final completedByName = todo['completedByName']?.toString() ?? '';

    String completedAtStr = '';
    if (todo['completedAt'] is Timestamp) {
      completedAtStr = (todo['completedAt'] as Timestamp)
          .toDate()
          .toIso8601String();
    } else {
      completedAtStr = todo['completedAt']?.toString() ?? '';
    }

    final skippedByName = todo['skippedByName']?.toString() ?? '';

    String skippedAtStr = '';
    if (todo['skippedAt'] is Timestamp) {
      skippedAtStr = (todo['skippedAt'] as Timestamp)
          .toDate()
          .toIso8601String();
    } else {
      skippedAtStr = todo['skippedAt']?.toString() ?? '';
    }
    final rawAssignees = todo['assignedEmployees'] ?? todo['assignees'] ?? [];
    List<String> assignedIds = [];
    if (rawAssignees is List) {
      assignedIds = List<String>.from(
        rawAssignees
            .map((e) {
              if (e is Map) return (e['id'] ?? '').toString();
              return e.toString();
            })
            .where((id) => id.isNotEmpty),
      );
    }

    final currentUserId = AppPreferences.getUserId();

    // Map each assignee id to display name (prioritizing existing names in assignedEmployees)
    List<String> displayNames = [];
    for (final empId in assignedIds) {
      String name = '';
      if (todo['assignedEmployees'] is List) {
        final match = (todo['assignedEmployees'] as List).firstWhereOrNull(
          (e) =>
              e is Map &&
              e['id'] == empId &&
              (e['name'] ?? '').toString().trim().isNotEmpty,
        );
        if (match != null) {
          name = match['name'].toString().trim();
        }
      }
      if (name.isEmpty) {
        final emp = c.employees.firstWhereOrNull((e) => e['id'] == empId);
        if (emp != null) {
          name = (emp['fullName'] ?? emp['name'] ?? '').toString().trim();
        }
      }
      if (name.isEmpty) {
        name = empId == currentUserId ? 'Me (You)' : 'Employee';
      }
      displayNames.add(name);
    }

    if (displayNames.isEmpty) {
      final assignedToStr = (todo['assignedTo'] ?? '').toString().trim();
      if (assignedToStr.isNotEmpty) {
        displayNames = assignedToStr
            .split(',')
            .map((s) => s.trim())
            .where((s) => s.isNotEmpty)
            .toList();
      }
    }

    final canChangeStatus = !isLocked;
    final isSiteVisit = c.jobData.value?.isSiteVisit == true;
    final primaryActionColor = isSiteVisit
        ? (theme.isDarkMode ? const Color(0xFFD8B4FE) : const Color(0xFF9333EA))
        : (theme.isDarkMode ? const Color(0xFF93C5FD) : primary);

    final cardBgColor = completed
        ? (theme.isDarkMode
            ? const Color(0xFF064E3B).withValues(alpha: 0.25)
            : const Color(0xFFF0FDF4).withValues(alpha: 0.8))
        : skipped
        ? (theme.isDarkMode
            ? theme.McardBackground.withValues(alpha: 0.6)
            : const Color(0xFFF9FAFB).withValues(alpha: 0.8))
        : theme.McardBackground;

    final cardBorderColor = completed
        ? (theme.isDarkMode
            ? const Color(0xFF059669).withValues(alpha: 0.35)
            : const Color(0xFFDCFCE7))
        : theme.MstrokeColor;

    return Container(
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: cardBorderColor,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isLocked) ...[
              ReorderableDragStartListener(
                index: index,
                child: MouseRegion(
                  cursor: SystemMouseCursors.grab,
                  child: Container(
                    padding: const EdgeInsets.only(
                      left: 2,
                      right: 10,
                      top: 2,
                      bottom: 6,
                    ),
                    color: Colors.transparent,
                    child: Icon(
                      Icons.drag_indicator,
                      size: 20,
                      color: theme.isDarkMode
                          ? Colors.white38
                          : theme.MsecondaryText.withValues(alpha: 0.6),
                    ),
                  ),
                ),
              ),
            ],
            // Checkbox matching web
            GestureDetector(
              onTap: !canChangeStatus
                  ? null
                  : () {
                      final updated = List<Map<String, dynamic>>.from(allTodos);
                      final isCurrentlyPending = !completed && !skipped;
                      final willComplete = isCurrentlyPending;
                      final displayName =
                          AppPreferences.getDisplayName() ?? 'Owner';

                      if (willComplete) {
                        updated[index] = {
                          ...todo,
                          'completed': true,
                          'skipped': false,
                          'status': 'completed',
                          'completedBy': currentUserId ?? '',
                          'completedByName': displayName,
                          'completedAt': DateTime.now().toIso8601String(),
                          'skippedReason': '',
                          'skipReason': '',
                          'skippedByName': '',
                          'skippedBy': '',
                          'skippedAt': null,
                        };
                      } else {
                        updated[index] = {
                          ...todo,
                          'completed': false,
                          'skipped': false,
                          'status': 'pending',
                          'completedBy': '',
                          'completedByName': '',
                          'completedAt': null,
                          'skippedReason': '',
                          'skipReason': '',
                          'skippedByName': '',
                          'skippedBy': '',
                          'skippedAt': null,
                        };
                      }
                      _saveTodos(c, updated);
                    },
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 180),
                opacity: canChangeStatus ? 1.0 : 0.6,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: completed
                        ? const Color(0xFF22C55E)
                        : skipped
                        ? (theme.isDarkMode ? Colors.white38 : const Color(0xFF9CA3AF))
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: completed
                          ? const Color(0xFF22C55E)
                          : skipped
                          ? (theme.isDarkMode ? Colors.white38 : const Color(0xFF9CA3AF))
                          : (theme.isDarkMode ? Colors.white38 : const Color(0xFFD1D5DB)),
                      width: 1.5,
                    ),
                  ),
                  child: completed
                      ? const Icon(Icons.check, color: Colors.white, size: 14)
                      : skipped
                      ? const Icon(Icons.remove, color: Colors.white, size: 14)
                      : null,
                ),
              ),
            ),
            12.width,

            // Content
            Expanded(
              child: GestureDetector(
                onTap: isLocked
                    ? null
                    : () {
                        showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          backgroundColor: Colors.transparent,
                          builder: (ctx) => _AddTodoSheet(
                            controller: c,
                            currentTodos: allTodos,
                            initialTodo: todo,
                            todoIndex: index,
                          ),
                        );
                      },
                behavior: HitTestBehavior.opaque,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      displayTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: (completed || skipped)
                            ? (theme.isDarkMode ? Colors.white54 : theme.MsecondaryText)
                            : theme.MprimaryText,
                        decoration: (completed || skipped)
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                    if (trimmedDesc.isNotEmpty) ...[
                      4.height,
                      Text(
                        trimmedDesc,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: (completed || skipped)
                              ? (theme.isDarkMode ? Colors.white38 : theme.MsecondaryText.withValues(alpha: 0.7))
                              : theme.MsecondaryText,
                          height: 1.35,
                        ),
                      ),
                    ],
                    if (completed && completedByName.isNotEmpty) ...[
                      4.height,
                      Row(
                        children: [
                          Icon(
                            Icons.check_circle_outline,
                            size: 13,
                            color: theme.isDarkMode
                                ? const Color(0xFF4ADE80)
                                : const Color(0xFF16A34A),
                          ),
                          4.width,
                          Expanded(
                            child: Text.rich(
                              TextSpan(
                                children: [
                                  const TextSpan(text: "Completed by "),
                                  TextSpan(
                                    text: completedByName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (DateTime.tryParse(completedAtStr) != null)
                                    TextSpan(
                                      text:
                                          " · ${DateFormat('MMM d, yyyy h:mm a').format(DateTime.parse(completedAtStr).toLocal())}",
                                    ),
                                ],
                              ),
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.isDarkMode
                                    ? Colors.white70
                                    : const Color(0xFF4B5563),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (skipped) ...[
                      4.height,
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(top: 2.0),
                            child: Icon(
                              Icons.cancel_outlined,
                              size: 13,
                              color: theme.isDarkMode
                                  ? Colors.white60
                                  : Colors.grey.shade600,
                            ),
                          ),
                          4.width,
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text.rich(
                                  TextSpan(
                                    children: [
                                      const TextSpan(text: "Skipped"),
                                      if (skippedByName.isNotEmpty)
                                        const TextSpan(text: " by "),
                                      if (skippedByName.isNotEmpty)
                                        TextSpan(
                                          text: skippedByName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      if (skippedAtStr.isNotEmpty &&
                                          DateTime.tryParse(skippedAtStr) !=
                                              null)
                                        TextSpan(
                                          text:
                                              " · ${DateFormat('MMM d, yyyy h:mm a').format(DateTime.parse(skippedAtStr).toLocal())}",
                                        ),
                                    ],
                                  ),
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.isDarkMode
                                        ? Colors.white70
                                        : const Color(0xFF4B5563),
                                  ),
                                ),
                                if (skippedReason.isNotEmpty) ...[
                                  2.height,
                                  Container(
                                    padding: const EdgeInsets.only(left: 8),
                                    margin: const EdgeInsets.only(top: 2),
                                    decoration: BoxDecoration(
                                      border: Border(
                                        left: BorderSide(
                                          color: theme.isDarkMode
                                              ? Colors.white24
                                              : Colors.grey.shade300,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      "\"$skippedReason\"",
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: theme.isDarkMode
                                            ? Colors.white60
                                            : Colors.grey.shade600,
                                        fontStyle: FontStyle.italic,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (displayNames.isNotEmpty) ...[
                      12.height,
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Icon(
                            Icons.person_outline,
                            color: isSiteVisit
                                ? (theme.isDarkMode
                                    ? const Color(0xFFD8B4FE)
                                    : const Color(0xFF9333EA).withValues(alpha: 0.7))
                                : (theme.isDarkMode ? Colors.white60 : Colors.grey),
                            size: 18,
                          ),
                          ...displayNames.map((empName) {
                            final badgeBg = isSiteVisit
                                ? (theme.isDarkMode
                                    ? const Color(0xFF581C87).withValues(alpha: 0.35)
                                    : const Color(0xFFFAF5FF))
                                : (theme.isDarkMode
                                    ? const Color(0xFF1E3A8A).withValues(alpha: 0.35)
                                    : const Color(0xFFF0F7FF));
                            final badgeBorder = isSiteVisit
                                ? (theme.isDarkMode
                                    ? const Color(0xFF7E22CE).withValues(alpha: 0.5)
                                    : const Color(0xFFE9D5FF))
                                : (theme.isDarkMode
                                    ? const Color(0xFF2563EB).withValues(alpha: 0.5)
                                    : const Color(0xFFD0E7FF));
                            final badgeText = isSiteVisit
                                ? (theme.isDarkMode
                                    ? const Color(0xFFD8B4FE)
                                    : const Color(0xFF9333EA))
                                : (theme.isDarkMode
                                    ? const Color(0xFF93C5FD)
                                    : const Color(0xFF1E5DE7));
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: badgeBg,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: badgeBorder),
                              ),
                              child: Text(
                                empName,
                                style: TextStyle(
                                  color: badgeText,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ] else if (!isLocked) ...[
                      6.height,
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.person_add_alt_1_outlined,
                            size: 13,
                            color: primaryActionColor,
                          ),
                          4.width,
                          Flexible(
                            child: Text(
                              "+ Assign Team Member",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                color: primaryActionColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Status pill badge + options menu matching Web
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                GestureDetector(
                  onTap: (!canChangeStatus || !completed)
                      ? null
                      : () {
                          final updated = List<Map<String, dynamic>>.from(
                            allTodos,
                          );
                          updated[index] = {
                            ...todo,
                            'completed': false,
                            'skipped': false,
                            'status': 'pending',
                            'completedBy': '',
                            'completedByName': '',
                            'completedAt': null,
                            'skippedReason': '',
                            'skipReason': '',
                            'skippedByName': '',
                            'skippedBy': '',
                            'skippedAt': null,
                          };
                          _saveTodos(c, updated);
                        },
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: completed
                          ? (theme.isDarkMode
                              ? const Color(0xFF064E3B).withValues(alpha: 0.45)
                              : const Color(0xFFF0FDF4))
                          : skipped
                          ? (theme.isDarkMode
                              ? Colors.white.withValues(alpha: 0.08)
                              : const Color(0xFFF3F4F6))
                          : (theme.isDarkMode
                              ? const Color(0xFF78350F).withValues(alpha: 0.35)
                              : const Color(0xFFFFFBEB)),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: completed
                            ? (theme.isDarkMode
                                ? const Color(0xFF059669).withValues(alpha: 0.5)
                                : const Color(0xFFDCFCE7))
                            : skipped
                            ? (theme.isDarkMode
                                ? Colors.white.withValues(alpha: 0.15)
                                : const Color(0xFFE5E7EB))
                            : (theme.isDarkMode
                                ? const Color(0xFFD97706).withValues(alpha: 0.4)
                                : const Color(0xFFFDE68A)),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: completed
                                ? const Color(0xFF22C55E)
                                : skipped
                                ? (theme.isDarkMode
                                    ? Colors.white54
                                    : const Color(0xFF9CA3AF))
                                : const Color(0xFFF59E0B),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          completed
                              ? "Completed"
                              : skipped
                              ? "Skipped"
                              : "Pending",
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: completed
                                ? (theme.isDarkMode
                                    ? const Color(0xFF86EFAC)
                                    : const Color(0xFF15803D))
                                : skipped
                                ? (theme.isDarkMode
                                    ? Colors.white70
                                    : const Color(0xFF4B5563))
                                : (theme.isDarkMode
                                    ? const Color(0xFFFCD34D)
                                    : const Color(0xFFB45309)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (!isLocked) ...[
                  4.width,
                  SizedBox(
                    width: 28,
                    height: 28,
                    child: PopupMenuButton<String>(
                      icon: Icon(
                        Icons.more_vert,
                        size: 18,
                        color: theme.isDarkMode
                            ? Colors.white60
                            : const Color(0xFF9CA3AF),
                      ),
                      padding: EdgeInsets.zero,
                      splashRadius: 16,
                      elevation: 4,
                      color: theme.McardBackground,
                      surfaceTintColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(
                          color: theme.MstrokeColor.withValues(alpha: 0.6),
                        ),
                      ),
                      onSelected: (value) {
                        if (value == 'move_up') {
                          if (index > 0) {
                            final updated = List<Map<String, dynamic>>.from(
                              allTodos,
                            );
                            final movedItem = updated.removeAt(index);
                            updated.insert(index - 1, movedItem);
                            _saveTodos(c, updated);
                          }
                        } else if (value == 'move_down') {
                          if (index < allTodos.length - 1) {
                            final updated = List<Map<String, dynamic>>.from(
                              allTodos,
                            );
                            final movedItem = updated.removeAt(index);
                            updated.insert(index + 1, movedItem);
                            _saveTodos(c, updated);
                          }
                        } else if (value == 'completed') {
                          final updated = List<Map<String, dynamic>>.from(
                            allTodos,
                          );
                          updated[index] = {
                            ...todo,
                            'completed': true,
                            'skipped': false,
                            'status': 'completed',
                            'completedBy': currentUserId ?? '',
                            'completedByName':
                                AppPreferences.getDisplayName() ?? '',
                            'completedAt': DateTime.now().toIso8601String(),
                            'skippedReason': '',
                            'skipReason': '',
                            'skippedByName': '',
                            'skippedBy': '',
                            'skippedAt': null,
                          };
                          _saveTodos(c, updated);
                        } else if (value == 'pending' || value == 'reopen') {
                          final updated = List<Map<String, dynamic>>.from(
                            allTodos,
                          );
                          updated[index] = {
                            ...todo,
                            'completed': false,
                            'skipped': false,
                            'status': 'pending',
                            'completedBy': '',
                            'completedByName': '',
                            'completedAt': null,
                            'skippedReason': '',
                            'skipReason': '',
                            'skippedByName': '',
                            'skippedBy': '',
                            'skippedAt': null,
                          };
                          _saveTodos(c, updated);
                        } else if (value == 'skip') {
                          _showSkipReasonDialog(
                            context,
                            c,
                            allTodos,
                            index,
                            todo,
                          );
                        } else if (value == 'delete') {
                          _confirmDeleteTodo(context, c, allTodos, index);
                        }
                      },
                      itemBuilder: (ctx) {
                        final items = <PopupMenuEntry<String>>[];
                        final canMoveUp = index > 0;
                        final canMoveDown = index < allTodos.length - 1;
                        final disabledTextColor = theme.isDarkMode
                            ? Colors.white.withValues(alpha: 0.3)
                            : const Color(0xFFD1D5DB);

                        if (completed) {
                          if (canChangeStatus) {
                            items.add(
                              PopupMenuItem<String>(
                                value: 'reopen',
                                height: 38,
                                child: Text(
                                  'Reopen',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w400,
                                    color: theme.MprimaryText,
                                  ),
                                ),
                              ),
                            );
                          }
                          items.add(
                            PopupMenuItem<String>(
                              value: 'move_up',
                              enabled: canMoveUp,
                              height: 38,
                              child: Text(
                                'Move Up',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  color: canMoveUp
                                      ? theme.MprimaryText
                                      : disabledTextColor,
                                ),
                              ),
                            ),
                          );
                          items.add(
                            PopupMenuItem<String>(
                              value: 'move_down',
                              enabled: canMoveDown,
                              height: 38,
                              child: Text(
                                'Move Down',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  color: canMoveDown
                                      ? theme.MprimaryText
                                      : disabledTextColor,
                                ),
                              ),
                            ),
                          );
                        } else if (skipped) {
                          if (canChangeStatus) {
                            items.add(
                              PopupMenuItem<String>(
                                value: 'pending',
                                height: 38,
                                child: Text(
                                  'Mark as pending',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w400,
                                    color: theme.MprimaryText,
                                  ),
                                ),
                              ),
                            );
                          }
                          items.add(
                            PopupMenuItem<String>(
                              value: 'move_up',
                              enabled: canMoveUp,
                              height: 38,
                              child: Text(
                                'Move Up',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  color: canMoveUp
                                      ? theme.MprimaryText
                                      : disabledTextColor,
                                ),
                              ),
                            ),
                          );
                          items.add(
                            PopupMenuItem<String>(
                              value: 'move_down',
                              enabled: canMoveDown,
                              height: 38,
                              child: Text(
                                'Move Down',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  color: canMoveDown
                                      ? theme.MprimaryText
                                      : disabledTextColor,
                                ),
                              ),
                            ),
                          );
                        } else {
                          // Pending todo
                          if (canChangeStatus) {
                            items.add(
                              PopupMenuItem<String>(
                                value: 'completed',
                                height: 38,
                                child: Text(
                                  'Mark as completed',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w400,
                                    color: theme.MprimaryText,
                                  ),
                                ),
                              ),
                            );
                            items.add(
                              PopupMenuItem<String>(
                                value: 'skip',
                                height: 38,
                                child: Text(
                                  'Skip To-Do',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w400,
                                    color: theme.MprimaryText,
                                  ),
                                ),
                              ),
                            );
                          }
                          items.add(
                            PopupMenuItem<String>(
                              value: 'move_up',
                              enabled: canMoveUp,
                              height: 38,
                              child: Text(
                                'Move Up',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  color: canMoveUp
                                      ? theme.MprimaryText
                                      : disabledTextColor,
                                ),
                              ),
                            ),
                          );
                          items.add(
                            PopupMenuItem<String>(
                              value: 'move_down',
                              enabled: canMoveDown,
                              height: 38,
                              child: Text(
                                'Move Down',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w400,
                                  color: canMoveDown
                                      ? theme.MprimaryText
                                      : disabledTextColor,
                                ),
                              ),
                            ),
                          );
                        }

                        items.add(const PopupMenuDivider(height: 1));
                        items.add(
                          const PopupMenuItem<String>(
                            value: 'delete',
                            height: 38,
                            child: Text(
                              'Delete To-Do',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                                color: Color(0xFFDC2626),
                              ),
                            ),
                          ),
                        );
                        return items;
                      },
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteTodo(
    BuildContext context,
    JobDetailsController c,
    List<Map<String, dynamic>> allTodos,
    int index,
  ) {
    final theme = ThemeConfig(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.McardBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Delete To-Do',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: theme.MprimaryText,
          ),
        ),
        content: Text(
          'Are you sure you want to delete this To-Do?',
          style: TextStyle(fontSize: 13, color: theme.MsecondaryText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              'Cancel',
              style: TextStyle(color: theme.MsecondaryText),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              final updated = List<Map<String, dynamic>>.from(allTodos)
                ..removeAt(index);
              _saveTodos(c, updated);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showSkipReasonDialog(
    BuildContext context,
    JobDetailsController c,
    List<Map<String, dynamic>> allTodos,
    int index,
    Map<String, dynamic> todo,
  ) {
    final TextEditingController reasonCtrl = TextEditingController(
      text: (todo['skipReason'] ?? todo['skippedReason'] ?? '').toString(),
    );

    String? errorMessage;

    showDialog(
      context: context,
      builder: (ctx) {
        final theme = ThemeConfig(ctx);
        final isSiteVisit = c.jobData.value?.isSiteVisit == true;
        final primaryActionColor = isSiteVisit
            ? (theme.isDarkMode ? const Color(0xFFD8B4FE) : const Color(0xFF9333EA))
            : (theme.isDarkMode ? const Color(0xFF93C5FD) : primary);
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return AlertDialog(
              backgroundColor: theme.McardBackground,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              title: Text(
                'Skip this To-Do task?',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: theme.MprimaryText,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "This task will be marked as skipped and won't count toward completion.",
                    style: TextStyle(fontSize: 13, color: theme.MsecondaryText),
                  ),
                  14.height,
                  TextField(
                    controller: reasonCtrl,
                    maxLines: 2,
                    maxLength: 500,
                    onChanged: (val) {
                      if (errorMessage != null && val.trim().isNotEmpty) {
                        setModalState(() {
                          errorMessage = null;
                        });
                      }
                    },
                    decoration: InputDecoration(
                      hintText: "Reason for skipping (required)...",
                      hintStyle: TextStyle(
                        color: theme.MsecondaryText,
                        fontSize: 13,
                      ),
                      errorText: errorMessage,
                      errorStyle: const TextStyle(
                        fontSize: 12,
                        color: Colors.red,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: theme.MstrokeColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                          color: errorMessage != null
                              ? Colors.red
                              : theme.MstrokeColor,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: const BorderRadius.all(
                          Radius.circular(8),
                        ),
                        borderSide: BorderSide(
                          color: errorMessage != null
                              ? Colors.red
                              : primaryActionColor,
                        ),
                      ),
                    ),
                    style: TextStyle(fontSize: 13, color: theme.MprimaryText),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(
                    'Cancel',
                    style: TextStyle(color: theme.MsecondaryText),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    final reason = reasonCtrl.text.trim();
                    if (reason.isEmpty) {
                      setModalState(() {
                        errorMessage = "Reason is required to skip this task";
                      });
                      return;
                    }
                    final currentUserId = AppPreferences.getUserId();
                    final updated = List<Map<String, dynamic>>.from(allTodos);
                    updated[index] = {
                      ...todo,
                      'skipped': true,
                      'completed': false,
                      'status': 'skipped',
                      'skippedReason': reason,
                      'skipReason': reason,
                      'skippedByName': AppPreferences.getDisplayName() ?? '',
                      'skippedBy': currentUserId ?? '',
                      'skippedAt': DateTime.now().toIso8601String(),
                      'completedAt': null,
                      'completedBy': null,
                      'completedByName': null,
                    };
                    _saveTodos(c, updated);
                    Navigator.pop(ctx);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.isDarkMode
                        ? const Color(0xFFD97706)
                        : Colors.orange,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'Skip Todo',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ── Save todos to Firestore via controller ────────────────────────────
  void _saveTodos(
    JobDetailsController c,
    List<Map<String, dynamic>> updatedTodos,
  ) {
    c.updateTodos(updatedTodos);
  }

  // ── Add Todo Bottom Sheet ─────────────────────────────────────────────
  void _showAddTodoSheet(
    BuildContext context,
    JobDetailsController c,
    List<Map<String, dynamic>> currentTodos,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) =>
          _AddTodoSheet(controller: c, currentTodos: currentTodos),
    );
  }

  void _handleCopyQuoteItems(
    BuildContext context,
    JobDetailsController c,
    List<Map<String, dynamic>> currentTodos,
  ) {
    int lineItemsFound = c.jobTasks.where((t) {
      final name = (t['name'] ?? '').toString().trim();
      return name.isNotEmpty;
    }).length;
    int willBeCopied = lineItemsFound;

    if (willBeCopied > 0) {
      final isSiteVisit = c.jobData.value?.isSiteVisit == true;
      showCopyQuoteItemsDialog(
        context: context,
        lineItemsFound: lineItemsFound,
        willBeCopied: willBeCopied,
        existingTodosCount: currentTodos.length,
        primaryColor: isSiteVisit ? const Color(0xFF9333EA) : primary,
        onConfirm: (bool replace) {
          int copied = 0;
          List<Map<String, dynamic>> newTodos = [];
          for (var t in c.jobTasks) {
            final name = (t['name'] ?? '').toString().trim();
            final description = (t['description'] ?? '').toString().trim();
            if (name.isNotEmpty) {
              final text = description.isNotEmpty
                  ? '$name - $description'
                  : name;
              newTodos.add({
                'id':
                    DateTime.now().millisecondsSinceEpoch.toString() +
                    copied.toString(),
                'title': text,
                'text': text,
                'description': '',
                'notes': '',
                'priority': '',
                'completed': false,
                'skipped': false,
                'skippedReason': '',
                'status': 'pending',
                'assignees': [],
                'assignedEmployees': [],
                'assignedTo': '',
                'createdAt': DateTime.now().toIso8601String(),
              });
              copied++;
            }
          }
          if (copied > 0) {
            List<Map<String, dynamic>> finalTodos = replace
                ? newTodos
                : [...newTodos, ...currentTodos];
            c.updateTodos(finalTodos);
            Get.snackbar(
              'Success',
              '$copied line item(s) copied to To-Dos',
              snackPosition: SnackPosition.BOTTOM,
              backgroundColor: Colors.green.withValues(alpha: 0.1),
              colorText: Colors.green,
            );
          }
        },
      );
    } else {
      Get.snackbar(
        'No Items',
        'There are no line items with a name in the quote.',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }
}

// ════════════════════════════════════════════════════════════════════════
// Add/Edit Todo Bottom Sheet
// ════════════════════════════════════════════════════════════════════════
class _AddTodoSheet extends StatefulWidget {
  final JobDetailsController controller;
  final List<Map<String, dynamic>> currentTodos;
  final Map<String, dynamic>? initialTodo;
  final int? todoIndex;

  const _AddTodoSheet({
    required this.controller,
    required this.currentTodos,
    this.initialTodo,
    this.todoIndex,
  });

  @override
  State<_AddTodoSheet> createState() => _AddTodoSheetState();
}

class _AddTodoSheetState extends State<_AddTodoSheet> {
  late TextEditingController _titleCtrl;
  late TextEditingController _notesCtrl;
  late List<String> _selectedAssignees;

  @override
  void initState() {
    super.initState();
    final todo = widget.initialTodo;
    String initialTitle = (todo?['title'] ?? todo?['text'] ?? '').toString();
    String initialNotes = (todo?['description'] ?? todo?['notes'] ?? '')
        .toString();
    if (initialNotes.isEmpty && initialTitle.contains('\n')) {
      final firstNewline = initialTitle.indexOf('\n');
      initialNotes = initialTitle.substring(firstNewline).trim();
      initialTitle = initialTitle.substring(0, firstNewline).trim();
    }
    _titleCtrl = TextEditingController(text: initialTitle);
    _notesCtrl = TextEditingController(text: initialNotes);

    final rawAssignees = todo?['assignedEmployees'] ?? todo?['assignees'] ?? [];
    if (rawAssignees is List) {
      _selectedAssignees = List<String>.from(
        rawAssignees
            .map((e) {
              if (e is Map) return (e['id'] ?? '').toString();
              return e.toString();
            })
            .where((id) => id.isNotEmpty),
      );
    } else if (todo?['assignedTo'] != null &&
        todo!['assignedTo'].toString().isNotEmpty) {
      _selectedAssignees = [todo['assignedTo'].toString()];
    } else {
      _selectedAssignees = [];
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final isEditing = widget.initialTodo != null;
    final isSiteVisit = widget.controller.jobData.value?.isSiteVisit == true;
    final primaryActionColor = isSiteVisit ? const Color(0xFF9333EA) : primary;

    return SafeArea(
      top: false,
      child: Container(
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 24,
          bottom:
              MediaQuery.of(context).viewInsets.bottom +
              MediaQuery.of(context).padding.bottom +
              28,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.checklist_rounded,
                        color: primaryActionColor,
                        size: 22,
                      ),
                      10.width,
                      Text(
                        isEditing ? 'Edit Todo' : 'Add New Todo',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ],
                  ),
                  GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Icon(
                      Icons.close,
                      color: theme.MsecondaryText,
                      size: 20,
                    ),
                  ),
                ],
              ),
              20.height,

              // Title
              Text(
                'Title *',
                style: TextStyle(color: theme.MsecondaryText, fontSize: 12),
              ),
              8.height,
              TextField(
                controller: _titleCtrl,
                style: TextStyle(color: theme.MprimaryText),
                decoration: InputDecoration(
                  hintText: 'e.g. Check electrical wiring',
                  hintStyle: TextStyle(
                    color: theme.MsecondaryText,
                    fontSize: 13,
                  ),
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
                    borderSide: BorderSide(color: primaryActionColor),
                  ),
                ),
              ),
              16.height,

              // Notes
              Text(
                'Notes (Optional)',
                style: TextStyle(color: theme.MsecondaryText, fontSize: 12),
              ),
              8.height,
              TextField(
                controller: _notesCtrl,
                maxLines: 3,
                style: TextStyle(color: theme.MprimaryText),
                decoration: InputDecoration(
                  hintText: 'Additional details...',
                  hintStyle: TextStyle(
                    color: theme.MsecondaryText,
                    fontSize: 13,
                  ),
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
                    borderSide: BorderSide(color: primaryActionColor),
                  ),
                ),
              ),
              16.height,

              // Assign Team Members
              Text(
                'Assign Team Members',
                style: TextStyle(color: theme.MsecondaryText, fontSize: 12),
              ),
              10.height,
              Obx(() {
                final assignedIds =
                    widget.controller.jobData.value?.assignedEmployees ?? [];
                final List<Map<String, String>> employeeOptions = [];
                final Set<String> seenIds = {};

                for (final emp in widget.controller.employees) {
                  final empId = (emp['id'] ?? '').toString();
                  if (assignedIds.contains(empId) ||
                      _selectedAssignees.contains(empId)) {
                    if (seenIds.add(empId)) {
                      employeeOptions.add({
                        'id': empId,
                        'name': (emp['fullName'] ?? emp['name'] ?? 'Employee')
                            .toString(),
                      });
                    }
                  }
                }

                if (widget.initialTodo?['assignedEmployees'] is List) {
                  for (final e
                      in (widget.initialTodo!['assignedEmployees'] as List)) {
                    if (e is Map) {
                      final empId = (e['id'] ?? '').toString();
                      final empName = (e['name'] ?? 'Employee').toString();
                      if (empId.isNotEmpty && seenIds.add(empId)) {
                        employeeOptions.add({'id': empId, 'name': empName});
                      }
                    }
                  }
                }

                if (employeeOptions.isEmpty) {
                  return Text(
                    'Please assign employees to this ${isSiteVisit ? 'site visit' : 'job'} under the Details tab first.',
                    style: TextStyle(color: theme.MsecondaryText, fontSize: 12),
                  );
                }
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: employeeOptions.map((emp) {
                    final empId = emp['id']!;
                    final empName = emp['name']!;
                    final isSelected = _selectedAssignees.contains(empId);

                    return FilterChip(
                      avatar: CircleAvatar(
                        backgroundColor: isSelected
                            ? primaryActionColor
                            : (theme.isDarkMode ? Colors.white12 : theme.MstrokeColor),
                        child: Text(
                          empName.isNotEmpty ? empName[0].toUpperCase() : '?',
                          style: TextStyle(
                            fontSize: 10,
                            color: isSelected
                                ? Colors.white
                                : theme.MprimaryText,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      label: Text(empName),
                      selected: isSelected,
                      selectedColor: primaryActionColor.withValues(
                        alpha: theme.isDarkMode ? 0.35 : 0.15,
                      ),
                      checkmarkColor: theme.isDarkMode
                          ? (isSiteVisit ? const Color(0xFFD8B4FE) : const Color(0xFF93C5FD))
                          : primaryActionColor,
                      labelStyle: TextStyle(
                        fontSize: 13,
                        fontWeight: isSelected
                            ? FontWeight.w600
                            : FontWeight.normal,
                        color: isSelected
                            ? (theme.isDarkMode
                                ? (isSiteVisit ? const Color(0xFFD8B4FE) : const Color(0xFF93C5FD))
                                : primaryActionColor)
                            : theme.MprimaryText,
                      ),
                      backgroundColor: theme.McardBackground,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: isSelected
                              ? primaryActionColor
                              : theme.MstrokeColor,
                        ),
                      ),
                      onSelected: (val) {
                        setState(() {
                          if (val) {
                            if (!_selectedAssignees.contains(empId)) {
                              _selectedAssignees.add(empId);
                            }
                          } else {
                            _selectedAssignees.remove(empId);
                          }
                        });
                      },
                    );
                  }).toList(),
                );
              }),
              24.height,

              // Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(color: theme.MstrokeColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: TextStyle(color: theme.MprimaryText),
                      ),
                    ),
                  ),
                  12.width,
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      onPressed: _submit,
                      icon: const Icon(
                        Icons.check,
                        color: Colors.white,
                        size: 16,
                      ),
                      label: Text(
                        isEditing ? 'Save Changes' : 'Add Todo',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryActionColor,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _submit() {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) {
      Get.snackbar(
        'Validation Error',
        'Please enter a task title',
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    final assignedNames = _selectedAssignees
        .map((id) {
          final emp = widget.controller.employees.firstWhereOrNull(
            (e) => e['id'] == id,
          );
          String name = (emp?['fullName'] ?? emp?['name'] ?? '')
              .toString()
              .trim();
          if (name.isEmpty &&
              widget.initialTodo?['assignedEmployees'] is List) {
            final match = (widget.initialTodo!['assignedEmployees'] as List)
                .firstWhereOrNull((e) => e is Map && e['id'] == id);
            if (match != null) name = (match['name'] ?? '').toString().trim();
          }
          return name;
        })
        .where((n) => n.isNotEmpty)
        .toList();

    final isCompleted = widget.initialTodo?['completed'] == true;
    final isSkipped = widget.initialTodo?['skipped'] == true;
    final statusStr = isCompleted
        ? 'completed'
        : (isSkipped ? 'skipped' : 'pending');

    final assignedEmployeeObjects = _selectedAssignees.map((id) {
      final emp = widget.controller.employees.firstWhereOrNull(
        (e) => e['id'] == id,
      );
      String name = (emp?['fullName'] ?? emp?['name'] ?? '').toString().trim();
      if (name.isEmpty && widget.initialTodo?['assignedEmployees'] is List) {
        final match = (widget.initialTodo!['assignedEmployees'] as List)
            .firstWhereOrNull((e) => e is Map && e['id'] == id);
        if (match != null) name = (match['name'] ?? '').toString().trim();
      }
      if (name.isEmpty) name = 'Employee';
      return {'id': id, 'name': name};
    }).toList();

    final newTodo = {
      'id':
          widget.initialTodo?['id'] ??
          DateTime.now().millisecondsSinceEpoch.toString(),
      'text': title,
      'title': title,
      'description': _notesCtrl.text.trim(),
      'notes': _notesCtrl.text.trim(),
      'priority': widget.initialTodo?['priority'] ?? '',
      'assignees': _selectedAssignees,
      'assignedEmployees': assignedEmployeeObjects,
      'assignedTo': assignedNames.isNotEmpty ? assignedNames.join(', ') : '',
      'completed': isCompleted,
      'skipped': isSkipped,
      'skippedReason': widget.initialTodo?['skippedReason'] ?? '',
      'skipReason':
          widget.initialTodo?['skipReason'] ??
          widget.initialTodo?['skippedReason'] ??
          '',
      'status': statusStr,
      'createdAt':
          widget.initialTodo?['createdAt'] ?? DateTime.now().toIso8601String(),
      if (widget.initialTodo?['completedBy'] != null)
        'completedBy': widget.initialTodo!['completedBy'],
      if (widget.initialTodo?['completedByName'] != null)
        'completedByName': widget.initialTodo!['completedByName'],
      if (widget.initialTodo?['completedAt'] != null)
        'completedAt': widget.initialTodo!['completedAt'],
      if (widget.initialTodo?['skippedBy'] != null)
        'skippedBy': widget.initialTodo!['skippedBy'],
      if (widget.initialTodo?['skippedByName'] != null)
        'skippedByName': widget.initialTodo!['skippedByName'],
      if (widget.initialTodo?['skippedAt'] != null)
        'skippedAt': widget.initialTodo!['skippedAt'],
    };

    final updated = List<Map<String, dynamic>>.from(widget.currentTodos);
    if (widget.todoIndex != null && widget.todoIndex! < updated.length) {
      updated[widget.todoIndex!] = newTodo;
    } else {
      updated.insert(0, newTodo);
    }

    widget.controller.updateTodos(updated);
    Navigator.pop(context);
  }
}
