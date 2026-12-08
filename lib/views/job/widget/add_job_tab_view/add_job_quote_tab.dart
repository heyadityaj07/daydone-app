import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/AddJobController.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/model/task_model.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/views/job/widget/dialogs/copy_quote_items_dialog.dart';
import 'package:day_done/widget/check_box.dart';
import 'package:day_done/widget/custom_dropdown.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class AddJobQuoteTab extends GetView<AddJobController> {
  const AddJobQuoteTab({super.key});

  Widget _buildSectionLabel(String text, ThemeConfig theme) {
    return Text(
      text,
      style: AppStyle.tx14W4001111.copyWith(
        color: theme.MprimaryText,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _buildQuoteModeCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required bool isSelected,
    required ThemeConfig theme,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? primary : theme.MstrokeColor,
            width: isSelected ? 2 : 1,
          ),
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? primary : theme.MsecondaryText,
              size: 20,
            ),
            16.width,
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected
                    ? primary.withOpacity(0.1)
                    : theme.MsecondaryText.withOpacity(0.05),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: isSelected ? primary : theme.MsecondaryText,
                size: 20,
              ),
            ),
            16.width,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppStyle.tx14W4001111.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: theme.MprimaryText,
                    ),
                  ),
                  4.height,
                  Text(
                    subtitle,
                    style: AppStyle.tx14W4001111.copyWith(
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

  void _showTemplatePicker(BuildContext context, ThemeConfig theme) {
    String searchQuery = '';
    String selectedCategory = 'All Categories';
    final Set<String> selectedTemplateIds = {};

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final templates = controller.taskTemplates;

          final Set<String> categorySet = {'All Categories'};
          for (var t in templates) {
            final cat = (t['category'] ?? '').toString().trim();
            if (cat.isNotEmpty) categorySet.add(cat);
          }
          final categories = categorySet.toList();

          final filtered = templates.where((t) {
            final name = (t['name'] ?? '').toString().toLowerCase();
            final desc = (t['description'] ?? '').toString().toLowerCase();
            final cat = (t['category'] ?? '').toString();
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
                        borderSide: const BorderSide(
                          color: primary,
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
                          decoration: InputDecoration(
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide(color: theme.MstrokeColor),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: primary,
                                width: 1.5,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                color: primary,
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
                  child: controller.isLoading.value && templates.isEmpty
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
                            final tid = t['id'] as String? ?? i.toString();
                            final tname = (t['name'] ?? '').toString().trim();
                            final isSelected = selectedTemplateIds.contains(
                              tid,
                            );

                            final rawTags = t['tags'];
                            final List<String> tags = rawTags is List
                                ? rawTags.map((e) => e.toString()).toList()
                                : rawTags is String && rawTags.isNotEmpty
                                ? [rawTags]
                                : [];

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
                                      ? primary.withOpacity(0.05)
                                      : theme.McardBackground,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isSelected
                                        ? primary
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
                                                        color:
                                                            theme.MprimaryText,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                ),
                                              ),
                                              if (t['price'] != null)
                                                Container(
                                                  margin: const EdgeInsets.only(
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
                                                    '£${(t['price'] as num).toStringAsFixed(2)}',
                                                    style: const TextStyle(
                                                      color: Color(0xFF16A34A),
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          if ((t['description'] ?? '')
                                              .toString()
                                              .isNotEmpty) ...[
                                            4.height,
                                            Text(
                                              t['description'].toString(),
                                              style: AppStyle.tx14W4001111
                                                  .copyWith(
                                                    color: theme.MsecondaryText,
                                                    fontSize: 12,
                                                  ),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ],
                                          if (tags.isNotEmpty) ...[
                                            6.height,
                                            Wrap(
                                              spacing: 6,
                                              children: tags
                                                  .map(
                                                    (tag) => Container(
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
                                                        tag,
                                                        style: AppStyle
                                                            .tx14W4001111
                                                            .copyWith(
                                                              fontSize: 11,
                                                              color: theme
                                                                  .MsecondaryText,
                                                            ),
                                                      ),
                                                    ),
                                                  )
                                                  .toList(),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    8.width,
                                    if (isSelected)
                                      Icon(
                                        Icons.check_circle,
                                        color: primary,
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
                                  for (final id in selectedTemplateIds) {
                                    final selected = filtered.firstWhere(
                                      (t) => (t['id'] ?? '') == id,
                                      orElse: () => {},
                                    );
                                    if (selected.isEmpty) continue;

                                    controller.tasks.add(
                                      JobTask(
                                        name: selected['name'] ?? '',
                                        description:
                                            selected['description'] ?? '',
                                        price: (selected['price'] is String)
                                            ? (double.tryParse(
                                                    selected['price'],
                                                  ) ??
                                                  0.0)
                                            : (selected['price'] as num? ?? 0.0)
                                                  .toDouble(),
                                        quantity: 1,
                                        // The web template flow leaves this blank
                                        // so the effective job VAT default is used.
                                        vatRate: null,
                                      ),
                                    );
                                  }

                                  if (controller.tasks.length > 1 &&
                                      controller.tasks[0].name.isEmpty &&
                                      controller.tasks[0].price == 0) {
                                    controller.tasks.removeAt(0);
                                  }

                                  controller.calculateTotals();
                                  Navigator.of(ctx).pop();
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: selectedTemplateIds.isEmpty
                                ? theme.MsecondaryBackground
                                : primary,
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

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Obx(() {
      final showQuoteUI = controller.hasQuote.value;

      if (!showQuoteUI) {
        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 20),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
            decoration: BoxDecoration(
              color: theme.McardBackground,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: theme.MstrokeColor),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: theme.MsecondaryText.withOpacity(0.05),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.description_outlined,
                    color: theme.MsecondaryText.withOpacity(0.5),
                    size: 40,
                  ),
                ),
                20.height,
                Text(
                  'No Quote Created',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: theme.MprimaryText,
                  ),
                ),
                8.height,
                Text(
                  'Create a quote to add line items, payment terms, and send to your customer.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: theme.MsecondaryText,
                    height: 1.5,
                  ),
                ),
                24.height,
                ElevatedButton(
                  onPressed: () {
                    controller.hasQuote.value = true;
                    controller.quoteMode.value = "send";
                    controller.sendQuote.value = false;
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text(
                    'Create Quote',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      return Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ─── 1. Line Items Section ──────────────────────────────
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: theme.McardBackground,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.MstrokeColor),
              ),
              padding: const EdgeInsets.all(16),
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
                            color: theme.MsecondaryText,
                            size: 20,
                          ),
                          8.width,
                          Text(
                            "Line Items",
                            style: AppStyle.tx14W4001111.copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: theme.MprimaryText,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Wrap(
                          alignment: WrapAlignment.end,
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            GestureDetector(
                              onTap: () => _showTemplatePicker(context, theme),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.green.withOpacity(0.05),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.green),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.file_copy_outlined,
                                      size: 14,
                                      color: Colors.green,
                                    ),
                                    6.width,
                                    const Text(
                                      "Use Templates",
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.green,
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
                                      const Icon(
                                        Icons.description_outlined,
                                        size: 16,
                                        color: Color(0xFF16A34A),
                                      ),
                                      8.width,
                                      Text(
                                        'Manage Line Item Templates',
                                        style: TextStyle(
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
                                      const Icon(
                                        Icons.view_quilt_outlined,
                                        size: 16,
                                        color: Color(0xFF9333EA),
                                      ),
                                      8.width,
                                      Text(
                                        'Manage Quote Templates',
                                        style: TextStyle(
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
                                  color: Colors.blue.withOpacity(0.05),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.blue),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.settings_outlined,
                                      size: 14,
                                      color: Colors.blue,
                                    ),
                                    6.width,
                                    const Text(
                                      "Manage Templates",
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.blue,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    2.width,
                                    const Icon(
                                      Icons.keyboard_arrow_down,
                                      size: 14,
                                      color: Colors.blue,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            PopupMenuButton<String>(
                              color: theme.McardBackground,
                              onSelected: (value) {
                                if (value == 'mandatory') {
                                  bool allMandatory = controller.tasks.every(
                                    (t) => t.isMandatory,
                                  );
                                  for (var t in controller.tasks) {
                                    t.isMandatory = !allMandatory;
                                  }
                                  controller.tasks.refresh();
                                } else if (value == 'pricing') {
                                  bool allPricing = controller.tasks.every(
                                    (t) => t.showLinePricing,
                                  );
                                  for (var t in controller.tasks) {
                                    t.showLinePricing = !allPricing;
                                  }
                                  controller.tasks.refresh();
                                } else if (value == 'copy') {
                                  int lineItemsFound = controller.tasks
                                      .where((t) => t.name.trim().isNotEmpty)
                                      .length;
                                  int willBeCopied = lineItemsFound;
                                  if (willBeCopied > 0) {
                                    showCopyQuoteItemsDialog(
                                      context: context,
                                      lineItemsFound: lineItemsFound,
                                      willBeCopied: willBeCopied,
                                      existingTodosCount:
                                          controller.todos.length,
                                      onConfirm: (bool replace) {
                                        if (replace) {
                                          controller.todos.clear();
                                        }
                                        int copied = 0;
                                        for (var t in controller.tasks) {
                                          if (t.name.trim().isNotEmpty) {
                                            controller.todos.add(
                                              TodoItem(
                                                text: t.description.isNotEmpty
                                                    ? '${t.name} - ${t.description}'
                                                    : t.name,
                                                completed: false,
                                                skipped: false,
                                              ),
                                            );
                                            copied++;
                                          }
                                        }
                                        if (copied > 0) {
                                          Get.snackbar(
                                            'Success',
                                            '$copied line item(s) copied to To-Dos',
                                            snackPosition: SnackPosition.BOTTOM,
                                            backgroundColor: Colors.green
                                                .withOpacity(0.1),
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
                                      value: 'mandatory',
                                      child: Text(
                                        'All Line Items Mandatory',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: theme.MprimaryText,
                                        ),
                                      ),
                                    ),
                                    PopupMenuItem<String>(
                                      value: 'pricing',
                                      child: Text(
                                        'Show Pricing For All Line Items',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: theme.MprimaryText,
                                        ),
                                      ),
                                    ),
                                    const PopupMenuDivider(),
                                    PopupMenuItem<String>(
                                      value: 'copy',
                                      enabled: controller.tasks.any(
                                        (t) => t.name.trim().isNotEmpty,
                                      ),
                                      child: Text(
                                        'Copy Line Items → To-Dos',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color:
                                              controller.tasks.any(
                                                (t) => t.name.trim().isNotEmpty,
                                              )
                                              ? Colors.blue
                                              : Colors.grey,
                                        ),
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
                                      "Line Item Actions",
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
                      ),
                    ],
                  ),
                  16.height,
                  Obx(
                    () => ReorderableListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      buildDefaultDragHandles: false,
                      onReorder: (oldIndex, newIndex) {
                        if (oldIndex < newIndex) newIndex -= 1;
                        final item = controller.tasks.removeAt(oldIndex);
                        controller.tasks.insert(newIndex, item);
                      },
                      itemCount: controller.tasks.length,
                      itemBuilder: (context, index) {
                        return Container(
                          key: ObjectKey(controller.tasks[index]),
                          child: _LineItemWidget(
                            index: index,
                            theme: theme,
                            controller: controller,
                          ),
                        );
                      },
                    ),
                  ),
                  16.height,
                  Center(
                    child: GestureDetector(
                      onTap: () => controller.addTask(),
                      child: Text(
                        "Add another line item",
                        style: AppStyle.tx14W4001111.copyWith(
                          fontSize: 14,
                          color: primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  16.height,
                  const Divider(),
                  8.height,
                  Obx(() {
                    final subtotal = controller.subtotal.value;
                    final vatAmount = controller.vatAmount.value;
                    final total = controller.totalAmount.value;
                    final showVat =
                        controller.vatEnabled.value &&
                        !controller.selectedCustomerVatExempt.value;

                    return Column(
                      children: [
                        if (showVat) ...[
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "Subtotal",
                                style: AppStyle.tx14W4001111.copyWith(
                                  color: theme.MsecondaryText,
                                ),
                              ),
                              Text(
                                "£${subtotal.toStringAsFixed(2)}",
                                style: AppStyle.tx14W4001111.copyWith(
                                  color: theme.MprimaryText,
                                ),
                              ),
                            ],
                          ),
                          4.height,
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                "VAT",
                                style: AppStyle.tx14W4001111.copyWith(
                                  color: theme.MsecondaryText,
                                ),
                              ),
                              Text(
                                "£${vatAmount.toStringAsFixed(2)}",
                                style: AppStyle.tx14W4001111.copyWith(
                                  color: theme.MprimaryText,
                                ),
                              ),
                            ],
                          ),
                          8.height,
                        ],
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Total",
                              style: AppStyle.tx14W4001111.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: theme.MprimaryText,
                              ),
                            ),
                            Text(
                              "£${total.toStringAsFixed(2)}",
                              style: AppStyle.tx14W4001111.copyWith(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: primary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  }),
                ],
              ),
            ),
            20.height,

            // ─── 3. Waste Management Section ────────────────────────
            Obx(() {
              if (!controller.wasteManagementEnabled.value) {
                return const SizedBox.shrink();
              }
              return Column(
                children: [
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: theme.McardBackground,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: theme.MstrokeColor),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.recycling_outlined,
                              color: theme.MsecondaryText,
                              size: 20,
                            ),
                            8.width,
                            Text(
                              "Waste Management",
                              style: AppStyle.tx14W4001111.copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.bold,
                                color: theme.MprimaryText,
                              ),
                            ),
                          ],
                        ),
                        12.height,
                        Row(
                          children: [
                            Obx(
                              () => CustomCheckBox(
                                isChecked:
                                    controller.requiresWasteManagement.value,
                                onTap: () =>
                                    controller.requiresWasteManagement.value =
                                        !controller
                                            .requiresWasteManagement
                                            .value,
                              ),
                            ),
                            12.width,
                            Expanded(
                              child: Text(
                                "Does this job require Waste Management?",
                                style: AppStyle.tx14W4001111.copyWith(
                                  fontSize: 13,
                                  color: theme.MprimaryText,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                        8.height,
                        Padding(
                          padding: const EdgeInsets.only(left: 32),
                          child: Text(
                            "If checked, a Waste Management tab will be available for tracking waste details.",
                            style: AppStyle.tx14W4001111.copyWith(
                              fontSize: 11,
                              color: theme.MsecondaryText,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  20.height,
                ],
              );
            }),

            // ─── 3.5 Quote Settings ───
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: theme.McardBackground,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: theme.MstrokeColor),
              ),
              padding: const EdgeInsets.all(16),
              margin: const EdgeInsets.only(bottom: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionLabel("Quote Settings", theme),
                  12.height,
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: theme.isDarkMode
                          ? const Color(0xFF1E3A8A).withOpacity(0.2)
                          : const Color(0xFFEFF6FF), // blue-50
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: theme.isDarkMode
                            ? const Color(0xFF3B82F6).withOpacity(0.4)
                            : const Color(0xFFBFDBFE), // blue-200
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.info_outline,
                            color: theme.isDarkMode
                                ? const Color(0xFF60A5FA)
                                : const Color(0xFF3B82F6), // blue-500
                            size: 18,
                          ),
                        ),
                        12.width,
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Quotation Sending",
                                style: AppStyle.tx14W4001111.copyWith(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: theme.isDarkMode
                                      ? const Color(0xFF60A5FA)
                                      : const Color(0xFF1E40AF), // blue-800
                                ),
                              ),
                              4.height,
                              Text(
                                "When your quotation is ready, use Job Actions -> Send Quotation to send it to your customer.",
                                style: AppStyle.tx14W4001111.copyWith(
                                  fontSize: 12,
                                  color: theme.isDarkMode
                                      ? const Color(0xFF93C5FD)
                                      : const Color(0xFF1E3A8A), // blue-900
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // ─── 4. Payment Terms & Payment Methods (Responsive) ───
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth > 600;
                final paymentTermsCard = Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: theme.McardBackground,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: theme.MstrokeColor),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Obx(
                        () => CustomDropdownField(
                          label: "Payment Terms *",
                          items: const [
                            "due_on_completion",
                            "deposit_10",
                            "deposit_50",
                            "custom",
                          ],
                          itemLabelBuilder: (val) {
                            switch (val) {
                              case 'deposit_10':
                                return "10% Advance, 90% on Completion";
                              case 'deposit_50':
                                return "50% Advance, 50% on Completion";
                              case 'custom':
                                return "Custom";
                              default:
                                return "Due on Completion";
                            }
                          },
                          value: controller.selectedPaymentTerm.value,
                          onChanged: (val) =>
                              controller.selectedPaymentTerm.value =
                                  val ?? "due_on_completion",
                        ),
                      ),
                      Obx(() {
                        if (controller.selectedPaymentTerm.value == 'custom') {
                          final customDeposit =
                              controller.customDepositPercentage.value;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              16.height,
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Deposit $customDeposit%',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                  Text(
                                    'Outstanding ${100 - customDeposit}%',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                ],
                              ),
                              SliderTheme(
                                data: SliderThemeData(
                                  trackHeight: 4,
                                  activeTrackColor: primary,
                                  inactiveTrackColor: theme.MstrokeColor,
                                  thumbColor: primary,
                                ),
                                child: Slider(
                                  value: customDeposit.toDouble(),
                                  min: 5,
                                  max: 95,
                                  divisions: 18,
                                  onChanged: (val) {
                                    controller.customDepositPercentage.value =
                                        val.toInt();
                                  },
                                ),
                              ),
                              Text(
                                '$customDeposit% deposit, ${100 - customDeposit}% due on completion',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                            ],
                          );
                        }
                        return const SizedBox.shrink();
                      }),
                    ],
                  ),
                );

                final paymentMethodsCard = Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: theme.McardBackground,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: theme.MstrokeColor),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionLabel("Allowed Payment Methods *", theme),
                      8.height,
                      Obx(
                        () => Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children:
                              [
                                {
                                  'id': 'bank_transfer',
                                  'label': 'Bank Transfer',
                                },
                                {'id': 'cash', 'label': 'Cash Payment'},
                                {
                                  'id': 'online_payment',
                                  'label': 'Online Payment',
                                },
                              ].map((method) {
                                bool selected = controller.allowedPaymentMethods
                                    .contains(method['id']);
                                return GestureDetector(
                                  onTap: () => controller.togglePaymentMethod(
                                    method['id']!,
                                  ),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? Colors.green.withOpacity(0.1)
                                          : theme.MsecondaryBackground,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: selected
                                            ? Colors.green
                                            : theme.MstrokeColor,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (selected) ...[
                                          const Icon(
                                            Icons.check,
                                            size: 14,
                                            color: Colors.green,
                                          ),
                                          6.width,
                                        ],
                                        Text(
                                          method['label']!,
                                          style: AppStyle.tx14W4001111.copyWith(
                                            fontSize: 12,
                                            color: selected
                                                ? Colors.green
                                                : theme.MprimaryText,
                                            fontWeight: selected
                                                ? FontWeight.bold
                                                : FontWeight.normal,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              }).toList(),
                        ),
                      ),
                    ],
                  ),
                );

                if (isWide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: paymentTermsCard),
                      16.width,
                      Expanded(child: paymentMethodsCard),
                    ],
                  );
                } else {
                  return Column(
                    children: [paymentTermsCard, 16.height, paymentMethodsCard],
                  );
                }
              },
            ),
            Obx(() {
              if (controller.wasteManagementEnabled.value == true) {
                return Column(
                  children: [
                    20.height,
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: theme.McardBackground,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: theme.MstrokeColor),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: GestureDetector(
                        onTap: () {
                          controller.requiresWasteManagement.value =
                              !controller.requiresWasteManagement.value;
                        },
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: Checkbox(
                                value: controller.requiresWasteManagement.value,
                                onChanged: (val) {
                                  controller.requiresWasteManagement.value =
                                      val ?? false;
                                },
                                activeColor: primary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ),
                            10.width,
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Requires Waste Management",
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                  2.height,
                                  Text(
                                    "If enabled, waste management details can be recorded for this job.",
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: theme.MsecondaryText,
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
                );
              }
              return const SizedBox.shrink();
            }),
            20.height,

            // ─── 5. Estimated Total Card ──────────────────────────
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: theme.isDarkMode
                    ? Colors.blue.withOpacity(0.1)
                    : const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.MstrokeColor),
              ),
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Estimated Total",
                    style: AppStyle.tx14W4001111.copyWith(
                      color: theme.MsecondaryText,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Obx(
                    () => Text(
                      "£${controller.totalAmount.value.toStringAsFixed(2)}",
                      style: AppStyle.tx14W4001111.copyWith(
                        color: const Color(0xFF1E5DE7),
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // ─── 6. Terms & Conditions Card ─────────────────────────
            Obx(() {
              if (!controller.includeTerms.value) {
                return const SizedBox.shrink();
              }
              return Column(
                children: [
                  20.height,
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: theme.McardBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.MstrokeColor),
                    ),
                    child: Theme(
                      data: Theme.of(
                        context,
                      ).copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        initiallyExpanded: true,
                        iconColor: const Color(0xFF1E40AF), // blue-800
                        collapsedIconColor: theme.MsecondaryText,
                        title: Row(
                          children: [
                            Icon(
                              Icons.description_outlined,
                              size: 18,
                              color: theme.MprimaryText,
                            ),
                            8.width,
                            Text(
                              "Terms & Conditions",
                              style: AppStyle.tx14W4001111.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: theme.MprimaryText,
                              ),
                            ),
                          ],
                        ),
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              border: Border(
                                top: BorderSide(color: theme.MstrokeColor),
                              ),
                            ),
                            child: Text(
                              "# DayDone - Terms & Conditionssss\n\n"
                              "**Last Updated:** July 11, 2026\n\n"
                              "## 1. Acceptance of Terms\n\n"
                              "By accessing or using the DayDone application (\"App\"), you agree to be bound by these Terms & Conditions. If you do not agree with these terms, please do not use the App.\n\n"
                              "## 2. User Accounts\n\n"
                              "* You are responsible for maintaining the confidentiality of your account credentials.\n"
                              "* You agree to provide accurate and up-to-date information.\n"
                              "* You are responsible for all activities that occur under your account.\n\n"
                              "## 3. Use of the App\n\n"
                              "You agree to use DayDone only for lawful purposes. You must not:\n",
                              style: AppStyle.tx14W4001111.copyWith(
                                fontSize: 13,
                                color: theme.MprimaryText,
                                height: 1.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      );
    });
  }
}

// ═══════════════════════════════════════════════════════
// Separate StatefulWidget for each line item
// ═══════════════════════════════════════════════════════
class _LineItemWidget extends StatefulWidget {
  final int index;
  final ThemeConfig theme;
  final AddJobController controller;

  const _LineItemWidget({
    super.key,
    required this.index,
    required this.theme,
    required this.controller,
  });

  @override
  State<_LineItemWidget> createState() => _LineItemWidgetState();
}

class _LineItemWidgetState extends State<_LineItemWidget> {
  late TextEditingController _nameCtrl;
  late TextEditingController _descCtrl;
  late TextEditingController _categoryCtrl;
  late TextEditingController _qtyCtrl;
  late TextEditingController _priceCtrl;
  late TextEditingController _vatRateCtrl;
  Worker? _vatRateWorker;
  late bool _usesDefaultVatRate;
  bool _applyingDefaultVatRate = false;

  AddJobController get ctrl => widget.controller;
  ThemeConfig get theme => widget.theme;
  int get index => widget.index;

  @override
  void initState() {
    super.initState();
    final task = ctrl.tasks[index];

    _nameCtrl = TextEditingController(text: task.name);
    _descCtrl = TextEditingController(text: task.description);
    _categoryCtrl = TextEditingController(text: task.category);

    final isNew = task.name.isEmpty && task.price == 0;
    _qtyCtrl = TextEditingController(
      text: isNew ? "" : task.quantity.toString(),
    );
    _priceCtrl = TextEditingController(
      text: isNew ? "" : task.price.toStringAsFixed(2),
    );
    _usesDefaultVatRate = task.vatRate == null;
    final initialVatRate = task.vatRate ?? ctrl.defaultVatRate.value;
    _vatRateCtrl = TextEditingController(text: initialVatRate.toString());

    _nameCtrl.addListener(_syncName);
    _descCtrl.addListener(_syncDesc);
    _categoryCtrl.addListener(_syncCategory);
    _qtyCtrl.addListener(_syncQty);
    _priceCtrl.addListener(_syncPrice);
    _vatRateCtrl.addListener(_syncVatRate);
    _vatRateWorker = ever<double>(ctrl.defaultVatRate, _applyDefaultVatRate);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _applyDefaultVatRate(initialVatRate);
      }
    });
  }

  void _applyDefaultVatRate(double rate) {
    if (!_usesDefaultVatRate || index >= ctrl.tasks.length) return;
    _applyingDefaultVatRate = true;
    _vatRateCtrl.text = rate.toString();
    _applyingDefaultVatRate = false;
    ctrl.tasks[index].vatRate = rate;
    ctrl.calculateTotals();
  }

  void _syncName() {
    if (index < ctrl.tasks.length) {
      ctrl.tasks[index].name = _nameCtrl.text;
    }
  }

  void _syncDesc() {
    if (index < ctrl.tasks.length) {
      ctrl.tasks[index].description = _descCtrl.text;
      if (mounted) setState(() {});
    }
  }

  void _syncCategory() {
    if (index < ctrl.tasks.length) {
      ctrl.tasks[index].category = _categoryCtrl.text;
    }
  }

  void _syncQty() {
    if (index < ctrl.tasks.length) {
      ctrl.tasks[index].quantity = double.tryParse(_qtyCtrl.text) ?? 1.0;
      ctrl.calculateTotals();
      if (mounted) setState(() {});
    }
  }

  void _syncPrice() {
    if (index < ctrl.tasks.length) {
      ctrl.tasks[index].price = double.tryParse(_priceCtrl.text) ?? 0.0;
      ctrl.calculateTotals();
      if (mounted) setState(() {});
    }
  }

  void _syncVatRate() {
    if (index < ctrl.tasks.length) {
      if (!_applyingDefaultVatRate) _usesDefaultVatRate = false;
      ctrl.tasks[index].vatRate = double.tryParse(_vatRateCtrl.text) ?? 0.0;
      ctrl.calculateTotals();
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    _nameCtrl.removeListener(_syncName);
    _descCtrl.removeListener(_syncDesc);
    _categoryCtrl.removeListener(_syncCategory);
    _qtyCtrl.removeListener(_syncQty);
    _priceCtrl.removeListener(_syncPrice);
    _vatRateCtrl.removeListener(_syncVatRate);
    _vatRateWorker?.dispose();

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
    if (index >= ctrl.tasks.length) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Line Item #${index + 1}",
                  style: AppStyle.tx14W4001111.copyWith(
                    fontSize: 12,
                    color: theme.MsecondaryText,
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ReorderableDragStartListener(
                      index: index,
                      child: Icon(
                        Icons.drag_indicator,
                        size: 20,
                        color: theme.MsecondaryText,
                      ),
                    ),
                    if (ctrl.tasks.length > 1) ...[
                      12.width,
                      GestureDetector(
                        onTap: () => ctrl.removeTask(index),
                        child: Icon(Icons.close, size: 16, color: errorRed),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Line Item Name",
                  style: AppStyle.tx14W4001111.copyWith(
                    color: theme.MprimaryText,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                4.height,
                TextField(
                  controller: _nameCtrl,
                  maxLength: 50,
                  style: AppStyle.tx14W4001111.copyWith(
                    color: theme.MprimaryText,
                  ),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: "e.g., Fit Socket",
                    hintStyle: AppStyle.tx14W4001111.copyWith(
                      color: theme.MsecondaryText,
                    ),
                    filled: true,
                    fillColor: theme.McardBackground,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: theme.MstrokeColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: primary),
                    ),
                  ),
                ),
                8.height,
                Text(
                  "Description (Optional)",
                  style: AppStyle.tx14W4001111.copyWith(
                    color: theme.MsecondaryText,
                    fontSize: 12,
                  ),
                ),
                4.height,
                TextField(
                  controller: _descCtrl,
                  maxLines: null,
                  maxLength: 3000,
                  style: AppStyle.tx14W4001111.copyWith(
                    fontSize: 13,
                    color: theme.MprimaryText,
                  ),
                  decoration: InputDecoration(
                    hintText: "Additional details for the quote...",
                    hintStyle: AppStyle.tx14W4001111.copyWith(
                      color: theme.MsecondaryText,
                    ),
                    counterText: '${_descCtrl.text.length}/3000',
                    counterStyle: TextStyle(
                      fontSize: 10,
                      color: _descCtrl.text.length >= 3000
                          ? Colors.red
                          : theme.MsecondaryText,
                    ),
                    filled: true,
                    fillColor: theme.McardBackground,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: theme.MstrokeColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: primary),
                    ),
                  ),
                ),
                12.height,
                Text(
                  "Category",
                  style: AppStyle.tx14W4001111.copyWith(
                    color: theme.MsecondaryText,
                    fontSize: 12,
                  ),
                ),
                4.height,
                TextField(
                  textCapitalization: TextCapitalization.sentences,
                  controller: _categoryCtrl,
                  maxLength: 50,
                  style: AppStyle.tx14W4001111.copyWith(
                    fontSize: 13,
                    color: theme.MprimaryText,
                  ),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: 'e.g., End of Tenancy',
                    hintStyle: AppStyle.tx14W4001111.copyWith(
                      color: theme.MsecondaryText,
                    ),
                    filled: true,
                    fillColor: theme.McardBackground,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: theme.MstrokeColor),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: primary),
                    ),
                  ),
                ),
                12.height,
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Qty",
                            style: AppStyle.tx14W4001111.copyWith(
                              color: theme.MprimaryText,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          4.height,
                          TextField(
                            controller: _qtyCtrl,
                            style: AppStyle.tx14W4001111.copyWith(
                              color: theme.MprimaryText,
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d*'),
                              ),
                            ],
                            textInputAction: TextInputAction.done,
                            decoration: InputDecoration(
                              hintText: "1.0",
                              hintStyle: AppStyle.tx14W4001111.copyWith(
                                color: theme.MsecondaryText,
                              ),
                              filled: true,
                              fillColor: theme.McardBackground,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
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
                      ),
                    ),
                    12.width,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Obx(
                            () => Text(
                              "Unit Price${ctrl.vatEnabled.value ? (ctrl.pricesIncludeVAT.value ? " (inc VAT)" : " (ex VAT)") : ""}",
                              style: AppStyle.tx14W4001111.copyWith(
                                color: theme.MprimaryText,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          4.height,
                          TextField(
                            controller: _priceCtrl,
                            style: AppStyle.tx14W4001111.copyWith(
                              color: theme.MprimaryText,
                            ),
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            textInputAction: TextInputAction.done,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d*'),
                              ),
                            ],
                            decoration: InputDecoration(
                              hintText: "0.00",
                              hintStyle: AppStyle.tx14W4001111.copyWith(
                                color: theme.MsecondaryText,
                              ),
                              prefixText: "£ ",
                              prefixStyle: AppStyle.tx14W4001111.copyWith(
                                color: theme.MprimaryText,
                              ),
                              filled: true,
                              fillColor: theme.McardBackground,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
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
                      ),
                    ),
                    12.width,
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Line Total",
                            style: AppStyle.tx14W4001111.copyWith(
                              color: theme.MprimaryText,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          4.height,
                          Obx(() {
                            if (index >= ctrl.tasks.length) {
                              return const SizedBox(height: 48);
                            }
                            final t = ctrl.tasks[index];
                            return Container(
                              height: 48,
                              alignment: Alignment.centerLeft,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: theme.MstrokeColor),
                                color: theme.McardBackground.withOpacity(0.5),
                              ),
                              child: Text(
                                "£${(t.quantity * t.price).toStringAsFixed(2)}",
                                style: AppStyle.tx14W4001111.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.MprimaryText,
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
                Obx(
                  () => ctrl.vatEnabled.value
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            12.height,
                            Text(
                              "VAT Rate (%)",
                              style: AppStyle.tx14W4001111.copyWith(
                                color: theme.MprimaryText,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            4.height,
                            TextField(
                              controller: _vatRateCtrl,
                              style: AppStyle.tx14W4001111.copyWith(
                                color: theme.MprimaryText,
                              ),
                              enabled: true,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                    decimal: true,
                                  ),
                              inputFormatters: [
                                FilteringTextInputFormatter.allow(
                                  RegExp(r'^\d*\.?\d*'),
                                ),
                              ],
                              textInputAction: TextInputAction.done,
                              decoration: InputDecoration(
                                hintText: ctrl.defaultVatRate.value.toString(),
                                hintStyle: AppStyle.tx14W4001111.copyWith(
                                  color: theme.MsecondaryText,
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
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
                                fillColor: theme.McardBackground,
                                filled: true,
                              ),
                            ),
                          ],
                        )
                      : const SizedBox.shrink(),
                ),
                16.height,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CustomCheckBox(
                          isChecked: ctrl.tasks[index].isMandatory,
                          onTap: () {
                            ctrl.tasks[index].isMandatory =
                                !ctrl.tasks[index].isMandatory;
                            if (mounted) setState(() {});
                          },
                        ),
                        8.width,
                        Text(
                          "Mandatory",
                          style: AppStyle.tx14W4001111.copyWith(
                            color: theme.MprimaryText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                    8.height,
                    Row(
                      children: [
                        CustomCheckBox(
                          isChecked: ctrl.tasks[index].showLinePricing,
                          onTap: () {
                            ctrl.tasks[index].showLinePricing =
                                !ctrl.tasks[index].showLinePricing;
                            if (mounted) setState(() {});
                          },
                        ),
                        8.width,
                        Text(
                          "Show Pricing",
                          style: AppStyle.tx14W4001111.copyWith(
                            color: theme.MprimaryText,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
