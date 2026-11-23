import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/finance/ExpensesController.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/views/job/widget/tab_view/manage_categories_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

class CategoryColor {
  final Color bg;
  final Color text;
  final Color border;
  CategoryColor({required this.bg, required this.text, required this.border});
}

final List<CategoryColor> categoryColors = [
  CategoryColor(
    bg: const Color(0xFFDBEAFE),
    text: const Color(0xFF1E40AF),
    border: const Color(0xFFBFDBFE),
  ), // blue
  CategoryColor(
    bg: const Color(0xFFFEF3C7),
    text: const Color(0xFF92400E),
    border: const Color(0xFFFDE68A),
  ), // amber
  CategoryColor(
    bg: const Color(0xFFF3E8FF),
    text: const Color(0xFF6B21A8),
    border: const Color(0xFFE9D5FF),
  ), // purple
  CategoryColor(
    bg: const Color(0xFFCCFBF1),
    text: const Color(0xFF115E59),
    border: const Color(0xFF99F6E4),
  ), // teal
  CategoryColor(
    bg: const Color(0xFFE0E7FF),
    text: const Color(0xFF3730A3),
    border: const Color(0xFFC7D2FE),
  ), // indigo
  CategoryColor(
    bg: const Color(0xFFFFEDD5),
    text: const Color(0xFF9A3412),
    border: const Color(0xFFFED7AA),
  ), // orange
  CategoryColor(
    bg: const Color(0xFFCFFAFE),
    text: const Color(0xFF155E75),
    border: const Color(0xFFA5F3FC),
  ), // cyan
  CategoryColor(
    bg: const Color(0xFFFFE4E6),
    text: const Color(0xFF9F1239),
    border: const Color(0xFFFECDD3),
  ), // rose
  CategoryColor(
    bg: const Color(0xFFDCFCE7),
    text: const Color(0xFF166534),
    border: const Color(0xFFBBF7D0),
  ), // green
  CategoryColor(
    bg: const Color(0xFFFCE7F3),
    text: const Color(0xFF9D174D),
    border: const Color(0xFFFBCFE8),
  ), // pink
];

CategoryColor getCategoryColor(String name) {
  if (name.isEmpty) return categoryColors[0];
  int hash = 0;
  for (int i = 0; i < name.length; i++) {
    hash = name.codeUnitAt(i) + ((hash << 5) - hash);
  }
  return categoryColors[hash.abs() % categoryColors.length];
}

class ExpensesScreen extends StatefulWidget {
  const ExpensesScreen({super.key});

  @override
  State<ExpensesScreen> createState() => _ExpensesScreenState();
}

class _ExpensesScreenState extends State<ExpensesScreen> {
  final ExpensesController controller = Get.put(ExpensesController());

  String _formatDate(dynamic dateish) {
    if (dateish == null) return '';
    try {
      DateTime d;
      if (dateish is Timestamp) {
        d = dateish.toDate();
      } else if (dateish is String) {
        d = DateTime.parse(dateish);
      } else if (dateish is DateTime) {
        d = dateish;
      } else {
        return '';
      }
      return DateFormat('dd MMM yyyy').format(d);
    } catch (_) {
      return '';
    }
  }

  String _fmtFileSize(dynamic bytes) {
    if (bytes == null) return '';
    final n = double.tryParse(bytes.toString()) ?? 0.0;
    if (n < 1024) return '${n.toStringAsFixed(0)} B';
    if (n < 1024 * 1024) return '${(n / 1024).toStringAsFixed(0)} KB';
    return '${(n / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  void _showCategoryDialog(BuildContext context, ThemeConfig theme) {
    showDialog(
      context: context,
      builder: (ctx) => ManageCategoriesDialog(
        tenantId: AppPreferences.getTenantId() ?? '',
        expenseCategories: controller.categories,
        expenses: controller.expenses,
        onRefresh: () async {},
      ),
    );
  }

  void _showAddEditExpenseDialog(
    BuildContext context,
    ThemeConfig theme, {
    Map<String, dynamic>? expense,
  }) {
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();

    if (expense != null) {
      controller.initEditExpense(expense);
    } else {
      controller.initAddExpense();
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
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
                  // Header
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 12, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Obx(
                            () => Text(
                              controller.isEditing.value
                                  ? 'Edit Expense'
                                  : 'Add Expense',
                              style: AppStyle.tx16W500White.copyWith(
                                color: theme.MprimaryText,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          icon: Icon(Icons.close, color: theme.MsecondaryText),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),

                  // Form Body
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (controller.isEditing.value && controller.expenseReference.value.isNotEmpty) ...[
                          Text(
                            "Expense Reference",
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
                              vertical: 12,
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
                                    controller.expenseReference.value,
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: theme.MsecondaryText,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          16.height,
                        ],
                        // Category Select
                        Text(
                          "Category *",
                          style: TextStyle(
                            color: theme.MprimaryText,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        8.height,
                        Obx(() {
                          final cats = controller.categories;
                          final String? selectedId =
                              controller.selectedCatId.value;
                          final validCatIds = cats
                              .map((cat) => cat['id']?.toString() ?? '')
                              .where((id) => id.isNotEmpty)
                              .toSet();
                          validCatIds.add('add_category');

                          final validSelectedId =
                              (selectedId != null &&
                                  selectedId.isNotEmpty &&
                                  validCatIds.contains(selectedId))
                              ? selectedId
                              : null;

                          final hasError =
                              controller.showCategoryError.value &&
                              validSelectedId == null;

                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: hasError
                                        ? Colors.red
                                        : theme.MstrokeColor,
                                    width: hasError ? 1.5 : 1.0,
                                  ),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<String>(
                                    value: validSelectedId,
                                    dropdownColor: theme.McardBackground,
                                    style: TextStyle(color: theme.MprimaryText),
                                    icon: Icon(
                                      Icons.arrow_drop_down,
                                      color: theme.MsecondaryText,
                                    ),
                                    hint: Text(
                                      "Select / Add Category",
                                      style: TextStyle(color: theme.MsecondaryText),
                                    ),
                                    isExpanded: true,
                                    items: [
                                      ...cats.map((cat) {
                                        return DropdownMenuItem<String>(
                                          value: cat['id'],
                                          child: Text(cat['name'] ?? ''),
                                        );
                                      }),
                                      DropdownMenuItem<String>(
                                        value: 'add_category',
                                        child: Row(
                                          children: [
                                            const Icon(
                                              Icons.add,
                                              size: 18,
                                              color: primary,
                                            ),
                                            const SizedBox(width: 8),
                                            const Text(
                                              'Add Category',
                                              style: TextStyle(
                                                color: primary,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                    onChanged: (val) {
                                      if (val == 'add_category') {
                                        _showCategoryDialog(context, theme);
                                      } else if (val != null) {
                                        controller.selectedCatId.value = val;
                                        controller.showCategoryError.value = false;
                                      }
                                    },
                                  ),
                                ),
                              ),
                              if (hasError) ...[
                                4.height,
                                const Padding(
                                  padding: EdgeInsets.only(left: 4),
                                  child: Text(
                                    "Category is required",
                                    style: TextStyle(
                                      color: Colors.red,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          );
                        }),
                        16.height,

                        // Description Input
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
                          controller: controller.descController,
                          style: TextStyle(color: theme.MprimaryText),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? "Description is required"
                              : null,
                          decoration: InputDecoration(
                            hintText: "Description of purchase",
                            hintStyle: TextStyle(
                              color: theme.MsecondaryText.withOpacity(0.5),
                            ),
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
                          ),
                        ),
                        16.height,

                        // Amount & Supplier Row
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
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
                                    controller: controller.amountController,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(
                                          decimal: true,
                                        ),
                                    inputFormatters: [
                                      FilteringTextInputFormatter.allow(
                                        RegExp(r'^\d*\.?\d*'),
                                      ),
                                    ],
                                    style: TextStyle(color: theme.MprimaryText),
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
                                        color: theme.MsecondaryText.withOpacity(
                                          0.5,
                                        ),
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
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
                                crossAxisAlignment: CrossAxisAlignment.start,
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
                                    controller: controller.supplierController,
                                    style: TextStyle(color: theme.MprimaryText),
                                    decoration: InputDecoration(
                                      hintText: "e.g. Screwfix",
                                      hintStyle: TextStyle(
                                        color: theme.MsecondaryText.withOpacity(
                                          0.5,
                                        ),
                                      ),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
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

                        // Date Incurred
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
                              initialDate: controller.incurredAt.value,
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                            );
                            if (selectedDate != null) {
                              controller.incurredAt.value = selectedDate;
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
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Obx(
                                  () => Text(
                                    DateFormat(
                                      'dd MMM yyyy',
                                    ).format(controller.incurredAt.value),
                                    style: TextStyle(color: theme.MprimaryText),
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

                        // Notes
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
                          controller: controller.notesController,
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
                              borderSide: BorderSide(color: theme.MstrokeColor),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: const BorderSide(color: primary),
                            ),
                          ),
                        ),
                        16.height,

                        // Receipts
                        Text(
                          "Receipts",
                          style: TextStyle(
                            color: theme.MprimaryText,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                        8.height,
                        Obx(() {
                          final receipts = controller.localReceipts;
                          if (receipts.isEmpty) return const SizedBox.shrink();
                          return Column(
                            children: [
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: receipts.length,
                                separatorBuilder: (_, __) => 8.height,
                                itemBuilder: (ctx, rIndex) {
                                  final r = receipts[rIndex];
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: theme.isDarkMode
                                          ? Colors.white.withOpacity(0.05)
                                          : const Color(0xFFF9FAFB),
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: theme.MstrokeColor,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          r['fileType'] == 'application/pdf'
                                              ? Icons.picture_as_pdf
                                              : Icons.insert_drive_file,
                                          color:
                                              r['fileType'] == 'application/pdf'
                                              ? Colors.red
                                              : theme.MsecondaryText,
                                          size: 20,
                                        ),
                                        12.width,
                                        Expanded(
                                          child: Text(
                                            r['fileName'] ?? '',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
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
                                          onPressed: () => controller
                                              .removeLocalReceipt(rIndex),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                              12.height,
                            ],
                          );
                        }),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => controller.pickReceiptFile(),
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
                              padding: const EdgeInsets.symmetric(vertical: 10),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),

                  // Actions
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
                          onPressed: () async {
                            final isFormValid =
                                formKey.currentState?.validate() ?? false;
                            final isCatValid =
                                controller.selectedCatId.value != null &&
                                    controller.selectedCatId.value!.isNotEmpty;

                            if (!isCatValid) {
                              controller.showCategoryError.value = true;
                            }

                            if (isFormValid && isCatValid) {
                              Navigator.of(ctx).pop();
                              await controller.saveCurrentExpense();
                            }
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Obx(
                            () => Text(
                              controller.isEditing.value
                                  ? "Save Changes"
                                  : "Add Expense",
                              style: const TextStyle(color: Colors.white),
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
      ),
    );
  }

  void _showRemoveReceiptConfirmation(
    BuildContext context,
    ThemeConfig theme,
    Map<String, dynamic> receipt,
    String expenseId,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.McardBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: const Text(
          "Remove Receipt",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: Text(
          "Are you sure you want to remove ${receipt['fileName'] ?? 'this file'} from this expense?",
          style: TextStyle(color: theme.MsecondaryText, fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              "Cancel",
              style: TextStyle(color: theme.MsecondaryText),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await controller.removeExpenseReceipt(
                expenseId,
                receipt['receiptId'],
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            child: const Text("Remove", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _openImageOverlay(
    BuildContext context,
    Map<String, dynamic> receipt,
    String expenseId,
    bool canRemove,
  ) {
    showDialog(
      context: context,
      builder: (ctx) {
        final theme = ThemeConfig(context);
        return Dialog(
          backgroundColor: Colors.black.withOpacity(0.95),
          insetPadding: EdgeInsets.zero,
          child: Stack(
            alignment: Alignment.center,
            children: [
              GestureDetector(
                onTap: () => Navigator.pop(ctx),
                child: Container(
                  color: Colors.transparent,
                  width: double.infinity,
                  height: double.infinity,
                ),
              ),
              InteractiveViewer(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CachedNetworkImage(
                    imageUrl: receipt['url'] ?? '',
                    fit: BoxFit.contain,
                    placeholder: (_, __) =>
                        const Center(child: CircularProgressIndicator()),
                    errorWidget: (_, __, ___) => const Icon(
                      Icons.broken_image,
                      color: Colors.white,
                      size: 50,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 40,
                right: 20,
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(
                        Icons.download,
                        color: Colors.white,
                        size: 28,
                      ),
                      onPressed: () async {
                        final uri = Uri.parse(receipt['url'] ?? '');
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(
                            uri,
                            mode: LaunchMode.externalApplication,
                          );
                        }
                      },
                    ),
                    if (canRemove) ...[
                      12.width,
                      IconButton(
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.redAccent,
                          size: 28,
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          _showRemoveReceiptConfirmation(
                            context,
                            theme,
                            receipt,
                            expenseId,
                          );
                        },
                      ),
                    ],
                    12.width,
                    IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: Colors.white,
                        size: 28,
                      ),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      appBar: AppBar(
        backgroundColor: theme.MprimaryBackground,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.MprimaryText),
          onPressed: () => Get.back(),
        ),
        title: Text(
          "Expenses",
          style: AppStyle.tx16W500White.copyWith(
            fontSize: 20,
            color: theme.MprimaryText,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const Center(child: CircularProgressIndicator());
        }

        // Read computed values from Controller
        final List<Map<String, dynamic>> filtered = controller.filteredExpenses;
        final double totalAmt = controller.totalAmt;
        final double jobAmt = controller.jobAmt;
        final double businessAmt = controller.businessAmt;

        final int totalPages = controller.totalPages;
        final int currentPageVal = controller.currentPage.value;
        final int startIndex = controller.startIndex;
        final int endIndex = controller.endIndex;

        return LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth > 768;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Action buttons header
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Expenses Tracker",
                            style: TextStyle(
                              color: theme.MprimaryText,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          ),
                          4.height,
                          Text(
                            "Track and manage your business expenses.",
                            style: TextStyle(
                              color: theme.MsecondaryText,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () =>
                                _showCategoryDialog(context, theme),
                            icon: const Icon(
                              Icons.local_offer_outlined,
                              size: 16,
                            ),
                            label: const Text("Categories"),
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
                            onPressed: () =>
                                _showAddEditExpenseDialog(context, theme),
                            icon: const Icon(
                              Icons.add,
                              size: 16,
                              color: Colors.white,
                            ),
                            label: const Text(
                              "Add Expense",
                              style: TextStyle(color: Colors.white),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primary,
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
                  ),
                  20.height,

                  // Summary metrics widgets
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: isWide ? 4 : 2,
                    childAspectRatio: isWide ? 2.0 : 1.6,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    children: [
                      _buildMetricCard(
                        theme,
                        "Total Expenses",
                        "£${totalAmt.toStringAsFixed(2)}",
                        "${controller.activeCount} expenses",
                      ),
                      _buildMetricCard(
                        theme,
                        "Job Expenses",
                        "£${jobAmt.toStringAsFixed(2)}",
                        "${controller.jobCount} expenses",
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.indigo.shade300
                            : Colors.indigo.shade700,
                      ),
                      _buildMetricCard(
                        theme,
                        "Business Expenses",
                        "£${businessAmt.toStringAsFixed(2)}",
                        "${controller.businessCount} expenses",
                        color: Theme.of(context).brightness == Brightness.dark
                            ? Colors.amber.shade300
                            : Colors.amber.shade700,
                      ),
                    ],
                  ),

                  // Tabs and View toggle
                  Row(
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: [
                              _buildTabItem(theme, "all", "All Expenses"),
                              _buildTabItem(theme, "job", "Job Expenses"),
                              _buildTabItem(
                                theme,
                                "business",
                                "Business Expenses",
                              ),
                            ],
                          ),
                        ),
                      ),
                      12.width,
                      Obx(
                        () => Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: theme.MstrokeColor),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                onPressed: () =>
                                    controller.viewMode.value = "list",
                                icon: Icon(
                                  Icons.list,
                                  color: controller.viewMode.value == "list"
                                      ? primary
                                      : theme.MsecondaryText,
                                  size: 20,
                                ),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 36,
                                  minHeight: 36,
                                ),
                              ),
                              IconButton(
                                onPressed: () =>
                                    controller.viewMode.value = "card",
                                icon: Icon(
                                  Icons.grid_view_outlined,
                                  color: controller.viewMode.value == "card"
                                      ? primary
                                      : theme.MsecondaryText,
                                  size: 20,
                                ),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 36,
                                  minHeight: 36,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 1),
                  20.height,

                  // Filters row
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      // Search field
                      SizedBox(
                        width: 280,
                        child: Container(
                          height: 42,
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
                                size: 18,
                              ),
                              8.width,
                              Expanded(
                                child: TextField(
                                  controller:
                                      TextEditingController(
                                          text: controller.searchQuery.value,
                                        )
                                        ..selection =
                                            TextSelection.fromPosition(
                                              TextPosition(
                                                offset: controller
                                                    .searchQuery
                                                    .value
                                                    .length,
                                              ),
                                            ),
                                  onChanged: (val) {
                                    controller.searchQuery.value = val;
                                    controller.currentPage.value = 1;
                                  },
                                  style: const TextStyle(fontSize: 13),
                                  decoration: InputDecoration(
                                    hintText: "Search reference, supplier...",
                                    hintStyle: TextStyle(
                                      color: theme.MsecondaryText.withOpacity(
                                        0.5,
                                      ),
                                      fontSize: 13,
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

                      // Category Filter select
                      Container(
                        height: 42,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: theme.McardBackground,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: theme.MstrokeColor),
                        ),
                        child: DropdownButtonHideUnderline(
                          child: DropdownButton<String>(
                            value: controller.categoryFilter.value.isEmpty
                                ? null
                                : controller.categoryFilter.value,
                            dropdownColor: theme.McardBackground,
                            hint: Text(
                              "All Categories",
                              style: TextStyle(
                                color: theme.MsecondaryText,
                                fontSize: 13,
                              ),
                            ),
                            icon: Icon(
                              Icons.keyboard_arrow_down,
                              color: theme.MsecondaryText,
                              size: 18,
                            ),
                            style: TextStyle(
                              color: theme.MprimaryText,
                              fontSize: 13,
                            ),
                            onChanged: (val) {
                              controller.categoryFilter.value = val ?? "";
                              controller.currentPage.value = 1;
                            },
                            items: [
                              DropdownMenuItem<String>(
                                value: null,
                                child: Text(
                                  "All Categories",
                                  style: TextStyle(color: theme.MprimaryText),
                                ),
                              ),
                              ...controller.categories.map((c) {
                                return DropdownMenuItem<String>(
                                  value: c['id'],
                                  child: Text(c['name'] ?? ''),
                                );
                              }),
                            ],
                          ),
                        ),
                      ),

                      // Date From Pick
                      GestureDetector(
                        onTap: () async {
                          final d = await showDatePicker(
                            context: context,
                            initialDate:
                                controller.dateFrom.value ??
                                (controller.dateTo.value != null &&
                                        controller.dateTo.value!.isBefore(
                                          DateTime.now(),
                                        )
                                    ? controller.dateTo.value!
                                    : DateTime.now()),
                            firstDate: DateTime(2000),
                            lastDate: controller.dateTo.value ?? DateTime(2100),
                          );
                          if (d != null) {
                            controller.dateFrom.value = d;
                            controller.currentPage.value = 1;
                          }
                        },
                        child: Container(
                          height: 42,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: theme.McardBackground,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: theme.MstrokeColor),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                controller.dateFrom.value == null
                                    ? "From Date"
                                    : DateFormat(
                                        'dd/MM/yyyy',
                                      ).format(controller.dateFrom.value!),
                                style: TextStyle(
                                  color: theme.MprimaryText,
                                  fontSize: 13,
                                ),
                              ),
                              if (controller.dateFrom.value != null) ...[
                                6.width,
                                GestureDetector(
                                  onTap: () {
                                    controller.dateFrom.value = null;
                                    controller.currentPage.value = 1;
                                  },
                                  child: Icon(
                                    Icons.close,
                                    size: 14,
                                    color: theme.MsecondaryText,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),

                      // Date To Pick
                      GestureDetector(
                        onTap: () async {
                          final d = await showDatePicker(
                            context: context,
                            initialDate:
                                controller.dateTo.value ??
                                (controller.dateFrom.value != null &&
                                        controller.dateFrom.value!.isAfter(
                                          DateTime.now(),
                                        )
                                    ? controller.dateFrom.value!
                                    : DateTime.now()),
                            firstDate:
                                controller.dateFrom.value ?? DateTime(2000),
                            lastDate: DateTime(2100),
                          );
                          if (d != null) {
                            controller.dateTo.value = d;
                            controller.currentPage.value = 1;
                          }
                        },
                        child: Container(
                          height: 42,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: theme.McardBackground,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: theme.MstrokeColor),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                controller.dateTo.value == null
                                    ? "To Date"
                                    : DateFormat(
                                        'dd/MM/yyyy',
                                      ).format(controller.dateTo.value!),
                                style: TextStyle(
                                  color: theme.MprimaryText,
                                  fontSize: 13,
                                ),
                              ),
                              if (controller.dateTo.value != null) ...[
                                6.width,
                                GestureDetector(
                                  onTap: () {
                                    controller.dateTo.value = null;
                                    controller.currentPage.value = 1;
                                  },
                                  child: Icon(
                                    Icons.close,
                                    size: 14,
                                    color: theme.MsecondaryText,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  24.height,

                  // Main content area
                  Obx(() {
                    final List<Map<String, dynamic>> localFiltered =
                        controller.filteredExpenses;
                    final List<Map<String, dynamic>> localPaginated =
                        controller.paginatedExpenses;

                    if (localFiltered.isEmpty) {
                      return _buildEmptyState(theme);
                    }
                    if (controller.viewMode.value == 'list') {
                      return _buildListView(theme, localPaginated);
                    }
                    return _buildCardView(theme, localPaginated);
                  }),

                  // Pagination controls
                  if (filtered.isNotEmpty && totalPages > 1) ...[
                    20.height,
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        Text(
                          "Showing ${startIndex + 1} to $endIndex of ${filtered.length} expenses",
                          style: TextStyle(
                            color: theme.MsecondaryText,
                            fontSize: 12,
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            OutlinedButton(
                              onPressed: currentPageVal == 1
                                  ? null
                                  : () => controller.currentPage.value =
                                        currentPageVal - 1,
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: theme.MstrokeColor),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: const Text("Previous"),
                            ),
                            8.width,
                            Text(
                              "$currentPageVal / $totalPages",
                              style: TextStyle(
                                color: theme.MprimaryText,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            8.width,
                            OutlinedButton(
                              onPressed: currentPageVal == totalPages
                                  ? null
                                  : () => controller.currentPage.value =
                                        currentPageVal + 1,
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(color: theme.MstrokeColor),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: const Text("Next"),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          },
        );
      }),
    );
  }

  Widget _buildMetricCard(
    ThemeConfig theme,
    String label,
    String amount,
    String sub, {
    Color? color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: TextStyle(
              color: theme.MsecondaryText,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          6.height,
          Text(
            amount,
            style: TextStyle(
              color: color ?? theme.MprimaryText,
              fontWeight: FontWeight.bold,
              fontSize: 18,
            ),
          ),
          4.height,
          Text(
            sub,
            style: TextStyle(
              color: theme.MsecondaryText.withOpacity(0.7),
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabItem(ThemeConfig theme, String key, String label) {
    return Obx(() {
      final isSelected = controller.activeTab.value == key;
      return GestureDetector(
        onTap: () {
          controller.activeTab.value = key;
          controller.currentPage.value = 1;
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isSelected ? primary : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: isSelected ? primary : theme.MsecondaryText,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              fontSize: 13,
            ),
          ),
        ),
      );
    });
  }

  Widget _buildEmptyState(ThemeConfig theme) {
    final hasFilter =
        controller.searchQuery.value.isNotEmpty ||
        controller.categoryFilter.value.isNotEmpty ||
        controller.dateFrom.value != null ||
        controller.dateTo.value != null;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(40),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.MsecondaryText.withOpacity(0.05),
              shape: BoxShape.circle,
            ),
            child: Icon(
              hasFilter ? Icons.search : Icons.receipt_long_outlined,
              size: 48,
              color: theme.MsecondaryText.withOpacity(0.5),
            ),
          ),
          16.height,
          Text(
            hasFilter ? "No matching expenses" : "No expenses yet",
            style: TextStyle(
              color: theme.MprimaryText,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          8.height,
          Text(
            hasFilter
                ? "Try adjusting your search or filter criteria."
                : "Add your first business expense to start tracking.",
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.MsecondaryText, fontSize: 13),
          ),
          if (hasFilter) ...[
            16.height,
            OutlinedButton(
              onPressed: () {
                controller.searchQuery.value = "";
                controller.categoryFilter.value = "";
                controller.dateFrom.value = null;
                controller.dateTo.value = null;

                controller.activeTab.value = "all";
                controller.currentPage.value = 1;
              },
              child: const Text("Clear Filters"),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildListView(ThemeConfig theme, List<Map<String, dynamic>> items) {
    return Container(
      key: const ValueKey('expenses_list_view_container'),
      width: double.infinity,
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.MstrokeColor),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          dataRowMinHeight: 60,
          dataRowMaxHeight: 110,
          headingRowColor: WidgetStateProperty.all(
            theme.MsecondaryBackground.withOpacity(0.5),
          ),
          columns: [
            DataColumn(
              label: Text(
                "Reference",
                style: TextStyle(
                  color: theme.MprimaryText,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            DataColumn(
              label: Text(
                "Description",
                style: TextStyle(
                  color: theme.MprimaryText,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            DataColumn(
              label: Text(
                "Supplier",
                style: TextStyle(
                  color: theme.MprimaryText,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            DataColumn(
              label: Text(
                "Date",
                style: TextStyle(
                  color: theme.MprimaryText,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            DataColumn(
              label: Text(
                "Amount",
                style: TextStyle(
                  color: theme.MprimaryText,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const DataColumn(label: Text("")),
          ],
          rows: items.map((expense) {
            final double amount =
                double.tryParse(expense['amount'].toString()) ?? 0.0;
            final isJob = expense['type'] == 'job';
            final catColor = getCategoryColor(expense['categoryName'] ?? '');
            final List<dynamic> rawReceipts =
                expense['receipts'] as List? ?? [];
            final receipts = rawReceipts
                .map<Map<String, dynamic>>((r) {
                  if (r is Map) {
                    return Map<String, dynamic>.from(r);
                  } else if (r is String) {
                    return {
                      'url': r,
                      'fileType': r.toLowerCase().contains('.pdf')
                          ? 'application/pdf'
                          : 'image/jpeg',
                      'fileName': r.split('/').last.split('?').first,
                    };
                  }
                  return {};
                })
                .where((r) => r.isNotEmpty)
                .toList();

            return DataRow(
              cells: [
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: primary.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: primary.withOpacity(0.2)),
                        ),
                        child: Text(
                          expense['expenseReference'] ?? '',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: primary,
                          ),
                        ),
                      ),
                      8.width,
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: () {
                            final isDark =
                                Theme.of(context).brightness == Brightness.dark;
                            if (isJob) {
                              return isDark
                                  ? Colors.indigo.shade300.withOpacity(0.15)
                                  : Colors.indigo.withOpacity(0.05);
                            } else {
                              return isDark
                                  ? Colors.amber.shade300.withOpacity(0.15)
                                  : Colors.amber.withOpacity(0.05);
                            }
                          }(),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: () {
                              final isDark =
                                  Theme.of(context).brightness ==
                                  Brightness.dark;
                              if (isJob) {
                                return isDark
                                    ? Colors.indigo.shade300.withOpacity(0.3)
                                    : Colors.indigo.withOpacity(0.2);
                              } else {
                                return isDark
                                    ? Colors.amber.shade300.withOpacity(0.3)
                                    : Colors.amber.withOpacity(0.2);
                              }
                            }(),
                          ),
                        ),
                        child: Text(
                          isJob ? 'Job' : 'Business',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: () {
                              final isDark =
                                  Theme.of(context).brightness ==
                                  Brightness.dark;
                              if (isJob) {
                                return isDark
                                    ? Colors.indigo.shade300
                                    : Colors.indigo;
                              } else {
                                return isDark
                                    ? Colors.amber.shade300
                                    : Colors.amber.shade900;
                              }
                            }(),
                          ),
                        ),
                      ),
                      8.width,
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: catColor.bg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: catColor.border),
                        ),
                        child: Text(
                          expense['categoryName'] ?? 'Uncategorised',
                          style: TextStyle(
                            fontSize: 10,
                            color: catColor.text,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                DataCell(
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          expense['description'] ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: theme.MprimaryText,
                            fontWeight: FontWeight.bold,
                            fontSize: 13.5,
                          ),
                        ),
                        if (isJob && expense['jobReference'] != null) ...[
                          2.height,
                          GestureDetector(
                            onTap: () {
                              if (expense['jobId'] != null) {
                                Get.toNamed(
                                  Routes.jobDetails,
                                  arguments: expense['jobId'],
                                );
                              }
                            },
                            child: MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    "${expense['jobReference']}${expense['customerName'] != null ? ' - ${expense['customerName']}' : ''}",
                                    style: const TextStyle(
                                      color: primary,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      decoration: TextDecoration.underline,
                                    ),
                                  ),
                                  4.width,
                                  const Icon(
                                    Icons.open_in_new,
                                    size: 11,
                                    color: primary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                        if (expense['notes'] != null &&
                            expense['notes'].toString().trim().isNotEmpty) ...[
                          2.height,
                          Text(
                            expense['notes'],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: theme.MsecondaryText,
                              fontSize: 11,
                              fontStyle: FontStyle.italic,
                            ),
                          ),
                        ],
                        if (receipts.isNotEmpty) ...[
                          4.height,
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.insert_drive_file_outlined,
                                size: 12,
                                color: theme.MsecondaryText.withOpacity(0.6),
                              ),
                              3.width,
                              Text(
                                "${receipts.length}",
                                style: TextStyle(
                                  color: theme.MsecondaryText.withOpacity(0.8),
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                DataCell(
                  Text(
                    expense['supplier'] ?? '-',
                    style: TextStyle(color: theme.MsecondaryText),
                  ),
                ),
                DataCell(
                  Text(
                    _formatDate(expense['incurredAt']),
                    style: TextStyle(color: theme.MsecondaryText),
                  ),
                ),
                DataCell(
                  Text(
                    "£${amount.toStringAsFixed(2)}",
                    style: TextStyle(
                      color: theme.MprimaryText,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if ((controller.isOwner.value ||
                          expense['createdBy'] == AppPreferences.getUserId()))
                        IconButton(
                          icon: const Icon(
                            Icons.edit_outlined,
                            color: Colors.blue,
                            size: 18,
                          ),
                          onPressed: () => _showAddEditExpenseDialog(
                            context,
                            theme,
                            expense: expense,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildCardView(ThemeConfig theme, List<Map<String, dynamic>> items) {
    return ListView.separated(
      key: const ValueKey('expenses_card_view_list'),
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      separatorBuilder: (_, __) => 16.height,
      itemBuilder: (context, idx) {
        final expense = items[idx];
        final double amount =
            double.tryParse(expense['amount'].toString()) ?? 0.0;
        final isJob = expense['type'] == 'job';
        final catColor = getCategoryColor(expense['categoryName'] ?? '');
        final List<dynamic> rawReceipts = expense['receipts'] as List? ?? [];
        final receipts = rawReceipts.map<Map<String, dynamic>>((r) {
          if (r is String) {
            return {
              'url': r,
              'fileType': r.toLowerCase().contains('.pdf')
                  ? 'application/pdf'
                  : 'image/jpeg',
              'fileName': r.split('/').last.split('?').first,
            };
          } else if (r is Map) {
            return Map<String, dynamic>.from(r);
          }
          return {};
        }).toList();

        return Container(
          decoration: BoxDecoration(
            color: theme.McardBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.MstrokeColor),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Tags Row
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: primary.withOpacity(0.05),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: primary.withOpacity(0.2),
                                ),
                              ),
                              child: Text(
                                expense['expenseReference'] ?? '',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: primary,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: () {
                                  final isDark =
                                      Theme.of(context).brightness ==
                                      Brightness.dark;
                                  if (isJob) {
                                    return isDark
                                        ? Colors.indigo.shade300.withOpacity(
                                            0.15,
                                          )
                                        : Colors.indigo.withOpacity(0.05);
                                  } else {
                                    return isDark
                                        ? Colors.amber.shade300.withOpacity(
                                            0.15,
                                          )
                                        : Colors.amber.withOpacity(0.05);
                                  }
                                }(),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(
                                  color: () {
                                    final isDark =
                                        Theme.of(context).brightness ==
                                        Brightness.dark;
                                    if (isJob) {
                                      return isDark
                                          ? Colors.indigo.shade300.withOpacity(
                                              0.3,
                                            )
                                          : Colors.indigo.withOpacity(0.2);
                                    } else {
                                      return isDark
                                          ? Colors.amber.shade300.withOpacity(
                                              0.3,
                                            )
                                          : Colors.amber.withOpacity(0.2);
                                    }
                                  }(),
                                ),
                              ),
                              child: Text(
                                isJob ? 'Job' : 'Business',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: () {
                                    final isDark =
                                        Theme.of(context).brightness ==
                                        Brightness.dark;
                                    if (isJob) {
                                      return isDark
                                          ? Colors.indigo.shade300
                                          : Colors.indigo;
                                    } else {
                                      return isDark
                                          ? Colors.amber.shade300
                                          : Colors.amber.shade900;
                                    }
                                  }(),
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: catColor.bg,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: catColor.border),
                              ),
                              child: Text(
                                expense['categoryName'] ?? 'Uncategorised',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: catColor.text,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        10.height,

                        // Description
                        Text(
                          expense['description'] ?? '',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                            color: theme.MprimaryText,
                          ),
                        ),
                        6.height,

                        // Meta details
                        Wrap(
                          spacing: 12,
                          runSpacing: 6,
                          children: [
                            if (expense['supplier'] != null &&
                                expense['supplier'].toString().isNotEmpty)
                              Text(
                                expense['supplier'],
                                style: TextStyle(
                                  color: theme.MsecondaryText,
                                  fontSize: 13,
                                ),
                              ),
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
                                  _formatDate(expense['incurredAt']),
                                  style: TextStyle(
                                    color: theme.MsecondaryText,
                                    fontSize: 13,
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
                                  expense['createdByName'] ?? 'Unknown',
                                  style: TextStyle(
                                    color: theme.MsecondaryText,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                            if (isJob && expense['jobId'] != null)
                              GestureDetector(
                                onTap: () {
                                  Get.toNamed(
                                    Routes.jobDetails,
                                    arguments: expense['jobId'],
                                  );
                                },
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.open_in_new,
                                      size: 14,
                                      color: primary,
                                    ),
                                    4.width,
                                    const Text(
                                      "View Job",
                                      style: TextStyle(
                                        color: primary,
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        decoration: TextDecoration.underline,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Amount and actions
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        "£${amount.toStringAsFixed(2)}",
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: theme.MprimaryText,
                        ),
                      ),
                      12.height,
                      if (expense['status'] != 'archived')
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (controller.isOwner.value ||
                                expense['createdBy'] ==
                                    AppPreferences.getUserId()) ...[
                              GestureDetector(
                                onTap: () => _showAddEditExpenseDialog(
                                  context,
                                  theme,
                                  expense: expense,
                                ),
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: theme.MsecondaryText.withValues(
                                      alpha: 0.05,
                                    ),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Icon(
                                    Icons.edit_outlined,
                                    color: theme.MprimaryText,
                                    size: 16,
                                  ),
                                ),
                              ),
                              8.width,
                            ],
                          ],
                        ),
                    ],
                  ),
                ],
              ),

              // Job Reference extra info
              if (isJob && expense['jobReference'] != null) ...[
                10.height,
                Text(
                  "${expense['jobReference']}${expense['customerName'] != null ? ' - ${expense['customerName']}' : ''}",
                  style: TextStyle(
                    color: theme.MsecondaryText.withOpacity(0.8),
                    fontSize: 12,
                  ),
                ),
              ],

              // Notes
              if (expense['notes'] != null &&
                  expense['notes'].toString().isNotEmpty) ...[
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
                    expense['notes'],
                    style: TextStyle(
                      color: theme.MsecondaryText,
                      fontSize: 13,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],

              // Receipts Section
              if (receipts.isNotEmpty) ...[
                const Divider(height: 24),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: receipts.map((rec) {
                    final isImg =
                        rec['fileType']?.startsWith('image/') ?? false;

                    if (isImg) {
                      return GestureDetector(
                        onTap: () => _openImageOverlay(
                          context,
                          rec,
                          expense['id'],
                          expense['type'] == 'business',
                        ),
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: theme.MstrokeColor),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: CachedNetworkImage(
                              imageUrl: rec['url'] ?? '',
                              fit: BoxFit.cover,
                              placeholder: (_, __) => const Center(
                                child: CircularProgressIndicator(),
                              ),
                              errorWidget: (_, __, ___) =>
                                  const Icon(Icons.broken_image),
                            ),
                          ),
                        ),
                      );
                    }

                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: theme.MsecondaryBackground,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: theme.MstrokeColor),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.picture_as_pdf,
                            color: Colors.red,
                            size: 20,
                          ),
                          8.width,
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 100,
                                child: Text(
                                  rec['fileName'] ?? 'Receipt',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: theme.MprimaryText,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Text(
                                _fmtFileSize(rec['fileSize']),
                                style: TextStyle(
                                  color: theme.MsecondaryText,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                          8.width,
                          IconButton(
                            icon: const Icon(Icons.download, size: 16),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            onPressed: () async {
                              final uri = Uri.parse(rec['url'] ?? '');
                              if (await canLaunchUrl(uri)) {
                                await launchUrl(
                                  uri,
                                  mode: LaunchMode.externalApplication,
                                );
                              }
                            },
                          ),
                          if (controller.isOwner.value ||
                              expense['createdBy'] ==
                                  AppPreferences.getUserId()) ...[
                            8.width,
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                                size: 16,
                              ),
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(),
                              onPressed: () => _showRemoveReceiptConfirmation(
                                context,
                                theme,
                                rec,
                                expense['id'],
                              ),
                            ),
                          ],
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
