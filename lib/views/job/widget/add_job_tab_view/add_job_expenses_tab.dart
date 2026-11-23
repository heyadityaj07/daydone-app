import 'package:cached_network_image/cached_network_image.dart';
import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/AddJobController.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/views/job/widget/tab_view/manage_categories_dialog.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class AddJobExpensesTab extends GetView<AddJobController> {
  const AddJobExpensesTab({super.key});

  Widget _buildSectionLabel(String text, ThemeConfig theme) {
    return Text(
      text,
      style: AppStyle.tx14W4001111.copyWith(
        color: theme.MprimaryText,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  void _showExpenseDialog(
    BuildContext context,
    ThemeConfig theme, {
    int? editIndex,
  }) {
    final bool isEditing = editIndex != null;
    final Map<String, dynamic>? editingExpense = isEditing
        ? controller.receipts[editIndex]
        : null;

    final TextEditingController amountController = TextEditingController(
      text: editingExpense != null
          ? (editingExpense['amount'] ?? '').toString()
          : '',
    );
    final TextEditingController descController = TextEditingController(
      text: editingExpense != null
          ? (editingExpense['description'] ?? '').toString()
          : '',
    );
    final TextEditingController supplierController = TextEditingController(
      text: editingExpense != null
          ? (editingExpense['supplier'] ?? '').toString()
          : '',
    );
    final TextEditingController notesController = TextEditingController(
      text: editingExpense != null
          ? (editingExpense['notes'] ?? '').toString()
          : '',
    );

    DateTime incurredAt = editingExpense != null
        ? (editingExpense['incurredAt'] ?? DateTime.now())
        : DateTime.now();
    String selectedCategory = isEditing
        ? (editingExpense?['category'] ?? 'Select category')
        : 'Select category';

    List<Map<String, dynamic>> attachedFiles = [];
    if (editingExpense != null && editingExpense['receipts'] != null) {
      attachedFiles = List<Map<String, dynamic>>.from(
        editingExpense['receipts'],
      );
    } else if (editingExpense != null &&
        (editingExpense['name'] as String? ?? '').isNotEmpty) {
      attachedFiles = [
        {
          'name': editingExpense['name'],
          'path': editingExpense['path'],
          'bytes': editingExpense['bytes'],
          'size': editingExpense['size'],
          'extension': editingExpense['extension'],
          'uploadedAt': editingExpense['uploadedAt'],
          'url': editingExpense['url'],
        },
      ];
    }

    final GlobalKey<FormState> formKey = GlobalKey<FormState>();
    bool isSaving = false;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          return Dialog(
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 24,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            backgroundColor: theme.McardBackground,
            child: Container(
              constraints: const BoxConstraints(maxWidth: 500),
              child: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 12, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                isEditing
                                    ? 'Edit Job Expense'
                                    : 'New Job Expense',
                                style: AppStyle.tx16W500White.copyWith(
                                  color: theme.MprimaryText,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              icon: Icon(
                                Icons.close,
                                color: theme.MsecondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Category *",
                              style: TextStyle(
                                color: theme.MprimaryText,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            8.height,
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: theme.MstrokeColor),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: selectedCategory,
                                  dropdownColor: theme.McardBackground,
                                  borderRadius: BorderRadius.circular(12),
                                  style: TextStyle(color: theme.MprimaryText),
                                  icon: Icon(
                                    Icons.arrow_drop_down,
                                    color: theme.MsecondaryText,
                                  ),
                                  isExpanded: true,
                                  items: () {
                                    final List<String> cats = [
                                      'Select category',
                                    ];
                                    cats.addAll(
                                      controller.expenseCategories
                                          .map((c) => c['name'] as String)
                                          .where((name) => name.isNotEmpty),
                                    );
                                    if (!cats.contains('Other'))
                                      cats.add('Other'); // fallback

                                    // Make sure selectedCategory is in the list
                                    if (selectedCategory != 'Select category' &&
                                        !cats.contains(selectedCategory)) {
                                      cats.add(selectedCategory);
                                    }

                                    return cats.toSet().toList().map((cat) {
                                      return DropdownMenuItem<String>(
                                        value: cat,
                                        child: Text(cat),
                                      );
                                    }).toList();
                                  }(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setDialogState(() {
                                        selectedCategory = val;
                                      });
                                    }
                                  },
                                ),
                              ),
                            ),
                            16.height,
                            Text(
                              "Description *",
                              style: TextStyle(
                                color: theme.MprimaryText,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            8.height,
                            TextFormField(
                              controller: descController,
                              style: TextStyle(color: theme.MprimaryText),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? "Description is required"
                                  : null,
                              decoration: InputDecoration(
                                hintText: "e.g. Copper pipes, Paint brush",
                                hintStyle: TextStyle(
                                  color: theme.MsecondaryText.withOpacity(0.5),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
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
                            16.height,
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Amount (£) *",
                                        style: TextStyle(
                                          color: theme.MprimaryText,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                      8.height,
                                      TextFormField(
                                        controller: amountController,
                                        keyboardType:
                                            const TextInputType.numberWithOptions(
                                              decimal: true,
                                            ),
                                        inputFormatters: [
                                          FilteringTextInputFormatter.allow(
                                            RegExp(r'^\d*\.?\d*'),
                                          ),
                                        ],
                                        style: TextStyle(
                                          color: theme.MprimaryText,
                                        ),
                                        validator: (v) {
                                          if (v == null || v.trim().isEmpty)
                                            return "Required";
                                          if (double.tryParse(v) == null)
                                            return "Invalid";
                                          return null;
                                        },
                                        decoration: InputDecoration(
                                          hintText: "0.00",
                                          hintStyle: TextStyle(
                                            color:
                                                theme
                                                    .MsecondaryText.withOpacity(
                                                  0.5,
                                                ),
                                          ),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 10,
                                              ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            borderSide: BorderSide(
                                              color: theme.MstrokeColor,
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            borderSide: const BorderSide(
                                              color: primary,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                16.width,
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Supplier",
                                        style: TextStyle(
                                          color: theme.MprimaryText,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13,
                                        ),
                                      ),
                                      8.height,
                                      TextFormField(
                                        controller: supplierController,
                                        style: TextStyle(
                                          color: theme.MprimaryText,
                                        ),
                                        decoration: InputDecoration(
                                          hintText: "e.g. Screwfix",
                                          hintStyle: TextStyle(
                                            color:
                                                theme
                                                    .MsecondaryText.withOpacity(
                                                  0.5,
                                                ),
                                          ),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 10,
                                              ),
                                          enabledBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            borderSide: BorderSide(
                                              color: theme.MstrokeColor,
                                            ),
                                          ),
                                          focusedBorder: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            borderSide: const BorderSide(
                                              color: primary,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            16.height,
                            Text(
                              "Date Incurred *",
                              style: TextStyle(
                                color: theme.MprimaryText,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            8.height,
                            GestureDetector(
                              onTap: () async {
                                final selectedDate = await showDatePicker(
                                  context: context,
                                  initialDate: incurredAt,
                                  firstDate: DateTime(2000),
                                  lastDate: DateTime(2100),
                                );
                                if (selectedDate != null) {
                                  setDialogState(() {
                                    incurredAt = selectedDate;
                                  });
                                }
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: theme.MstrokeColor),
                                ),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      DateFormat(
                                        'dd MMM yyyy',
                                      ).format(incurredAt),
                                      style: TextStyle(
                                        color: theme.MprimaryText,
                                      ),
                                    ),
                                    Icon(
                                      Icons.calendar_today,
                                      color: theme.MsecondaryText,
                                      size: 18,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            16.height,
                            Text(
                              "Notes",
                              style: TextStyle(
                                color: theme.MprimaryText,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            8.height,
                            TextFormField(
                              controller: notesController,
                              maxLines: 2,
                              style: TextStyle(color: theme.MprimaryText),
                              decoration: InputDecoration(
                                hintText: "Optional notes",
                                hintStyle: TextStyle(
                                  color: theme.MsecondaryText.withOpacity(0.5),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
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
                            16.height,
                            Text(
                              "Receipt Attachment",
                              style: TextStyle(
                                color: theme.MprimaryText,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            if (attachedFiles.isNotEmpty) ...[
                              8.height,
                              Column(
                                children: attachedFiles
                                    .map(
                                      (fileMap) => Padding(
                                        padding: const EdgeInsets.only(
                                          bottom: 8,
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: theme.isDarkMode
                                                ? Colors.white.withOpacity(0.05)
                                                : const Color(0xFFF9FAFB),
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                            border: Border.all(
                                              color: theme.MstrokeColor,
                                            ),
                                          ),
                                          child: Row(
                                            children: [
                                              Icon(
                                                fileMap['extension'] == 'pdf'
                                                    ? Icons.picture_as_pdf
                                                    : Icons.insert_drive_file,
                                                color:
                                                    fileMap['extension'] ==
                                                        'pdf'
                                                    ? Colors.red
                                                    : theme.MsecondaryText,
                                                size: 20,
                                              ),
                                              12.width,
                                              Expanded(
                                                child: Text(
                                                  fileMap['name'] ??
                                                      'Attached Receipt',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: theme.MprimaryText,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ),
                                              IconButton(
                                                icon: const Icon(
                                                  Icons.delete_outline,
                                                  color: Colors.red,
                                                  size: 20,
                                                ),
                                                onPressed: () {
                                                  setDialogState(() {
                                                    attachedFiles.remove(
                                                      fileMap,
                                                    );
                                                  });
                                                },
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ],
                            8.height,
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: () async {
                                  try {
                                    final result = await FilePicker.platform
                                        .pickFiles(
                                          type: FileType.custom,
                                          allowedExtensions: [
                                            'jpg',
                                            'png',
                                            'gif',
                                            'pdf',
                                          ],
                                          allowMultiple: true,
                                          withData: true,
                                        );
                                    if (result != null &&
                                        result.files.isNotEmpty) {
                                      final newFiles = <Map<String, dynamic>>[];
                                      for (final file in result.files) {
                                        if (file.size > 10 * 1024 * 1024) {
                                          AppSnackbar().show(
                                            title: "Error",
                                            message:
                                                "File ${file.name} size exceeds 10MB limit.",
                                            type: SnackType.error,
                                          );
                                          continue;
                                        }
                                        newFiles.add({
                                          'name': file.name,
                                          'path': file.path,
                                          'bytes': file.bytes,
                                          'size': file.size,
                                          'extension': file.extension,
                                          'uploadedAt': DateTime.now(),
                                        });
                                      }
                                      if (newFiles.isNotEmpty) {
                                        setDialogState(() {
                                          attachedFiles.addAll(newFiles);
                                        });
                                      }
                                    }
                                  } catch (e) {
                                    debugPrint("Error picking file: $e");
                                  }
                                },
                                icon: const Icon(
                                  Icons.attach_file,
                                  size: 16,
                                  color: primary,
                                ),
                                label: const Text("Attach Receipt File"),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: primary,
                                  side: const BorderSide(color: primary),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 10,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              onPressed: () => Navigator.of(ctx).pop(),
                              child: Text(
                                "Cancel",
                                style: TextStyle(color: theme.MsecondaryText),
                              ),
                            ),
                            12.width,
                            ElevatedButton(
                              onPressed: isSaving
                                  ? null
                                  : () async {
                                      if (formKey.currentState?.validate() ??
                                          false) {
                                        setDialogState(() {
                                          isSaving = true;
                                        });

                                        // Add a small delay to show feedback to the user
                                        await Future.delayed(
                                          const Duration(milliseconds: 300),
                                        );

                                        final double amt =
                                            double.tryParse(
                                              amountController.text,
                                            ) ??
                                            0.0;
                                        final map = {
                                          'receipts': attachedFiles,
                                          'amount': amt,
                                          'category': selectedCategory,
                                          'description': descController.text
                                              .trim(),
                                          'supplier': supplierController.text
                                              .trim(),
                                          'incurredAt': incurredAt,
                                          'notes': notesController.text.trim(),
                                        };

                                        if (isEditing) {
                                          controller.receipts[editIndex] = map;
                                        } else {
                                          controller.receipts.add(map);
                                        }
                                        controller.receipts.refresh();

                                        if (ctx.mounted) {
                                          Navigator.of(ctx).pop();
                                        }
                                      }
                                    },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF1E5DE7),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: isSaving
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        valueColor:
                                            AlwaysStoppedAnimation<Color>(
                                              Colors.white,
                                            ),
                                      ),
                                    )
                                  : Text(
                                      isEditing
                                          ? "Save Changes"
                                          : "Save Expense",
                                      style: const TextStyle(
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 768;

        final leftColumnContent = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: theme.McardBackground,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: theme.MstrokeColor),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        Icon(
                          Icons.search,
                          color: theme.MsecondaryText,
                          size: 20,
                        ),
                        8.width,
                        Expanded(
                          child: TextField(
                            onChanged: (val) =>
                                controller.expenseSearchQuery.value = val,
                            style: AppStyle.tx14W4001111.copyWith(
                              color: theme.MprimaryText,
                              fontSize: 14,
                            ),
                            decoration: InputDecoration(
                              hintText: "Search expenses...",
                              hintStyle: AppStyle.tx14W4001111.copyWith(
                                color: theme.MsecondaryText,
                                fontSize: 14,
                              ),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                12.width,
                Obx(
                  () => Container(
                    height: 44,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: theme.McardBackground,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: theme.MstrokeColor),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: controller.expenseCategoryFilter.value,
                        dropdownColor: theme.McardBackground,
                        borderRadius: BorderRadius.circular(12),
                        icon: Icon(
                          Icons.keyboard_arrow_down,
                          color: theme.MsecondaryText,
                          size: 20,
                        ),
                        style: AppStyle.tx14W4001111.copyWith(
                          color: theme.MprimaryText,
                          fontSize: 14,
                        ),
                        onChanged: (val) {
                          if (val != null) {
                            controller.expenseCategoryFilter.value = val;
                          }
                        },
                        items: () {
                          final List<String> cats = ['All Categories'];
                          cats.addAll(
                            controller.expenseCategories
                                .map((c) => c['name'] as String)
                                .where((name) => name.isNotEmpty),
                          );
                          if (!cats.contains('Other')) cats.add('Other');

                          // Make sure current filter is in the list
                          final currentFilter =
                              controller.expenseCategoryFilter.value;
                          if (currentFilter != 'All Categories' &&
                              !cats.contains(currentFilter)) {
                            cats.add(currentFilter);
                          }

                          return cats.toSet().toList().map((cat) {
                            return DropdownMenuItem<String>(
                              value: cat,
                              child: Text(cat),
                            );
                          }).toList();
                        }(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            16.height,
            Obx(() {
              final query = controller.expenseSearchQuery.value.toLowerCase();
              final catFilter = controller.expenseCategoryFilter.value;

              final filtered = controller.receipts.where((r) {
                final String desc = (r['description'] ?? '')
                    .toString()
                    .toLowerCase();
                final String supplier = (r['supplier'] ?? '')
                    .toString()
                    .toLowerCase();
                final String category = (r['category'] ?? 'Other').toString();
                final String amountStr = (r['amount'] ?? 0.0).toString();

                final matchesSearch =
                    query.isEmpty ||
                    desc.contains(query) ||
                    supplier.contains(query) ||
                    amountStr.contains(query);

                final matchesCat =
                    catFilter == 'All Categories' || category == catFilter;

                return matchesSearch && matchesCat;
              }).toList();

              if (filtered.isEmpty) {
                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  decoration: BoxDecoration(
                    color: theme.isDarkMode
                        ? const Color(0xFF2C2C2E)
                        : const Color(0xFFF9FAFB),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: theme.MstrokeColor),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: theme.MsecondaryText.withOpacity(0.05),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.receipt_long_outlined,
                          size: 48,
                          color: theme.MsecondaryText.withOpacity(0.5),
                        ),
                      ),
                      16.height,
                      Text(
                        "No expenses yet",
                        style: AppStyle.tx14W4001111.copyWith(
                          color: theme.MprimaryText,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      6.height,
                      Text(
                        "No expenses have been added to this job yet.",
                        style: AppStyle.tx14W4001111.copyWith(
                          color: theme.MsecondaryText,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                );
              }

              return ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filtered.length,
                separatorBuilder: (_, __) => 12.height,
                itemBuilder: (context, idx) {
                  final expense = filtered[idx];
                  final originalIndex = controller.receipts.indexOf(expense);

                  final double amount = expense['amount'] ?? 0.0;
                  String category = expense['category'] ?? 'Other';
                  final String desc = expense['description'] ?? 'Expense';
                  final String supplier = expense['supplier'] ?? '';
                  final DateTime incurredAt =
                      expense['incurredAt'] ?? DateTime.now();
                  final String dateStr = DateFormat(
                    'dd MMM yyyy',
                  ).format(incurredAt);
                  final String notes = expense['notes'] ?? '';

                  final hasFile = (expense['name'] as String? ?? '').isNotEmpty;
                  final String fileName = expense['name'] ?? '';

                  IconData catIcon = Icons.receipt_long_outlined;
                  if (category == 'Select category') {
                    category = 'Other';
                  } else if (category == 'Materials') {
                    catIcon = Icons.build_outlined;
                  } else if (category == 'Travel') {
                    catIcon = Icons.directions_car_outlined;
                    catIcon = Icons.handyman_outlined;
                  }

                  return Container(
                    decoration: BoxDecoration(
                      color: theme.McardBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.MstrokeColor),
                    ),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: theme.MsecondaryText.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                catIcon,
                                color: theme.MprimaryText,
                                size: 22,
                              ),
                            ),
                            12.width,
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    desc,
                                    style: AppStyle.tx14W4001111.copyWith(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                  4.height,
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: primary.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(
                                            4,
                                          ),
                                        ),
                                        child: Text(
                                          category,
                                          style: AppStyle.tx14W4001111.copyWith(
                                            color: primary,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      8.width,
                                      Text(
                                        dateStr,
                                        style: AppStyle.tx14W4001111.copyWith(
                                          color: theme.MsecondaryText,
                                          fontSize: 12,
                                        ),
                                      ),
                                      if (supplier.isNotEmpty) ...[
                                        8.width,
                                        Text(
                                          "at $supplier",
                                          style: AppStyle.tx14W4001111.copyWith(
                                            color: theme.MsecondaryText,
                                            fontSize: 12,
                                            fontStyle: FontStyle.italic,
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            12.width,
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  "£${amount.toStringAsFixed(2)}",
                                  style: AppStyle.tx14W4001111.copyWith(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: theme.MprimaryText,
                                  ),
                                ),
                                8.height,
                                Row(
                                  children: [
                                    GestureDetector(
                                      onTap: () => _showExpenseDialog(
                                        context,
                                        theme,
                                        editIndex: originalIndex,
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: theme
                                              .MsecondaryText.withOpacity(0.05),
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.edit_outlined,
                                          color: theme.MprimaryText,
                                          size: 16,
                                        ),
                                      ),
                                    ),
                                    8.width,
                                    GestureDetector(
                                      onTap: () => controller.removeReceipt(
                                        originalIndex,
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: Colors.red.withOpacity(0.1),
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        child: const Icon(
                                          Icons.delete_outline,
                                          color: Colors.red,
                                          size: 16,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                        if (notes.isNotEmpty) ...[
                          12.height,
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: theme.isDarkMode
                                  ? Colors.white.withOpacity(0.02)
                                  : const Color(0xFFF9FAFB),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: theme.MstrokeColor.withOpacity(0.5),
                              ),
                            ),
                            child: Text(
                              notes,
                              style: AppStyle.tx14W4001111.copyWith(
                                color: theme.MsecondaryText,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                        if (hasFile) ...[
                          8.height,
                          GestureDetector(
                            onTap: () async {
                              final ext = (expense['extension'] ?? '')
                                  .toString()
                                  .toLowerCase();
                              final String url = expense['url'] ?? '';
                              final bool hasUrl = url.isNotEmpty;
                              final isImage = [
                                'jpg',
                                'jpeg',
                                'png',
                                'gif',
                              ].contains(ext);

                              if (ext == 'pdf' && hasUrl) {
                                final uri = Uri.parse(url);
                                if (await canLaunchUrl(uri)) {
                                  await launchUrl(
                                    uri,
                                    mode: LaunchMode.externalApplication,
                                  );
                                } else {
                                  AppSnackbar().show(
                                    title: "Error",
                                    message: "Could not open PDF file.",
                                    type: SnackType.error,
                                  );
                                }
                                return;
                              }

                              showDialog(
                                context: context,
                                builder: (context) {
                                  return Dialog(
                                    backgroundColor: Colors.transparent,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        GestureDetector(
                                          onTap: () => Navigator.pop(context),
                                          child: Container(
                                            color: Colors.transparent,
                                            width: double.infinity,
                                            height: double.infinity,
                                          ),
                                        ),
                                        isImage
                                            ? (expense['bytes'] != null
                                                  ? InteractiveViewer(
                                                      child: ClipRRect(
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              12,
                                                            ),
                                                        child: Image.memory(
                                                          expense['bytes']
                                                              as Uint8List,
                                                          fit: BoxFit.contain,
                                                        ),
                                                      ),
                                                    )
                                                  : (hasUrl
                                                        ? InteractiveViewer(
                                                            child: ClipRRect(
                                                              borderRadius:
                                                                  BorderRadius.circular(
                                                                    12,
                                                                  ),
                                                              child: CachedNetworkImage(
                                                                imageUrl: url,
                                                                fit: BoxFit
                                                                    .contain,
                                                                placeholder:
                                                                    (
                                                                      _,
                                                                      __,
                                                                    ) => const Center(
                                                                      child:
                                                                          CircularProgressIndicator(),
                                                                    ),
                                                                errorWidget:
                                                                    (
                                                                      _,
                                                                      __,
                                                                      ___,
                                                                    ) => const Icon(
                                                                      Icons
                                                                          .broken_image,
                                                                      color: Colors
                                                                          .white,
                                                                      size: 50,
                                                                    ),
                                                              ),
                                                            ),
                                                          )
                                                        : const Icon(
                                                            Icons.broken_image,
                                                            color: Colors.white,
                                                            size: 50,
                                                          )))
                                            : Container(
                                                padding: const EdgeInsets.all(
                                                  24,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: theme.McardBackground,
                                                  borderRadius:
                                                      BorderRadius.circular(16),
                                                ),
                                                child: Column(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      ext == 'pdf'
                                                          ? Icons
                                                                .picture_as_pdf_outlined
                                                          : Icons
                                                                .insert_drive_file_outlined,
                                                      size: 72,
                                                      color: ext == 'pdf'
                                                          ? Colors.red
                                                          : theme
                                                                .MsecondaryText,
                                                    ),
                                                    16.height,
                                                    Text(
                                                      fileName,
                                                      textAlign:
                                                          TextAlign.center,
                                                      style: AppStyle
                                                          .tx14W4001111
                                                          .copyWith(
                                                            fontWeight:
                                                                FontWeight.bold,
                                                            color: theme
                                                                .MprimaryText,
                                                          ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                      ],
                                    ),
                                  );
                                },
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: primary.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.attach_file,
                                    size: 14,
                                    color: primary,
                                  ),
                                  6.width,
                                  Flexible(
                                    child: Text(
                                      fileName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppStyle.tx14W4001111.copyWith(
                                        color: primary,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              );
            }),
          ],
        );

        final rightColumnContent = Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.MstrokeColor),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Expense Summary",
                style: AppStyle.tx14W4001111.copyWith(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: theme.MprimaryText,
                ),
              ),
              20.height,
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Job Value",
                    style: AppStyle.tx14W4001111.copyWith(
                      color: theme.MsecondaryText,
                      fontSize: 13,
                    ),
                  ),
                  Obx(() {
                    final val = controller.totalAmount.value;
                    return Text(
                      val > 0 ? "£${val.toStringAsFixed(2)}" : "--",
                      style: AppStyle.tx14W4001111.copyWith(
                        color: theme.MprimaryText,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    );
                  }),
                ],
              ),
              12.height,
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Job Expenses",
                    style: AppStyle.tx14W4001111.copyWith(
                      color: theme.MsecondaryText,
                      fontSize: 13,
                    ),
                  ),
                  Obx(() {
                    double totalExpenses = controller.receipts.fold(
                      0.0,
                      (sum, r) => sum + (r['amount'] ?? 0.0),
                    );
                    return Text(
                      "£${totalExpenses.toStringAsFixed(2)}",
                      style: AppStyle.tx14W4001111.copyWith(
                        color: theme.MprimaryText,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    );
                  }),
                ],
              ),
              16.height,
              Divider(color: theme.MstrokeColor, height: 1),
              16.height,
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Current Profit",
                    style: AppStyle.tx14W4001111.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.MprimaryText,
                      fontSize: 14,
                    ),
                  ),
                  Obx(() {
                    final val = controller.totalAmount.value;
                    double totalExpenses = controller.receipts.fold(
                      0.0,
                      (sum, r) => sum + (r['amount'] ?? 0.0),
                    );
                    final profit = val - totalExpenses;
                    return Text(
                      val > 0 ? "£${profit.toStringAsFixed(2)}" : "--",
                      style: AppStyle.tx14W4001111.copyWith(
                        fontWeight: FontWeight.bold,
                        color: profit >= 0 ? Colors.green : Colors.red,
                        fontSize: 14,
                      ),
                    );
                  }),
                ],
              ),
            ],
          ),
        );

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(top: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        size: 20,
                        color: theme.MprimaryText,
                      ),
                      8.width,
                      Text(
                        "Job Expenses",
                        style: AppStyle.tx14W4001111.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ],
                  ),
                  12.height,
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (ctx) => ManageCategoriesDialog(
                              tenantId: AppPreferences.getTenantId() ?? '',
                              expenseCategories: controller.expenseCategories,
                              expenses: controller.receipts,
                              onRefresh: () async =>
                                  controller.loadExpenseCategories(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.local_offer_outlined, size: 16),
                        label: const Text('Manage Categories'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: theme.MprimaryText,
                          side: BorderSide(color: theme.MstrokeColor),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: () => _showExpenseDialog(context, theme),
                        icon: const Icon(
                          Icons.add,
                          color: Colors.white,
                          size: 16,
                        ),
                        label: const Text(
                          "Add Expense",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1D4ED8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 10,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              20.height,
              if (isWide)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 2, child: leftColumnContent),
                    24.width,
                    SizedBox(width: 320, child: rightColumnContent),
                  ],
                )
              else
                Column(
                  children: [leftColumnContent, 24.height, rightColumnContent],
                ),
            ],
          ),
        );
      },
    );
  }
}
