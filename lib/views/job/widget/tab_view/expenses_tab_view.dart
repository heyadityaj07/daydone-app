import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/job_details_controller.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import 'manage_categories_dialog.dart';

class _CategoryColor {
  final Color bg;
  final Color text;
  final Color border;
  const _CategoryColor(this.bg, this.text, this.border);
}

final List<_CategoryColor> _kCategoryColors = [
  _CategoryColor(
    Colors.blue.shade100,
    Colors.blue.shade800,
    Colors.blue.shade200,
  ),
  _CategoryColor(
    Colors.amber.shade100,
    Colors.amber.shade800,
    Colors.amber.shade200,
  ),
  _CategoryColor(
    Colors.purple.shade100,
    Colors.purple.shade800,
    Colors.purple.shade200,
  ),
  _CategoryColor(
    Colors.teal.shade100,
    Colors.teal.shade800,
    Colors.teal.shade200,
  ),
  _CategoryColor(
    Colors.indigo.shade100,
    Colors.indigo.shade800,
    Colors.indigo.shade200,
  ),
  _CategoryColor(
    Colors.orange.shade100,
    Colors.orange.shade800,
    Colors.orange.shade200,
  ),
  _CategoryColor(
    Colors.cyan.shade100,
    Colors.cyan.shade800,
    Colors.cyan.shade200,
  ),
  _CategoryColor(
    Colors.pink.shade100,
    Colors.pink.shade800,
    Colors.pink.shade200,
  ),
  _CategoryColor(
    Colors.green.shade100,
    Colors.green.shade800,
    Colors.green.shade200,
  ),
  _CategoryColor(Colors.red.shade100, Colors.red.shade800, Colors.red.shade200),
];

_CategoryColor _getCategoryColor(String name) {
  if (name.isEmpty) return _kCategoryColors[0];
  int hash = 0;
  for (int i = 0; i < name.length; i++) {
    hash = name.codeUnitAt(i) + ((hash << 5) - hash);
  }
  return _kCategoryColors[hash.abs() % _kCategoryColors.length];
}

class ExpensesTabView extends StatefulWidget {
  const ExpensesTabView({super.key});

  @override
  State<ExpensesTabView> createState() => _ExpensesTabViewState();
}

class _ExpensesTabViewState extends State<ExpensesTabView> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedCategory = 'All Categories';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.find<JobDetailsController>();
    final theme = ThemeConfig(context);

    return Obx(() {
      final allExpenses = c.expenses;
      final query = _searchCtrl.text.toLowerCase();

      final List<String> availableCategories = c.expenseCategories
          .map((cat) => cat['name'] as String)
          .toList();

      final filtered = allExpenses.where((e) {
        final desc = (e['description'] as String? ?? '').toLowerCase();
        final cat = (e['categoryName'] ?? e['category'] ?? '') as String;
        final matchesSearch = query.isEmpty || desc.contains(query);
        final matchesCategory =
            _selectedCategory == 'All Categories' || cat == _selectedCategory;
        return matchesSearch && matchesCategory;
      }).toList();

      final jobValue = c.jobData.value?.totalAmount ?? 0.0;
      final totalExpenses = allExpenses.fold<double>(0, (acc, e) {
        final amt = (e['amount'] as num?)?.toDouble() ?? 0.0;
        return acc + amt;
      });
      final profit = jobValue - totalExpenses;

      return Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ─── Header ────────────────────────────────────────
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 22,
                          color: theme.MsecondaryText,
                        ),
                        8.width,
                        Text(
                          'Job Expenses',
                          style: outfitBold(
                            fontSize: 20,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ],
                    ),
                    if (!c.isJobLocked) ...[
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
                                  tenantId: c.tenantId,
                                  expenseCategories: c.expenseCategories,
                                  expenses: c.expenses,
                                  onRefresh: () async =>
                                      c.loadExpenseCategories(),
                                ),
                              );
                            },
                            icon: const Icon(
                              Icons.local_offer_outlined,
                              size: 16,
                            ),
                            label: const Text('Manage Categories'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: theme.MprimaryText,
                              side: BorderSide(color: theme.MstrokeColor),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: () => _showExpenseDialog(context, c),
                            icon: const Icon(Icons.add_rounded, size: 18),
                            label: const Text('Add Expense'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1D4ED8),
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
                16.height,

                // ─── Search + Filter Row ────────────────────────────
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Search expenses...',
                          hintStyle: outfitRegular(
                            fontSize: 14,
                            color: theme.MsecondaryText,
                          ),
                          prefixIcon: Icon(
                            Icons.search,
                            color: theme.MsecondaryText,
                            size: 20,
                          ),
                          filled: true,
                          fillColor: theme.McardBackground,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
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
                            borderSide: BorderSide(color: Colors.blue.shade400),
                          ),
                        ),
                        style: outfitRegular(
                          fontSize: 14,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ),
                    12.width,
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 0,
                      ),
                      decoration: BoxDecoration(
                        color: theme.McardBackground,
                        border: Border.all(color: theme.MstrokeColor),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          dropdownColor: theme.McardBackground,
                          value:
                              [
                                'All Categories',
                                ...availableCategories,
                              ].contains(_selectedCategory)
                              ? _selectedCategory
                              : 'All Categories',
                          style: outfitRegular(
                            fontSize: 14,
                            color: theme.MprimaryText,
                          ),
                          onChanged: (val) =>
                              setState(() => _selectedCategory = val!),
                          items: ['All Categories', ...availableCategories]
                              .map(
                                (cat) => DropdownMenuItem(
                                  value: cat,
                                  child: Text(
                                    cat,
                                    style: outfitRegular(
                                      fontSize: 14,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                  ],
                ),
                16.height,

                // ─── List + Summary ─────────────────────────────────
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Expense list
                    if (filtered.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 40),
                        decoration: BoxDecoration(
                          color: theme.McardBackground,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: theme.MstrokeColor),
                        ),
                        child: _buildEmptyState(theme),
                      )
                    else
                      Column(
                        children: filtered.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final exp = entry.value;
                          return _ExpenseItem(
                            expense: exp,
                            isLast: idx == filtered.length - 1,
                            onDelete: () => c.deleteExpense(exp),
                            onEdit: () =>
                                _showExpenseDialog(context, c, expense: exp),
                          );
                        }).toList(),
                      ),
                    16.height,

                    // Summary Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: theme.McardBackground,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.MstrokeColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Expense Summary',
                            style: outfitBold(
                              fontSize: 16,
                              color: theme.MprimaryText,
                            ),
                          ),
                          16.height,
                          _SummaryRow(
                            label: 'Job Value',
                            value: '£${jobValue.toStringAsFixed(2)}',
                          ),
                          12.height,
                          _SummaryRow(
                            label: 'Job Expenses',
                            value: '£${totalExpenses.toStringAsFixed(2)}',
                          ),
                          const Divider(height: 24),
                          _SummaryRow(
                            label: 'Current Profit',
                            value: '£${profit.toStringAsFixed(2)}',
                            valueColor: profit >= 0
                                ? Colors.green.shade600
                                : Colors.red.shade600,
                            bold: true,
                          ),
                        ],
                      ),
                    ),
                    80.height,
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    });
  }

  Widget _buildEmptyState(ThemeConfig theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.receipt_outlined,
              size: 56,
              color: theme.MsecondaryText.withOpacity(0.5),
            ),
            16.height,
            Text(
              'No expenses yet',
              style: outfitMedium(fontSize: 18, color: theme.MprimaryText),
            ),
            8.height,
            Text(
              'No expenses have been added to this job yet.',
              style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showExpenseDialog(
    BuildContext context,
    JobDetailsController c, {
    Map<String, dynamic>? expense,
  }) async {
    await showDialog(
      context: context,
      builder: (_) => ExpenseFormDialog(controller: c, expenseToEdit: expense),
    );
  }
}

class ExpenseFormDialog extends StatefulWidget {
  final JobDetailsController controller;
  final Map<String, dynamic>? expenseToEdit;

  const ExpenseFormDialog({
    super.key,
    required this.controller,
    this.expenseToEdit,
  });

  @override
  State<ExpenseFormDialog> createState() => _ExpenseFormDialogState();
}

class _ExpenseFormDialogState extends State<ExpenseFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _descCtrl;
  late TextEditingController _amtCtrl;
  late TextEditingController _supplierCtrl;
  late TextEditingController _notesCtrl;

  DateTime _selectedDate = DateTime.now();
  String? _category;
  final List<PlatformFile> _pickedFiles = [];
  List<String> _existingReceipts = [];
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.expenseToEdit;
    _descCtrl = TextEditingController(text: e?['description'] ?? '');
    _amtCtrl = TextEditingController(text: e?['amount']?.toString() ?? '');
    _supplierCtrl = TextEditingController(text: e?['supplier'] ?? '');
    _notesCtrl = TextEditingController(text: e?['notes'] ?? '');

    if (e != null) {
      if (e['categoryName'] != null || e['category'] != null) {
        _category = e['categoryName'] ?? e['category'];
      }
      if (e['date'] != null) {
        _selectedDate = (e['date'] as Timestamp).toDate();
      } else if (e['incurredAt'] != null) {
        _selectedDate = (e['incurredAt'] as Timestamp).toDate();
      }
      if (e['receipts'] != null) {
        _existingReceipts = List<String>.from(e['receipts']);
      }
    }
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    _amtCtrl.dispose();
    _supplierCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final theme = ThemeConfig(context);
    final dt = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      builder: (context, child) {
        // Follow the app theme. A light scheme with light-mode text on a dark
        // card made the day numbers invisible in dark mode.
        final primary = Colors.blue.shade600;
        final colorScheme = theme.isDarkMode
            ? ColorScheme.dark(
                primary: primary,
                onPrimary: Colors.white,
                surface: theme.McardBackground,
                onSurface: theme.MprimaryText,
                surfaceContainerHighest: theme.MsecondaryBackground,
              )
            : ColorScheme.light(
                primary: primary,
                onPrimary: Colors.white,
                surface: Colors.white,
                onSurface: theme.MprimaryText,
              );
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: colorScheme,
            datePickerTheme: DatePickerThemeData(
              backgroundColor: colorScheme.surface,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(foregroundColor: primary),
            ),
          ),
          child: child!,
        );
      },
    );
    if (dt != null) {
      setState(() => _selectedDate = dt);
    }
  }

  Widget _buildLabel(
    String text, {
    bool required = false,
    required ThemeConfig theme,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: RichText(
        text: TextSpan(
          text: text,
          style: outfitMedium(fontSize: 13, color: theme.MsecondaryText),
          children: required
              ? [
                  TextSpan(
                    text: ' *',
                    style: outfitMedium(fontSize: 13, color: Colors.red),
                  ),
                ]
              : [],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    IconData? prefixIcon,
    int maxLines = 1,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
    required ThemeConfig theme,
  }) {
    return TextFormField(
      controller: controller,
      style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
      maxLines: maxLines,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: outfitRegular(
          fontSize: 14,
          color: theme.MsecondaryText.withOpacity(0.5),
        ),
        prefixIcon: prefixIcon != null
            ? Icon(prefixIcon, size: 20, color: theme.MsecondaryText)
            : null,
        filled: true,
        fillColor: theme.McardBackground,
        contentPadding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: maxLines > 1 ? 12 : 0,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: theme.MstrokeColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.blue.shade400),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.red.shade400),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: Colors.red.shade400),
        ),
      ),
      validator: validator,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final isEdit = widget.expenseToEdit != null;

    // Compute available categories
    final List<String> availableCategories = widget.controller.expenseCategories
        .map((cat) => cat['name'] as String)
        .toList();

    if (_category != null && _category!.isNotEmpty && !availableCategories.contains(_category)) {
      // If editing an expense with a deleted category, still show it in dropdown just for this one
      availableCategories.add(_category!);
    }

    return Dialog(
      backgroundColor: theme.McardBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isEdit ? 'Edit Job Expense' : 'New Job Expense',
                    style: outfitBold(fontSize: 20, color: theme.MprimaryText),
                  ),
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    child: Icon(
                      Icons.close,
                      color: theme.MsecondaryText,
                      size: 24,
                    ),
                  ),
                ],
              ),
            ),
            // Content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Expense Reference
                      if (isEdit && widget.expenseToEdit?['expenseReference'] != null) ...[
                        _buildLabel('Expense Reference', theme: theme),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: theme.isDarkMode ? const Color(0xFF1E293B) : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: theme.MstrokeColor),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.tag, size: 18, color: theme.MsecondaryText),
                              12.width,
                              Expanded(
                                child: Text(
                                  widget.expenseToEdit!['expenseReference'],
                                  style: outfitMedium(
                                    fontSize: 14,
                                    color: theme.MsecondaryText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        16.height,
                      ],

                      // Date & Category Stacked
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('Date', required: true, theme: theme),
                          InkWell(
                            onTap: _pickDate,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 14,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: theme.MstrokeColor),
                                color: theme.McardBackground,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.calendar_today_outlined,
                                    size: 18,
                                    color: theme.MsecondaryText,
                                  ),
                                  8.width,
                                  Expanded(
                                    child: Text(
                                      DateFormat(
                                        'd MMM yyyy',
                                      ).format(_selectedDate),
                                      style: outfitRegular(
                                        fontSize: 14,
                                        color: theme.MprimaryText,
                                      ),
                                    ),
                                  ),
                                  Icon(
                                    Icons.keyboard_arrow_down,
                                    size: 18,
                                    color: theme.MsecondaryText,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          16.height,
                          _buildLabel('Category', required: true, theme: theme),
                          DropdownButtonFormField<String>(
                            initialValue: _category,
                            validator: (val) => (val == null || val.trim().isEmpty)
                                ? 'Category is required'
                                : null,
                            isExpanded: true,
                            dropdownColor: theme.McardBackground,
                            icon: Icon(
                              Icons.keyboard_arrow_down,
                              size: 18,
                              color: theme.MsecondaryText,
                            ),
                            style: outfitRegular(
                              fontSize: 14,
                              color: theme.MprimaryText,
                            ),
                            decoration: InputDecoration(
                              prefixIcon: Icon(
                                Icons.local_offer_outlined,
                                size: 18,
                                color: theme.MsecondaryText,
                              ),
                              filled: true,
                              fillColor: theme.McardBackground,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 14,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: theme.MstrokeColor,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: BorderSide(
                                  color: Colors.blue.shade400,
                                ),
                              ),
                              errorBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: const BorderSide(
                                  color: Colors.red,
                                ),
                              ),
                              focusedErrorBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                                borderSide: const BorderSide(
                                  color: Colors.red,
                                  width: 1.5,
                                ),
                              ),
                            ),
                            items: availableCategories
                                .map(
                                  (cat) => DropdownMenuItem(
                                    value: cat,
                                    child: Text(cat),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) =>
                                setState(() => _category = val),
                          ),
                        ],
                      ),
                      16.height,

                      // Row 2: Description
                      _buildLabel('Description', required: true, theme: theme),
                      _buildTextField(
                        controller: _descCtrl,
                        hint: 'Describe the expense...',
                        prefixIcon: Icons.description_outlined,
                        maxLines: 3,
                        theme: theme,
                        validator: (v) =>
                            (v == null || v.trim().isEmpty) ? 'Required' : null,
                      ),
                      16.height,

                      // Supplier & Amount Stacked
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildLabel('Supplier', theme: theme),
                          _buildTextField(
                            controller: _supplierCtrl,
                            hint: 'Supplier name (optional)',
                            prefixIcon: Icons.storefront_outlined,
                            theme: theme,
                          ),
                          16.height,
                          _buildLabel('Amount', required: true, theme: theme),
                          _buildTextField(
                            controller: _amtCtrl,
                            hint: '0.00',
                            prefixIcon: Icons.currency_pound,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'^\d*\.?\d{0,2}'),
                              ),
                            ],
                            theme: theme,
                            validator: (v) {
                              if (v == null || v.trim().isEmpty)
                                return 'Required';
                              if (double.tryParse(v) == null)
                                return 'Invalid amount';
                              return null;
                            },
                          ),
                        ],
                      ),
                      16.height,

                      // Row 4: Notes
                      _buildLabel('Notes', theme: theme),
                      _buildTextField(
                        controller: _notesCtrl,
                        hint: 'Additional notes (optional)',
                        prefixIcon: Icons.note_alt_outlined,
                        maxLines: 2,
                        theme: theme,
                      ),
                      16.height,

                      // Row 5: Receipts
                      _buildLabel('Receipts', theme: theme),

                      if (_existingReceipts.isNotEmpty) ...[
                        Column(
                          children: _existingReceipts
                              .map(
                                (url) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: theme.MsecondaryBackground,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: theme.MstrokeColor,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.receipt_long,
                                          size: 20,
                                          color: theme.MsecondaryText,
                                        ),
                                        12.width,
                                        Expanded(
                                          child: Text(
                                            'Attached Receipt',
                                            style: outfitMedium(
                                              fontSize: 14,
                                              color: theme.MprimaryText,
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
                                            setState(() {
                                              _existingReceipts.remove(url);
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
                        8.height,
                      ],

                      if (_pickedFiles.isNotEmpty) ...[
                        Column(
                          children: _pickedFiles
                              .map(
                                (file) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: theme.MsecondaryBackground,
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: theme.MstrokeColor,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.insert_drive_file,
                                          size: 20,
                                          color: theme.MsecondaryText,
                                        ),
                                        12.width,
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                file.name,
                                                style: outfitMedium(
                                                  fontSize: 14,
                                                  color: theme.MprimaryText,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              Text(
                                                '${(file.size / 1024).toStringAsFixed(1)} KB',
                                                style: outfitRegular(
                                                  fontSize: 12,
                                                  color: theme.MsecondaryText,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            color: Colors.red,
                                            size: 20,
                                          ),
                                          onPressed: () {
                                            setState(() {
                                              _pickedFiles.remove(file);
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
                        8.height,
                      ],

                      InkWell(
                        onTap: () async {
                          try {
                            final result = await FilePicker.platform.pickFiles(
                              type: FileType.custom,
                              allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
                              allowMultiple: true,
                              withData: true,
                            );
                            if (result != null && result.files.isNotEmpty) {
                              setState(() {
                                _pickedFiles.addAll(result.files);
                              });
                            }
                          } catch (e) {
                            debugPrint('Error picking file: $e');
                          }
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            color: theme.McardBackground,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: theme.MstrokeColor,
                              style: BorderStyle.solid,
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.upload_file,
                                size: 20,
                                color: theme.MsecondaryText,
                              ),
                              8.width,
                              Text(
                                'Add Receipt',
                                style: outfitMedium(
                                  fontSize: 14,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      8.height,
                      Text(
                        'JPG, PNG, GIF, PDF up to 10MB',
                        style: outfitRegular(
                          fontSize: 12,
                          color: theme.MsecondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Actions
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      'Cancel',
                      style: outfitMedium(
                        fontSize: 14,
                        color: theme.MsecondaryText,
                      ),
                    ),
                  ),
                  12.width,
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1D4ED8),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    onPressed: _isSaving
                        ? null
                        : () async {
                            if (!_formKey.currentState!.validate()) return;

                            setState(() {
                              _isSaving = true;
                            });

                            try {
                              for (final file in _pickedFiles) {
                                final uploadedUrl = await widget.controller
                                    .uploadExpenseReceipt(file);
                                if (uploadedUrl != null) {
                                  _existingReceipts.add(uploadedUrl);
                                }
                              }

                              if (!context.mounted) return;

                              if (isEdit) {
                                await widget.controller.updateExpense(
                                  widget.expenseToEdit!['id'],
                                  description: _descCtrl.text.trim(),
                                  amount: double.parse(_amtCtrl.text.trim()),
                                  category: _category ?? '',
                                  date: _selectedDate,
                                  supplier: _supplierCtrl.text.trim(),
                                  notes: _notesCtrl.text.trim(),
                                  receipts: _existingReceipts,
                                );
                              } else {
                                await widget.controller.addExpense(
                                  description: _descCtrl.text.trim(),
                                  amount: double.parse(_amtCtrl.text.trim()),
                                  category: _category ?? '',
                                  date: _selectedDate,
                                  supplier: _supplierCtrl.text.trim(),
                                  notes: _notesCtrl.text.trim(),
                                  receipts: _existingReceipts,
                                );
                              }

                              if (context.mounted) {
                                Navigator.pop(context);
                              }
                            } finally {
                              if (mounted) {
                                setState(() {
                                  _isSaving = false;
                                });
                              }
                            }
                          },
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            ),
                          )
                        : Text(
                            isEdit ? 'Save Changes' : 'Create Expense',
                            style: outfitMedium(
                              fontSize: 14,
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
    );
  }
}

class _ExpenseItem extends StatelessWidget {
  final Map<String, dynamic> expense;
  final bool isLast;
  final VoidCallback onDelete;
  final VoidCallback onEdit;

  const _ExpenseItem({
    required this.expense,
    required this.isLast,
    required this.onDelete,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final controller = Get.find<JobDetailsController>();
    final desc = expense['description'] as String? ?? 'Expense';
    final amount = (expense['amount'] as num?)?.toDouble() ?? 0.0;
    final category =
        (expense['categoryName'] ?? expense['category'] ?? '') as String;
    final supplier = expense['supplier'] as String? ?? '';

    // Attempt to get date
    Timestamp? ts = expense['date'] as Timestamp?;
    ts ??= expense['incurredAt'] as Timestamp?;
    ts ??= expense['createdAt'] as Timestamp?;

    final dateStr = ts != null
        ? DateFormat('d MMM yyyy').format(ts.toDate())
        : '';
    final addedBy = expense['addedByName'] as String? ?? 'Unknown';
    final expRef =
        expense['expenseReference'] ??
        expense['id']?.substring(0, 8).toUpperCase() ??
        'EXP';
    final notes = expense['notes'] as String? ?? '';

    final catColor = _getCategoryColor(
      category.isNotEmpty ? category : 'Uncategorised',
    );

    return Container(
      margin: EdgeInsets.only(bottom: isLast ? 0 : 12),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Left Info Side
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Badges Row
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        border: Border.all(color: Colors.blue.shade200),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        expRef,
                        style: outfitMedium(
                          fontSize: 12,
                          color: Colors.blue.shade800,
                        ),
                      ),
                    ),
                    Builder(
                      builder: (context) {
                        final activeNames = controller.expenseCategories
                            .map((c) => c['name'] as String)
                            .toSet();
                        final isCategoryDeleted =
                            category.isNotEmpty &&
                            !activeNames.contains(category);
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: isCategoryDeleted
                                ? Colors.grey.shade100
                                : catColor.bg,
                            border: Border.all(
                              color: isCategoryDeleted
                                  ? Colors.grey.shade300
                                  : catColor.border,
                            ),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                category.isNotEmpty
                                    ? category
                                    : 'Uncategorised',
                                style: outfitMedium(
                                  fontSize: 12,
                                  color: isCategoryDeleted
                                      ? Colors.grey.shade500
                                      : catColor.text,
                                ),
                              ),
                              if (isCategoryDeleted) ...[
                                const SizedBox(width: 4),
                                Text(
                                  '(Deleted)',
                                  style: outfitRegular(
                                    fontSize: 10,
                                    color: Colors.grey.shade400,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
                12.height,
                // Description
                Text(
                  desc,
                  style: outfitMedium(fontSize: 15, color: theme.MprimaryText),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                10.height,
                // Metadata Row (Supplier, Date, User)
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (supplier.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.storefront_outlined,
                            size: 14,
                            color: theme.MsecondaryText,
                          ),
                          4.width,
                          Text(
                            supplier,
                            style: outfitRegular(
                              fontSize: 13,
                              color: theme.MsecondaryText,
                            ),
                          ),
                        ],
                      ),
                    if (dateStr.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 14,
                            color: theme.MsecondaryText,
                          ),
                          4.width,
                          Text(
                            dateStr,
                            style: outfitRegular(
                              fontSize: 13,
                              color: theme.MsecondaryText,
                            ),
                          ),
                        ],
                      ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.person_outline,
                          size: 14,
                          color: theme.MsecondaryText,
                        ),
                        4.width,
                        Text(
                          addedBy,
                          style: outfitRegular(
                            fontSize: 13,
                            color: theme.MsecondaryText,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                // Notes
                if (notes.isNotEmpty) ...[
                  8.height,
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.note_alt_outlined,
                        size: 14,
                        color: theme.MsecondaryText.withOpacity(0.7),
                      ),
                      6.width,
                      Expanded(
                        child: Text(
                          notes,
                          style: outfitRegular(
                            fontSize: 13,
                            color: theme.MsecondaryText.withOpacity(0.8),
                          ).copyWith(fontStyle: FontStyle.italic),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          16.width,
          // Right Actions Side
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '£${amount.toStringAsFixed(2)}',
                style: outfitBold(
                  fontSize: 22,
                  color: theme.MprimaryText,
                ).copyWith(letterSpacing: -0.5),
              ),
              8.height,
              if (!controller.isJobLocked)
                PopupMenuButton<String>(
                  color: theme.McardBackground,
                  elevation: 3,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: theme.MstrokeColor),
                  ),
                  offset: const Offset(0, 40),
                  onSelected: (val) {
                    if (val == 'edit') {
                      onEdit();
                    } else if (val == 'delete') {
                      onDelete();
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: theme.MprimaryText,
                          ),
                          12.width,
                          Text(
                            'Edit',
                            style: outfitMedium(
                              fontSize: 14,
                              color: theme.MprimaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          const Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: Colors.red,
                          ),
                          12.width,
                          Text(
                            'Delete',
                            style: outfitMedium(
                              fontSize: 14,
                              color: Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: theme.McardBackground,
                      border: Border.all(color: theme.MstrokeColor),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.more_vert,
                      size: 20,
                      color: theme.MsecondaryText,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: bold
              ? outfitBold(fontSize: 15, color: theme.MprimaryText)
              : outfitRegular(fontSize: 14, color: theme.MsecondaryText),
        ),
        Text(
          value,
          style: bold
              ? outfitBold(
                  fontSize: 15,
                  color: valueColor ?? theme.MprimaryText,
                )
              : outfitMedium(
                  fontSize: 14,
                  color: valueColor ?? theme.MprimaryText,
                ),
        ),
      ],
    );
  }
}
