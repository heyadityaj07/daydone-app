import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/TaskTemplatesController.dart';
import 'package:day_done/controller/owner/job/jobs_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class ManageTaskTemplatesView extends StatelessWidget {
  const ManageTaskTemplatesView({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final controller = Get.put(TaskTemplatesController());

    return Scaffold(
      backgroundColor: theme.navBgColor,
      body: SafeArea(
        child: Column(
          children: [
            /// HEADER WITH BACK BUTTON & ADD BUTTON
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  GestureDetector(
                    onTap: () {
                      if (Get.isRegistered<JobsController>()) {
                        final jobsCtrl = Get.find<JobsController>();
                        if (jobsCtrl.showManageTemplates.value) {
                          jobsCtrl.showManageTemplates.value = false;
                          return;
                        }
                      }
                      Get.back();
                    },
                    child: Row(
                      children: [
                        Icon(Icons.arrow_back, color: theme.MprimaryText),
                        const SizedBox(width: 8),
                        Text(
                          "Back to Jobs",
                          style: outfitMedium(
                            fontSize: 16,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ElevatedButton.icon(
                    onPressed: () => ManageTaskTemplatesView.showTemplateModal(
                      context,
                      null,
                    ),
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text("Create Template"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            /// SEARCH & FILTERS
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  Container(
                    height: 46,
                    decoration: BoxDecoration(
                      color: theme.McardBackground,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: theme.MstrokeColor),
                    ),
                    child: TextField(
                      onChanged: (v) => controller.searchText.value = v,
                      decoration: const InputDecoration(
                        prefixIcon: Icon(
                          Icons.search,
                          size: 20,
                          color: Colors.grey,
                        ),
                        hintText: "Search templates...",
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Obx(
                    () => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: theme.McardBackground,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.MstrokeColor),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          isExpanded: true,
                          value: controller.selectedCategory.value,
                          items: [
                            const DropdownMenuItem(
                              value: 'all',
                              child: Text("All Categories"),
                            ),
                            ...controller.categories.map(
                              (c) => DropdownMenuItem(value: c, child: Text(c)),
                            ),
                            const DropdownMenuItem(
                              value: 'Uncategorized',
                              child: Text("Uncategorized"),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) {
                              controller.selectedCategory.value = v;
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            /// TEMPLATES LIST
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (controller.filteredTemplates.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.description_outlined,
                          size: 64,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "No templates found",
                          style: outfitMedium(
                            fontSize: 16,
                            color: theme.MsecondaryText,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(20),
                  itemCount: controller.filteredTemplates.length,
                  itemBuilder: (context, index) {
                    final template = controller.filteredTemplates[index];
                    return _TemplateCard(template: template);
                  },
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  static void showTemplateModal(
    BuildContext context,
    TaskTemplateModel? template,
  ) {
    Get.dialog(
      _CreateOrEditTemplateDialog(template: template),
      barrierDismissible: true,
    );
  }
}

class _MaxPercentFormatter extends TextInputFormatter {
  final double max;
  _MaxPercentFormatter({this.max = 100.0});

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;
    if (newValue.text == '.') {
      return const TextEditingValue(
        text: '0.',
        selection: TextSelection.collapsed(offset: 2),
      );
    }
    final val = double.tryParse(newValue.text);
    if (val == null) return oldValue;
    if (val > max) {
      final clampedStr = max.toStringAsFixed(
        max.truncateToDouble() == max ? 0 : 2,
      );
      return TextEditingValue(
        text: clampedStr,
        selection: TextSelection.collapsed(offset: clampedStr.length),
      );
    }
    return newValue;
  }
}

class _CreateOrEditTemplateDialog extends StatefulWidget {
  final TaskTemplateModel? template;
  const _CreateOrEditTemplateDialog({this.template});

  @override
  State<_CreateOrEditTemplateDialog> createState() =>
      _CreateOrEditTemplateDialogState();
}

class _CreateOrEditTemplateDialogState
    extends State<_CreateOrEditTemplateDialog> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _priceCtrl;
  late final TextEditingController _catCtrl;
  late final TextEditingController _costCtrl;
  late final TextEditingController _markupValCtrl;
  final FocusNode _catFocusNode = FocusNode();

  late bool _requiresMarkup;
  late String _markupType; // 'percentage' | 'fixed'
  bool _showCategorySuggestions = false;
  bool _isSubmitting = false;
  int _wordCount = 0;

  static const int _maxDescriptionWords = 3000;

  @override
  void initState() {
    super.initState();
    final t = widget.template;
    _nameCtrl = TextEditingController(text: t?.name ?? '');
    _descCtrl = TextEditingController(text: t?.description ?? '');
    _priceCtrl = TextEditingController(
      text: t != null && t.price > 0 ? t.price.toStringAsFixed(2) : '',
    );
    _catCtrl = TextEditingController(text: t?.category ?? '');
    _requiresMarkup = t?.requiresMarkup ?? false;
    _markupType = t?.markupType ?? 'percentage';
    _costCtrl = TextEditingController(
      text: t?.itemCost != null ? t!.itemCost!.toStringAsFixed(2) : '',
    );
    _markupValCtrl = TextEditingController(
      text: t?.markupValue != null
          ? (_markupType == 'percentage'
                ? (t!.markupValue! > 100
                      ? '100'
                      : t.markupValue!.toStringAsFixed(0))
                : t!.markupValue!.toStringAsFixed(2))
          : '',
    );

    _wordCount = _countWords(_descCtrl.text);

    _nameCtrl.addListener(() => setState(() {}));
    _descCtrl.addListener(() {
      final count = _countWords(_descCtrl.text);
      if (count != _wordCount) {
        setState(() => _wordCount = count);
      }
    });

    _costCtrl.addListener(_onMarkupInputsChanged);
    _markupValCtrl.addListener(_onMarkupInputsChanged);

    _catFocusNode.addListener(() {
      if (mounted) {
        final query = _catCtrl.text.trim().toLowerCase();
        if (query.isNotEmpty) {
          final controller = Get.find<TaskTemplatesController>();
          final hasSuggestions = controller.categories.any(
            (c) => c.toLowerCase().contains(query) && c.toLowerCase() != query,
          );
          setState(() {
            _showCategorySuggestions = _catFocusNode.hasFocus && hasSuggestions;
          });
        } else {
          setState(() => _showCategorySuggestions = false);
        }
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _catCtrl.dispose();
    _catFocusNode.dispose();
    _costCtrl.dispose();
    _markupValCtrl.dispose();
    super.dispose();
  }

  int _countWords(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return 0;
    return trimmed.split(RegExp(r'\s+')).length;
  }

  void _onMarkupInputsChanged() {
    if (!_requiresMarkup) return;
    final cost = double.tryParse(_costCtrl.text.trim());
    var val = double.tryParse(_markupValCtrl.text.trim());
    if (cost != null && cost >= 0 && val != null && val >= 0) {
      if (_markupType == 'percentage' && val > 100) {
        val = 100;
      }
      final double sellingPrice = _markupType == 'percentage'
          ? cost * (1 + (val / 100))
          : cost + val;
      _priceCtrl.text = sellingPrice.toStringAsFixed(2);
    }
  }

  void _onRequiresMarkupToggled(bool checked) {
    if (!checked && _requiresMarkup) {
      // Disabling markup preserves the last calculated selling price
      final cost = double.tryParse(_costCtrl.text.trim());
      var val = double.tryParse(_markupValCtrl.text.trim());
      if (cost != null && cost >= 0 && val != null && val >= 0) {
        if (_markupType == 'percentage' && val > 100) {
          val = 100;
        }
        final double sellingPrice = _markupType == 'percentage'
            ? cost * (1 + (val / 100))
            : cost + val;
        _priceCtrl.text = sellingPrice.toStringAsFixed(2);
      }
    } else if (checked) {
      // Enabling markup recalculates if cost & markup are present
      final cost = double.tryParse(_costCtrl.text.trim());
      var val = double.tryParse(_markupValCtrl.text.trim());
      if (cost != null && cost >= 0 && val != null && val >= 0) {
        if (_markupType == 'percentage' && val > 100) {
          val = 100;
        }
        final double sellingPrice = _markupType == 'percentage'
            ? cost * (1 + (val / 100))
            : cost + val;
        _priceCtrl.text = sellingPrice.toStringAsFixed(2);
      }
    }
    setState(() {
      _requiresMarkup = checked;
    });
  }

  Future<void> _handleSubmit() async {
    final name = _nameCtrl.text.trim();
    final description = _descCtrl.text; // Preserves whitespace & line breaks
    final category = _catCtrl.text.trim();

    if (name.isEmpty) {
      AppSnackbar().show(
        title: "Required",
        message: "Line Item Name is required.",
        type: SnackType.error,
      );
      return;
    }

    if (_countWords(description) > _maxDescriptionWords) {
      AppSnackbar().show(
        title: "Word Limit Exceeded",
        message: "Description cannot exceed 3,000 words.",
        type: SnackType.error,
      );
      return;
    }

    double? itemCost;
    double? markupValue;

    if (_requiresMarkup) {
      final cost = double.tryParse(_costCtrl.text.trim());
      final val = double.tryParse(_markupValCtrl.text.trim());
      if (cost == null || cost < 0) {
        AppSnackbar().show(
          title: "Invalid Input",
          message: "Please enter a valid item cost (£)",
          type: SnackType.error,
        );
        return;
      }
      if (val == null || val < 0) {
        AppSnackbar().show(
          title: "Invalid Input",
          message: "Please enter a valid markup value",
          type: SnackType.error,
        );
        return;
      }
      if (_markupType == 'percentage' && val > 100) {
        AppSnackbar().show(
          title: "Invalid Input",
          message: "Markup percentage cannot exceed 100%",
          type: SnackType.error,
        );
        return;
      }
      itemCost = cost;
      markupValue = (_markupType == 'percentage' && val > 100) ? 100 : val;
    }

    setState(() => _isSubmitting = true);

    try {
      final controller = Get.find<TaskTemplatesController>();

      // Duplicate check: normalized name + category
      final isDuplicate = await controller.isDuplicateTemplate(
        name: name,
        category: category,
        excludeId: widget.template?.id,
      );

      if (isDuplicate) {
        AppSnackbar().show(
          title: "Duplicate",
          message:
              "A line item template with this name already exists in this category.",
          type: SnackType.error,
        );
        setState(() => _isSubmitting = false);
        return;
      }

      // Final price calculation
      final double finalPrice;
      if (_requiresMarkup && itemCost != null && markupValue != null) {
        final rawPrice = _markupType == 'percentage'
            ? itemCost * (1 + (markupValue / 100))
            : itemCost + markupValue;
        finalPrice = double.parse(rawPrice.toStringAsFixed(2));
      } else {
        finalPrice = double.tryParse(_priceCtrl.text.trim()) ?? 0.0;
      }

      if (widget.template == null) {
        final success = await controller.addTemplate(
          name: name,
          description: description,
          price: finalPrice,
          category: category,
          requiresMarkup: _requiresMarkup,
          itemCost: itemCost,
          markupType: _markupType,
          markupValue: markupValue,
        );
        if (success && mounted) {
          Navigator.of(context).pop();
        }
      } else {
        final success = await controller.editTemplate(
          id: widget.template!.id,
          name: name,
          description: description,
          price: finalPrice,
          category: category,
          requiresMarkup: _requiresMarkup,
          itemCost: itemCost,
          markupType: _markupType,
          markupValue: markupValue,
        );
        if (success && mounted) {
          Navigator.of(context).pop();
        }
      }
    } catch (e) {
      debugPrint("Error saving task template: $e");
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final controller = Get.find<TaskTemplatesController>();
    final isEdit = widget.template != null;
    final isNameFilled = _nameCtrl.text.trim().isNotEmpty;

    final existingCats = controller.categories;
    final filteredSuggestions = existingCats.where((c) {
      final query = _catCtrl.text.trim().toLowerCase();
      return query.isNotEmpty &&
          c.toLowerCase().contains(query) &&
          c.toLowerCase() != query;
    }).toList();

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      backgroundColor: theme.McardBackground,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            /// ─── MODAL HEADER ──────────────────────────────────────────
            Container(
              padding: const EdgeInsets.fromLTRB(24, 20, 16, 16),
              decoration: BoxDecoration(
                color: theme.McardBackground,
                border: Border(
                  bottom: BorderSide(
                    color: theme.isDarkMode
                        ? theme.MstrokeColor
                        : const Color(0xFFF3F4F6),
                  ),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isEdit
                              ? "Edit Line Item Template"
                              : "Create Line Item Template",
                          style: outfitBold(
                            color: theme.MprimaryText,
                            fontSize: 19,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          "Create reusable line item templates for faster job creation",
                          style: outfitRegular(
                            color: theme.MsecondaryText,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      Icons.close,
                      color: theme.MsecondaryText,
                      size: 20,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                  ),
                ],
              ),
            ),

            /// ─── SCROLLABLE FORM BODY ───────────────────────────────────
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    /// 1. LINE ITEM NAME
                    _buildLabel(
                      "Line Item Name",
                      isRequired: true,
                      theme: theme,
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _nameCtrl,
                      style: outfitRegular(
                        fontSize: 14,
                        color: theme.MprimaryText,
                      ),
                      decoration: _inputDecoration(
                        theme: theme,
                        hintText: "e.g., Deep Cleaning, Bathroom Plumbing",
                        prefixIcon: Icons.description_outlined,
                      ),
                    ),
                    const SizedBox(height: 18),

                    /// 2. DESCRIPTION
                    _buildLabel("Description", theme: theme),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _descCtrl,
                      maxLines: 3,
                      minLines: 3,
                      style: outfitRegular(
                        fontSize: 14,
                        color: theme.MprimaryText,
                      ),
                      decoration: _inputDecoration(
                        theme: theme,
                        hintText: "Describe what this line item includes...",
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _wordCount > _maxDescriptionWords
                              ? "Description cannot exceed 3,000 words."
                              : "Up to 3,000 words.",
                          style: outfitRegular(
                            fontSize: 11.5,
                            color: _wordCount > _maxDescriptionWords
                                ? Colors.red.shade600
                                : theme.MsecondaryText,
                          ),
                        ),
                        Text(
                          "$_wordCount / 3,000 words",
                          style: outfitRegular(
                            fontSize: 11.5,
                            color: _wordCount > _maxDescriptionWords
                                ? Colors.red.shade600
                                : theme.MsecondaryText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    /// 3. DEFAULT PRICE & CATEGORY ROW
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        /// DEFAULT PRICE
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel("Default Price", theme: theme),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _priceCtrl,
                                enabled: !_requiresMarkup,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                style: outfitRegular(
                                  fontSize: 14,
                                  color: _requiresMarkup
                                      ? theme.MsecondaryText
                                      : theme.MprimaryText,
                                ),
                                decoration: _inputDecoration(
                                  theme: theme,
                                  hintText: "0.00",
                                  prefixText: "£ ",
                                  fillColor: _requiresMarkup
                                      ? (theme.isDarkMode
                                            ? Colors.white.withValues(
                                                alpha: 0.04,
                                              )
                                            : const Color(0xFFF3F4F6))
                                      : null,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _requiresMarkup
                                    ? "Calculated automatically from cost + markup"
                                    : "Optional - can be changed when adding to a job",
                                style: outfitRegular(
                                  fontSize: 11,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),

                        /// CATEGORY
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel("Category", theme: theme),
                              const SizedBox(height: 8),
                              TextField(
                                controller: _catCtrl,
                                focusNode: _catFocusNode,
                                onChanged: (val) {
                                  final query = val.trim().toLowerCase();
                                  setState(() {
                                    _showCategorySuggestions =
                                        query.isNotEmpty &&
                                        filteredSuggestions.isNotEmpty;
                                  });
                                },
                                style: outfitRegular(
                                  fontSize: 14,
                                  color: theme.MprimaryText,
                                ),
                                decoration: _inputDecoration(
                                  theme: theme,
                                  hintText: "e.g., Cleaning, Plumbing",
                                  prefixIcon: Icons.local_offer_outlined,
                                ),
                              ),
                              if (_showCategorySuggestions &&
                                  filteredSuggestions.isNotEmpty)
                                Container(
                                  margin: const EdgeInsets.only(top: 4),
                                  constraints: const BoxConstraints(
                                    maxHeight: 140,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.McardBackground,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: theme.MstrokeColor,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.08,
                                        ),
                                        blurRadius: 8,
                                        offset: const Offset(0, 4),
                                      ),
                                    ],
                                  ),
                                  child: ListView(
                                    shrinkWrap: true,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 4,
                                    ),
                                    children: filteredSuggestions.map((cat) {
                                      return InkWell(
                                        onTap: () {
                                          _catCtrl.text = cat;
                                          setState(() {
                                            _showCategorySuggestions = false;
                                          });
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 8,
                                          ),
                                          child: Text(
                                            cat,
                                            style: outfitRegular(
                                              fontSize: 13,
                                              color: theme.MprimaryText,
                                            ),
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              const SizedBox(height: 4),
                              Text(
                                existingCats.isNotEmpty
                                    ? "Type to see suggestions or enter a new category"
                                    : "Enter a category name",
                                style: outfitRegular(
                                  fontSize: 11,
                                  color: theme.MsecondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    /// 4. DOES THIS ITEM REQUIRE A PRICE MARKUP? CARD
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: theme.isDarkMode
                            ? Colors.white.withValues(alpha: 0.04)
                            : const Color(0xFFF9FAFB),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: theme.MstrokeColor),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Does this item require a price markup?",
                                  style: outfitMedium(
                                    fontSize: 14,
                                    color: theme.MprimaryText,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  "When on, the selling price is calculated from item cost plus markup (cost excluding VAT)",
                                  style: outfitRegular(
                                    fontSize: 12,
                                    color: theme.MsecondaryText,
                                    height: 1.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Checkbox(
                            value: _requiresMarkup,
                            activeColor: primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                            onChanged: (val) =>
                                _onRequiresMarkupToggled(val ?? false),
                          ),
                        ],
                      ),
                    ),

                    /// 5. MARKUP DETAILS (Responsive)
                    if (_requiresMarkup) ...[
                      const SizedBox(height: 14),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final isNarrow = constraints.maxWidth < 460;

                          final costField = Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel(
                                "Item Cost (£)",
                                isRequired: true,
                                theme: theme,
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _costCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                style: outfitRegular(
                                  fontSize: 14,
                                  color: theme.MprimaryText,
                                ),
                                decoration: _inputDecoration(
                                  theme: theme,
                                  hintText: "0.00",
                                  prefixText: "£ ",
                                ),
                              ),
                            ],
                          );

                          final typeField = Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel("Markup Type", theme: theme),
                              const SizedBox(height: 6),
                              DropdownButtonFormField<String>(
                                initialValue: _markupType,
                                isExpanded: true,
                                decoration: _inputDecoration(theme: theme),
                                style: outfitRegular(
                                  fontSize: 13.5,
                                  color: theme.MprimaryText,
                                ),
                                dropdownColor: theme.McardBackground,
                                items: const [
                                  DropdownMenuItem(
                                    value: 'percentage',
                                    child: Text(
                                      "Percentage (%)",
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  DropdownMenuItem(
                                    value: 'fixed',
                                    child: Text(
                                      "Fixed Amount (£)",
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() {
                                      _markupType = val;
                                      if (_markupType == 'percentage') {
                                        final currentVal = double.tryParse(
                                          _markupValCtrl.text.trim(),
                                        );
                                        if (currentVal != null &&
                                            currentVal > 100) {
                                          _markupValCtrl.text = '100';
                                        }
                                      }
                                      _onMarkupInputsChanged();
                                    });
                                  }
                                },
                              ),
                            ],
                          );

                          final valField = Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLabel(
                                _markupType == 'fixed'
                                    ? "Markup Value (£)"
                                    : "Markup Value (%)",
                                isRequired: true,
                                theme: theme,
                              ),
                              const SizedBox(height: 6),
                              TextField(
                                controller: _markupValCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                    RegExp(r'^\d*\.?\d*'),
                                  ),
                                  if (_markupType == 'percentage')
                                    _MaxPercentFormatter(max: 100),
                                ],
                                style: outfitRegular(
                                  fontSize: 14,
                                  color: theme.MprimaryText,
                                ),
                                decoration: _inputDecoration(
                                  theme: theme,
                                  hintText: _markupType == 'fixed'
                                      ? "0.00"
                                      : "0",
                                ),
                              ),
                            ],
                          );

                          if (isNarrow) {
                            return Column(
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(child: costField),
                                    const SizedBox(width: 10),
                                    Expanded(child: typeField),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                valField,
                              ],
                            );
                          }

                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(child: costField),
                              const SizedBox(width: 10),
                              Expanded(child: typeField),
                              const SizedBox(width: 10),
                              Expanded(child: valField),
                            ],
                          );
                        },
                      ),
                    ],

                    const SizedBox(height: 18),

                    /// 6. ABOUT LINE ITEM TEMPLATES (Blue Info Box)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: theme.isDarkMode
                            ? Colors.blue.withValues(alpha: 0.12)
                            : const Color(0xFFEFF6FF),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: theme.isDarkMode
                              ? Colors.blue.withValues(alpha: 0.3)
                              : const Color(0xFFBFDBFE),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.description_outlined,
                            color: Colors.blue.shade600,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "About Line Item Templates",
                                  style: outfitBold(
                                    color: theme.isDarkMode
                                        ? Colors.blue.shade300
                                        : const Color(0xFF1E3A8A),
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  "Templates help you quickly add common line itemsto jobs. The price and details can be customized when adding them to specific jobs.",
                                  style: outfitRegular(
                                    color: theme.isDarkMode
                                        ? Colors.blue.shade200
                                        : const Color(0xFF1D4ED8),
                                    fontSize: 12,
                                    height: 1.4,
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
            ),

            /// ─── MODAL FOOTER BUTTONS ──────────────────────────────────
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              decoration: BoxDecoration(
                color: theme.isDarkMode
                    ? theme.McardBackground
                    : const Color(0xFFF9FAFB),
                border: Border(
                  top: BorderSide(
                    color: theme.isDarkMode
                        ? theme.MstrokeColor
                        : const Color(0xFFF3F4F6),
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      side: BorderSide(color: theme.MstrokeColor),
                    ),
                    child: Text(
                      "Cancel",
                      style: outfitMedium(
                        color: theme.MprimaryText,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: (isNameFilled && !_isSubmitting)
                        ? _handleSubmit
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: primary,
                      disabledBackgroundColor: theme.isDarkMode
                          ? Colors.grey.shade800
                          : Colors.grey.shade300,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            isEdit ? "Save Changes" : "Create Template",
                            style: outfitBold(
                              color: (isNameFilled && !_isSubmitting)
                                  ? Colors.white
                                  : Colors.grey.shade500,
                              fontSize: 14,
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

  Widget _buildLabel(
    String text, {
    bool isRequired = false,
    required ThemeConfig theme,
  }) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          text,
          style: outfitMedium(fontSize: 13.5, color: theme.MprimaryText),
        ),
        if (isRequired) ...[
          const SizedBox(width: 3),
          const Text(
            "*",
            style: TextStyle(
              color: Colors.red,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ],
    );
  }

  InputDecoration _inputDecoration({
    required ThemeConfig theme,
    String? hintText,
    IconData? prefixIcon,
    String? prefixText,
    Color? fillColor,
  }) {
    return InputDecoration(
      isDense: true,
      hintText: hintText,
      hintStyle: outfitRegular(
        fontSize: 13.5,
        color: theme.MsecondaryText.withValues(alpha: 0.5),
      ),
      filled: fillColor != null,
      fillColor: fillColor,
      prefixIcon: prefixIcon != null
          ? Icon(
              prefixIcon,
              size: 19,
              color: theme.MsecondaryText.withValues(alpha: 0.5),
            )
          : null,
      prefixText: prefixText,
      prefixStyle: outfitBold(fontSize: 14, color: theme.MprimaryText),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: theme.MstrokeColor),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(
          color: theme.MstrokeColor.withValues(alpha: 0.6),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: primary, width: 1.5),
      ),
    );
  }
}

class _TemplateCard extends StatelessWidget {
  final TaskTemplateModel template;
  const _TemplateCard({required this.template});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final controller = Get.find<TaskTemplatesController>();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
              Expanded(
                child: Text(
                  template.name,
                  style: outfitBold(fontSize: 14, color: theme.MprimaryText),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    "£${template.price.toStringAsFixed(2)}",
                    style: outfitBold(fontSize: 14, color: successColor),
                  ),
                  if (template.requiresMarkup && template.itemCost != null)
                    Text(
                      "Cost: £${template.itemCost!.toStringAsFixed(2)}",
                      style: outfitRegular(
                        fontSize: 11,
                        color: theme.MsecondaryText,
                      ),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              if (template.category.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: theme.MsecondaryBackground,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    template.category,
                    style: outfitRegular(
                      fontSize: 10,
                      color: theme.MsecondaryText,
                    ),
                  ),
                ),
              if (template.requiresMarkup && template.markupValue != null)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    template.markupType == 'fixed'
                        ? "+£${template.markupValue!.toStringAsFixed(2)} markup"
                        : "+${template.markupValue!.toStringAsFixed(0)}% markup",
                    style: outfitMedium(
                      fontSize: 10,
                      color: Colors.blue.shade700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            template.description.isEmpty
                ? "No description"
                : template.description,
            style: outfitRegular(fontSize: 13, color: theme.MsecondaryText),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 12),
          const Divider(),
          Row(
            children: [
              IconButton(
                onPressed: () => ManageTaskTemplatesView.showTemplateModal(
                  context,
                  template,
                ),
                icon: const Icon(Icons.edit_outlined, size: 20, color: primary),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => controller.deleteTemplate(template.id),
                icon: Icon(
                  Icons.delete_outline,
                  size: 20,
                  color: errorRed.withValues(alpha: 0.7),
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
