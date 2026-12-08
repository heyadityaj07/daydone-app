import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/quote_templates_controller.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CreateEditQuoteTemplateView extends StatefulWidget {
  final QuoteTemplateModel? existing;

  const CreateEditQuoteTemplateView({super.key, this.existing});

  @override
  State<CreateEditQuoteTemplateView> createState() =>
      _CreateEditQuoteTemplateViewState();
}

class _CreateEditQuoteTemplateViewState
    extends State<CreateEditQuoteTemplateView> {
  static const Color _webPurple = Color(0xFF7C3AED);
  static const Color _webGreen = Color(0xFF16A34A);

  final QuoteTemplatesController _controller =
      Get.find<QuoteTemplatesController>();

  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;

  late List<Map<String, dynamic>> _groups;
  late List<Map<String, dynamic>> _items;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.existing?.name ?? '');
    _descCtrl = TextEditingController(text: widget.existing?.description ?? '');
    _groups = widget.existing != null
        ? widget.existing!.lineItemGroups
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : [];
    _items = widget.existing != null
        ? widget.existing!.lineItems
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : [];
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    super.dispose();
  }

  void _addGroup() {
    final id = 'grp_${DateTime.now().millisecondsSinceEpoch}_${_groups.length}';
    setState(() {
      _groups.add({
        'id': id,
        'name': 'Group ${_groups.length + 1}',
        'isPackage': false,
        'isRequired': false,
      });
    });
  }

  void _addLineItem({String? groupId}) {
    setState(() {
      _items.add({
        'id': 'item_${DateTime.now().millisecondsSinceEpoch}_${_items.length}',
        'name': '',
        'description': '',
        'category': '',
        'quantity': 1.0,
        'price': 0.0,
        'isMandatory': false,
        'showLinePricing': true,
        if (groupId != null) 'groupId': groupId,
      });
    });
  }

  Future<void> _openTaskTemplatePicker(ThemeConfig theme) async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    List<Map<String, dynamic>> taskTemplates = [];
    try {
      final snap = await FirebaseFirestore.instance
          .collection('taskTemplates')
          .where('tenantId', isEqualTo: tenantId)
          .orderBy('createdAt', descending: true)
          .get();
      taskTemplates = snap.docs
          .map((d) => {'id': d.id, ...d.data()})
          .toList();
    } catch (_) {
      final snap = await FirebaseFirestore.instance
          .collection('taskTemplates')
          .where('tenantId', isEqualTo: tenantId)
          .get();
      taskTemplates = snap.docs
          .map((d) => {'id': d.id, ...d.data()})
          .toList();
    }

    if (!mounted) return;

    String searchQuery = '';
    final Set<String> selectedIds = {};

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          final q = searchQuery.trim().toLowerCase();
          final filtered = taskTemplates.where((t) {
            final name = (t['name'] ?? '').toString().toLowerCase();
            final desc = (t['description'] ?? '').toString().toLowerCase();
            return q.isEmpty || name.contains(q) || desc.contains(q);
          }).toList();

          return Dialog(
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            backgroundColor: theme.McardBackground,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Select Line Item Templates',
                        style: outfitBold(
                          fontSize: 16,
                          color: theme.MprimaryText,
                        ),
                      ),
                      IconButton(
                        icon: Icon(Icons.close, color: theme.MsecondaryText),
                        onPressed: () => Navigator.of(ctx).pop(),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    onChanged: (v) => setDialogState(() => searchQuery = v),
                    style: outfitRegular(
                      fontSize: 14,
                      color: theme.MprimaryText,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Search templates...',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 280),
                  child: filtered.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'No line item templates found.',
                            style: outfitRegular(
                              fontSize: 13,
                              color: theme.MsecondaryText,
                            ),
                          ),
                        )
                      : ListView.separated(
                          shrinkWrap: true,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 6),
                          itemBuilder: (_, i) {
                            final t = filtered[i];
                            final id = (t['id'] ?? '').toString();
                            final isSelected = selectedIds.contains(id);
                            final rawP = t['price'];
                            final double? parsedPrice = rawP is num
                                ? rawP.toDouble()
                                : double.tryParse(rawP?.toString() ?? '');

                            return GestureDetector(
                              onTap: () {
                                setDialogState(() {
                                  if (isSelected) {
                                    selectedIds.remove(id);
                                  } else {
                                    selectedIds.add(id);
                                  }
                                });
                              },
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? _webPurple.withValues(alpha: 0.06)
                                      : theme.McardBackground,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isSelected
                                        ? _webPurple
                                        : theme.MstrokeColor,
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
                                                  (t['name'] ?? '').toString(),
                                                  style: outfitMedium(
                                                    fontSize: 14,
                                                    color: theme.MprimaryText,
                                                  ),
                                                ),
                                              ),
                                              if (parsedPrice != null)
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                    horizontal: 8,
                                                    vertical: 2,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        const Color(0xFFDCFCE7),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            6),
                                                  ),
                                                  child: Text(
                                                    '£${parsedPrice.toStringAsFixed(2)}',
                                                    style: const TextStyle(
                                                      fontSize: 11,
                                                      color: Color(0xFF16A34A),
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          if ((t['description'] ?? '')
                                              .toString()
                                              .trim()
                                              .isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              t['description'].toString(),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: outfitRegular(
                                                fontSize: 12,
                                                color: theme.MsecondaryText,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Icon(
                                      isSelected
                                          ? Icons.check_circle
                                          : Icons.circle_outlined,
                                      color: isSelected
                                          ? _webPurple
                                          : Colors.grey.shade400,
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: selectedIds.isEmpty
                              ? null
                              : () {
                                  setState(() {
                                    for (final id in selectedIds) {
                                      final tpl = taskTemplates.firstWhereOrNull(
                                        (t) => (t['id'] ?? '').toString() == id,
                                      );
                                      if (tpl == null) continue;
                                      final rawP = tpl['price'];
                                      final p = rawP is num
                                          ? rawP.toDouble()
                                          : double.tryParse(
                                                  rawP?.toString() ?? '') ??
                                              0.0;
                                      _items.add({
                                        'id':
                                            'item_${DateTime.now().millisecondsSinceEpoch}_${_items.length}',
                                        'name': (tpl['name'] ?? '')
                                            .toString()
                                            .trim(),
                                        'description':
                                            (tpl['description'] ?? '')
                                                .toString()
                                                .trim(),
                                        'category': (tpl['category'] ?? '')
                                            .toString()
                                            .trim(),
                                        'price': p,
                                        'quantity': 1.0,
                                        'isMandatory': false,
                                        'showLinePricing': true,
                                        'sourceTemplateId': id,
                                      });
                                    }
                                  });
                                  Navigator.of(ctx).pop();
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _webPurple,
                            foregroundColor: Colors.white,
                          ),
                          child: Text('Add (${selectedIds.length})'),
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

  Future<void> _save() async {
    if (_isSaving) return;
    if (_nameCtrl.text.trim().isEmpty) {
      AppSnackbar().show(
        title: 'Validation',
        message: 'Please enter a template name',
        type: SnackType.warning,
      );
      return;
    }

    setState(() => _isSaving = true);
    final validItems = _items
        .where((e) => (e['name'] ?? '').toString().trim().isNotEmpty)
        .toList();

    final ok = await _controller.saveTemplate(
      id: widget.existing?.id,
      name: _nameCtrl.text,
      description: _descCtrl.text,
      lineItems: validItems,
      lineItemGroups: _groups,
    );
    if (mounted) {
      setState(() => _isSaving = false);
      if (ok) {
        Get.back();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Scaffold(
      backgroundColor: theme.navBgColor,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar & actions
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.arrow_back,
                          size: 18,
                          color: theme.MsecondaryText,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          "Back to Quote Templates",
                          style: outfitMedium(
                            fontSize: 13,
                            color: theme.MsecondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.existing == null
                                  ? "Create Quote Template"
                                  : "Edit Quote Template",
                              style: outfitBold(
                                fontSize: 20,
                                color: theme.MprimaryText,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              "Build a reusable grouped quotation structure.",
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
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: _isSaving ? null : () => Get.back(),
                        style: OutlinedButton.styleFrom(
                          side: BorderSide(color: theme.MstrokeColor),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(
                          "Cancel",
                          style: outfitMedium(
                            fontSize: 13,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        onPressed: _isSaving ? null : _save,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.save_outlined,
                                size: 16,
                                color: Colors.white,
                              ),
                        label: Text(
                          "Save Template",
                          style: outfitMedium(fontSize: 13, color: white),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _webPurple,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: 0,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Body
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                child: Column(
                  children: [
                    // Card 1: Name, Description, Info banner
                    Container(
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
                          Text(
                            "Template Name *",
                            style: outfitMedium(
                              fontSize: 13,
                              color: theme.MprimaryText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _nameCtrl,
                            maxLength: 120,
                            onChanged: (_) => setState(() {}),
                            style: outfitRegular(
                              fontSize: 14,
                              color: theme.MprimaryText,
                            ),
                            decoration: InputDecoration(
                              hintText: "e.g., Standard office deep clean",
                              hintStyle: outfitRegular(
                                fontSize: 13,
                                color: theme.MsecondaryText,
                              ),
                              counterText:
                                  "${_nameCtrl.text.length} / 120 characters",
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    BorderSide(color: theme.MstrokeColor),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    BorderSide(color: theme.MstrokeColor),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            "Description",
                            style: outfitMedium(
                              fontSize: 13,
                              color: theme.MprimaryText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextField(
                            controller: _descCtrl,
                            maxLines: 2,
                            style: outfitRegular(
                              fontSize: 14,
                              color: theme.MprimaryText,
                            ),
                            decoration: InputDecoration(
                              hintText:
                                  "Optional note about when to use this template...",
                              hintStyle: outfitRegular(
                                fontSize: 13,
                                color: theme.MsecondaryText,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    BorderSide(color: theme.MstrokeColor),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                                borderSide:
                                    BorderSide(color: theme.MstrokeColor),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: _webPurple.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: _webPurple.withValues(alpha: 0.25),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Icon(
                                  Icons.info_outline,
                                  size: 16,
                                  color: _webPurple,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    "This template stores line items, groups, package settings and mandatory flags. Payment terms, discounts, customer details and job lifecycle data are never included.",
                                    style: outfitRegular(
                                      fontSize: 12,
                                      color: theme.isDarkMode
                                          ? const Color(0xFFC4B5FD)
                                          : const Color(0xFF5B21B6),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Card 2: Groups and Line Items
                    Container(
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
                            children: [
                              Icon(
                                Icons.description_outlined,
                                size: 18,
                                color: theme.MprimaryText,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Groups and Line Items",
                                      style: outfitBold(
                                        fontSize: 15,
                                        color: theme.MprimaryText,
                                      ),
                                    ),
                                    Text(
                                      "${_items.length} line items · ${_groups.length} groups",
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
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 12,
                            runSpacing: 8,
                            children: [
                              GestureDetector(
                                onTap: _addGroup,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.add_circle_outline,
                                      size: 15,
                                      color: _webPurple,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      "Add group",
                                      style: outfitMedium(
                                        fontSize: 12,
                                        color: _webPurple,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              GestureDetector(
                                onTap: () => _addLineItem(),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.add_circle_outline,
                                      size: 15,
                                      color: Color(0xFF4F46E5),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      "Add line item",
                                      style: outfitMedium(
                                        fontSize: 12,
                                        color: const Color(0xFF4F46E5),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              GestureDetector(
                                onTap: () => _openTaskTemplatePicker(theme),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.description_outlined,
                                      size: 15,
                                      color: _webGreen,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      "Add from line item templates",
                                      style: outfitMedium(
                                        fontSize: 12,
                                        color: _webGreen,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          if (_items.isEmpty && _groups.isEmpty)
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 32,
                              ),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: theme.MstrokeColor,
                                  style: BorderStyle.solid,
                                ),
                              ),
                              child: Column(
                                children: [
                                  Icon(
                                    Icons.description_outlined,
                                    size: 36,
                                    color: theme.MsecondaryText
                                        .withValues(alpha: 0.5),
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    "No line items yet",
                                    style: outfitMedium(
                                      fontSize: 14,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "Add a line item, or add a group first to build a package.",
                                    textAlign: TextAlign.center,
                                    style: outfitRegular(
                                      fontSize: 12,
                                      color: theme.MsecondaryText,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                          if (_groups.isNotEmpty) ...[
                            ...List.generate(_groups.length, (gIdx) {
                              final grp = _groups[gIdx];
                              final grpId = (grp['id'] ?? '').toString();
                              final isPackage = grp['isPackage'] == true;
                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: _webPurple.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: _webPurple.withValues(alpha: 0.3),
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        Expanded(
                                          child: TextFormField(
                                            key: ValueKey('grp_name_$grpId'),
                                            initialValue:
                                                (grp['name'] ?? '').toString(),
                                            onChanged: (v) => grp['name'] = v,
                                            style: outfitMedium(
                                              fontSize: 14,
                                              color: theme.MprimaryText,
                                            ),
                                            decoration: const InputDecoration(
                                              labelText: 'Group Name',
                                              isDense: true,
                                            ),
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            size: 18,
                                            color: Colors.red,
                                          ),
                                          onPressed: () {
                                            setState(() {
                                              _groups.removeAt(gIdx);
                                              for (final item in _items) {
                                                if (item['groupId'] == grpId) {
                                                  item.remove('groupId');
                                                }
                                              }
                                            });
                                          },
                                        ),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Checkbox(
                                          value: isPackage,
                                          activeColor: _webPurple,
                                          onChanged: (v) => setState(
                                            () => grp['isPackage'] = v == true,
                                          ),
                                        ),
                                        Text(
                                          "Package group",
                                          style: outfitRegular(
                                            fontSize: 12,
                                            color: theme.MprimaryText,
                                          ),
                                        ),
                                        const Spacer(),
                                        TextButton.icon(
                                          onPressed: () =>
                                              _addLineItem(groupId: grpId),
                                          icon: const Icon(Icons.add, size: 15),
                                          label: const Text('Add item'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],

                          ...List.generate(_items.length, (i) {
                            final item = _items[i];
                            final itemKey =
                                (item['id'] ?? 'idx_$i').toString();
                            final isMandatory = item['isMandatory'] == true;
                            return Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                border: Border.all(color: theme.MstrokeColor),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Column(
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextFormField(
                                          key: ValueKey('item_name_$itemKey'),
                                          initialValue:
                                              (item['name'] ?? '').toString(),
                                          onChanged: (v) => item['name'] = v,
                                          style: outfitRegular(
                                            fontSize: 13,
                                            color: theme.MprimaryText,
                                          ),
                                          decoration: const InputDecoration(
                                            labelText: 'Line Item Name',
                                            isDense: true,
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          size: 18,
                                          color: Colors.red,
                                        ),
                                        onPressed: () => setState(
                                          () => _items.removeAt(i),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  TextFormField(
                                    key: ValueKey('item_desc_$itemKey'),
                                    initialValue:
                                        (item['description'] ?? '').toString(),
                                    onChanged: (v) => item['description'] = v,
                                    style: outfitRegular(
                                      fontSize: 13,
                                      color: theme.MprimaryText,
                                    ),
                                    decoration: const InputDecoration(
                                      labelText: 'Description',
                                      isDense: true,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: TextFormField(
                                          key: ValueKey('item_qty_$itemKey'),
                                          initialValue:
                                              (item['quantity'] ?? 1)
                                                  .toString(),
                                          keyboardType: const TextInputType
                                              .numberWithOptions(
                                            decimal: true,
                                          ),
                                          onChanged: (v) => item['quantity'] =
                                              double.tryParse(v) ?? 1.0,
                                          style: outfitRegular(
                                            fontSize: 13,
                                            color: theme.MprimaryText,
                                          ),
                                          decoration: const InputDecoration(
                                            labelText: 'Qty',
                                            isDense: true,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: TextFormField(
                                          key: ValueKey('item_price_$itemKey'),
                                          initialValue:
                                              (item['price'] ?? 0).toString(),
                                          keyboardType: const TextInputType
                                              .numberWithOptions(
                                            decimal: true,
                                          ),
                                          onChanged: (v) => item['price'] =
                                              double.tryParse(v) ?? 0.0,
                                          style: outfitRegular(
                                            fontSize: 13,
                                            color: theme.MprimaryText,
                                          ),
                                          decoration: const InputDecoration(
                                            labelText: 'Price (£)',
                                            isDense: true,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Checkbox(
                                        value: isMandatory,
                                        activeColor: _webPurple,
                                        onChanged: (v) => setState(
                                          () =>
                                              item['isMandatory'] = v == true,
                                        ),
                                      ),
                                      Text(
                                        'Mandatory',
                                        style: outfitRegular(
                                          fontSize: 12,
                                          color: theme.MprimaryText,
                                        ),
                                      ),
                                      if (_groups.isNotEmpty) ...[
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: DropdownButtonFormField<String?>(
                                            key: ValueKey(
                                              'item_grp_${itemKey}_${item['groupId']}',
                                            ),
                                            initialValue: _groups.any(
                                              (g) => g['id'] == item['groupId'],
                                            )
                                                ? item['groupId']?.toString()
                                                : null,
                                            isExpanded: true,
                                            decoration: const InputDecoration(
                                              labelText: 'Group',
                                              isDense: true,
                                            ),
                                            items: [
                                              const DropdownMenuItem<String?>(
                                                value: null,
                                                child: Text('Ungrouped'),
                                              ),
                                              ..._groups.map(
                                                (g) => DropdownMenuItem<String?>(
                                                  value: g['id']?.toString(),
                                                  child: Text(
                                                    (g['name'] ?? 'Group')
                                                        .toString(),
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ),
                                            ],
                                            onChanged: (v) => setState(() {
                                              if (v == null) {
                                                item.remove('groupId');
                                              } else {
                                                item['groupId'] = v;
                                              }
                                            }),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
