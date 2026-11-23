import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/services/expense_category_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ManageCategoriesDialog extends StatefulWidget {
  final String tenantId;
  final List<Map<String, dynamic>> expenseCategories;
  final List<Map<String, dynamic>> expenses;
  final Future<void> Function() onRefresh;

  const ManageCategoriesDialog({
    super.key,
    required this.tenantId,
    required this.expenseCategories,
    required this.expenses,
    required this.onRefresh,
  });

  @override
  State<ManageCategoriesDialog> createState() => _ManageCategoriesDialogState();
}

class _ManageCategoriesDialogState extends State<ManageCategoriesDialog> {
  final ExpenseCategoryService _service = ExpenseCategoryService();
  final TextEditingController _searchCtrl = TextEditingController();

  bool _isLoading = false;
  String _editingId = '';
  final TextEditingController _editNameCtrl = TextEditingController();
  final TextEditingController _editDescCtrl = TextEditingController();

  List<Map<String, dynamic>> _categories = [];
  Map<String, int> _counts = {};

  @override
  void initState() {
    super.initState();
    _loadData();
    _searchCtrl.addListener(() {
      setState(() {});
    });
  }

  void _loadData() {
    setState(() {
      _categories = List<Map<String, dynamic>>.from(widget.expenseCategories);
      _counts = {};
      for (var e in widget.expenses) {
        final cid = e['category'] as String?;
        if (cid != null && cid.isNotEmpty) {
          _counts[cid] = (_counts[cid] ?? 0) + 1;
        }
      }
    });
  }

  Future<void> _refreshFromDb() async {
    setState(() => _isLoading = true);
    await widget.onRefresh();
    _loadData();
    setState(() => _isLoading = false);
  }

  Future<void> _handleReorder(int oldIndex, int newIndex) async {
    if (newIndex > oldIndex) newIndex -= 1;

    final active = _getFilteredActive();
    if (active.length !=
        _categories.where((c) => c['isArchived'] != true).length) {
      // Reordering is disabled while searching
      return;
    }

    setState(() {
      final activeList = _categories
          .where((c) => c['isArchived'] != true)
          .toList();
      final item = activeList.removeAt(oldIndex);
      activeList.insert(newIndex, item);

      final archivedList = _categories
          .where((c) => c['isArchived'] == true)
          .toList();
      _categories = [...activeList, ...archivedList];
    });

    try {
      final activeNow = _categories
          .where((c) => c['isArchived'] != true)
          .toList();
      final List<Map<String, dynamic>> updates = [];
      for (int i = 0; i < activeNow.length; i++) {
        updates.add({'id': activeNow[i]['id'], 'sortOrder': i + 1});
      }
      await _service.updateCategoriesOrder(updates);
      await _refreshFromDb();
    } catch (e) {
      Get.snackbar(
        'Error',
        'Failed to reorder: $e',
        backgroundColor: Colors.red.withOpacity(0.1),
      );
      _refreshFromDb(); // Revert
    }
  }

  void _startEdit(Map<String, dynamic> cat) {
    setState(() {
      _editingId = cat['id'];
      _editNameCtrl.text = cat['name'] ?? '';
      _editDescCtrl.text = cat['description'] ?? '';
    });
  }

  void _cancelEdit() {
    setState(() {
      _editingId = '';
      _editNameCtrl.clear();
      _editDescCtrl.clear();
    });
  }

  Future<void> _saveEdit() async {
    final name = _editNameCtrl.text.trim();
    if (name.isEmpty) {
      Get.snackbar('Error', 'Name is required');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final isDup = await _service.isDuplicateCategoryName(
        widget.tenantId,
        name,
        excludeId: _editingId,
      );
      if (isDup) {
        Get.snackbar('Error', 'Category name already exists');
        setState(() => _isLoading = false);
        return;
      }

      await _service.updateCategory(
        _editingId,
        name: name,
        description: _editDescCtrl.text,
      );
      _cancelEdit();
      await _refreshFromDb();
    } catch (e) {
      Get.snackbar('Error', 'Update failed: $e');
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteCategory(Map<String, dynamic> cat, int count) async {
    final confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final theme = ThemeConfig(ctx);
        return Dialog(
          backgroundColor: theme.McardBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 40,
          ),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 440),
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header: Icon + Title + Close ──
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Warning icon circle
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.red.shade600,
                        size: 26,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Delete Category',
                        style: outfitBold(
                          fontSize: 18,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => Navigator.pop(ctx, false),
                      borderRadius: BorderRadius.circular(20),
                      child: Icon(
                        Icons.close,
                        size: 20,
                        color: theme.MsecondaryText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // ── Category name ──
                Text(
                  cat['name'] ?? '',
                  style: outfitBold(fontSize: 16, color: theme.MprimaryText),
                ),
                const SizedBox(height: 12),

                // ── Usage count line ──
                if (count > 0) ...[
                  Text(
                    'This category is used by $count expense${count != 1 ? 's' : ''}.',
                    style: outfitRegular(
                      fontSize: 14,
                      color: theme.MsecondaryText,
                    ),
                  ),
                  const SizedBox(height: 12),
                  // ── Historical preservation notice ──
                  Text(
                    'Existing expenses and reports will keep their current category name. '
                    'This category will no longer be available when creating or editing expenses.',
                    style: outfitRegular(
                      fontSize: 14,
                      color: theme.MsecondaryText,
                    ),
                  ),
                ] else ...[
                  Text(
                    'This category has no expenses and will be permanently removed.',
                    style: outfitRegular(
                      fontSize: 14,
                      color: theme.MsecondaryText,
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // ── Confirmation question ──
                Text(
                  'Are you sure you want to continue?',
                  style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
                ),
                const SizedBox(height: 24),

                // ── Action buttons (full-width, side by side) ──
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx, false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: theme.MprimaryText,
                          side: BorderSide(color: theme.MstrokeColor),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: outfitMedium(
                            fontSize: 15,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.pop(ctx, true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red.shade600,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          'Delete',
                          style: outfitMedium(
                            fontSize: 15,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );

    if (confirm != true) return;

    setState(() => _isLoading = true);
    try {
      await _service.deleteCategory(cat['id']);
      await _refreshFromDb();
    } catch (e) {
      debugPrint('Failed to delete: $e');
      setState(() => _isLoading = false);
    }
  }

  List<Map<String, dynamic>> _getFilteredActive() {
    final query = _searchCtrl.text.toLowerCase();
    return _categories.where((c) {
      if (c['isArchived'] == true) return false;
      if (query.isEmpty) return true;
      final name = (c['name'] as String? ?? '').toLowerCase();
      final desc = (c['description'] as String? ?? '').toLowerCase();
      return name.contains(query) || desc.contains(query);
    }).toList();
  }

  void _showAddDialog() {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        final theme = ThemeConfig(ctx);
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            final isNameEmpty = nameCtrl.text.trim().isEmpty;

            // Rebuild dialog when text changes
            nameCtrl.addListener(() {
              if (ctx.mounted) {
                setStateDialog(() {});
              }
            });

            return Dialog(
              backgroundColor: theme.McardBackground,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxWidth: 440),
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Add Category',
                          style: outfitBold(
                            fontSize: 20,
                            color: theme.MprimaryText,
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.close,
                            color: theme.MsecondaryText,
                            size: 20,
                          ),
                          onPressed: () => Navigator.pop(ctx),
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Category Name Label
                    Row(
                      children: [
                        Text(
                          'Category Name',
                          style: outfitMedium(
                            fontSize: 14,
                            color: theme.MprimaryText,
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Text(
                          '*',
                          style: TextStyle(
                            color: Colors.red,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Category Name Field
                    TextField(
                      controller: nameCtrl,
                      onChanged: (val) {
                        setStateDialog(() {});
                      },
                      style: outfitRegular(
                        fontSize: 14,
                        color: theme.MprimaryText,
                      ),
                      decoration: InputDecoration(
                        hintText: 'e.g. Office Supplies',
                        hintStyle: outfitRegular(
                          fontSize: 14,
                          color: theme.MsecondaryText,
                        ),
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
                          borderSide: const BorderSide(
                            color: Colors.blue,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Description Label
                    Text(
                      'Description',
                      style: outfitMedium(
                        fontSize: 14,
                        color: theme.MprimaryText,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Description Field
                    TextField(
                      controller: descCtrl,
                      style: outfitRegular(
                        fontSize: 14,
                        color: theme.MprimaryText,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Optional description',
                        hintStyle: outfitRegular(
                          fontSize: 14,
                          color: theme.MsecondaryText,
                        ),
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
                          borderSide: const BorderSide(
                            color: Colors.blue,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Actions Row
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(ctx),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: theme.MprimaryText,
                              side: BorderSide(color: theme.MstrokeColor),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            child: Text(
                              'Cancel',
                              style: outfitMedium(
                                fontSize: 14,
                                color: theme.MprimaryText,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: isNameEmpty
                                ? null
                                : () async {
                                    final name = nameCtrl.text.trim();
                                    if (name.isEmpty) return;

                                    Navigator.pop(ctx);
                                    setState(() => _isLoading = true);

                                    try {
                                      final isDup = await _service
                                          .isDuplicateCategoryName(
                                            widget.tenantId,
                                            name,
                                          );
                                      if (isDup) {
                                        Get.snackbar(
                                          'Error',
                                          'Category name already exists',
                                        );
                                      } else {
                                        final maxSort = _categories.fold<int>(
                                          0,
                                          (max, e) {
                                            final s =
                                                (e['sortOrder'] as num?)
                                                    ?.toInt() ??
                                                0;
                                            return s > max ? s : max;
                                          },
                                        );

                                        await _service.addCategory(
                                          tenantId: widget.tenantId,
                                          name: name,
                                          description: descCtrl.text,
                                          sortOrder: maxSort + 1,
                                        );
                                        await _refreshFromDb();
                                      }
                                    } catch (e) {
                                      Get.snackbar(
                                        'Error',
                                        'Failed to add: $e',
                                      );
                                    }
                                    setState(() => _isLoading = false);
                                  },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1D4ED8),
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: const Color(0xFF93C5FD),
                              disabledForegroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.add, size: 16),
                                const SizedBox(width: 4),
                                Text(
                                  'Create Category',
                                  style: outfitMedium(
                                    fontSize: 14,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final active = _getFilteredActive();
    final hasSearch = _searchCtrl.text.isNotEmpty;

    return Dialog(
      backgroundColor: theme.McardBackground,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Manage Categories',
                    style: outfitBold(fontSize: 20, color: theme.MprimaryText),
                  ),
                  IconButton(
                    icon: Icon(Icons.close, color: theme.MsecondaryText),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            Divider(height: 1, color: theme.MstrokeColor),

            // Toolbar (Search + Add)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      style: outfitRegular(
                        fontSize: 14,
                        color: theme.MprimaryText,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search categories...',
                        hintStyle: TextStyle(color: theme.MsecondaryText),
                        prefixIcon: Icon(
                          Icons.search,
                          size: 20,
                          color: theme.MsecondaryText,
                        ),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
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
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    onPressed: _isLoading ? null : _showAddDialog,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF1D4ED8),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('Add Category'),
                  ),
                ],
              ),
            ),
            if (!_isLoading && active.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Active Categories',
                      style: outfitBold(
                        fontSize: 16,
                        color: theme.MprimaryText,
                      ),
                    ),
                    Text(
                      '${active.length}',
                      style: outfitRegular(
                        fontSize: 14,
                        color: theme.MsecondaryText,
                      ),
                    ),
                  ],
                ),
              ),

            // List Area
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : active.isEmpty
                  ? Center(
                      child: Text(
                        hasSearch
                            ? 'No categories found'
                            : 'No active categories. Add one above.',
                        style: outfitRegular(
                          fontSize: 14,
                          color: theme.MsecondaryText,
                        ),
                      ),
                    )
                  : ReorderableListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      itemCount: active.length,
                      buildDefaultDragHandles:
                          !hasSearch, // disable drag when searching
                      onReorder: _handleReorder,
                      itemBuilder: (context, index) {
                        final cat = active[index];
                        final id = cat['id'];
                        final isEditing = id == _editingId;
                        final count =
                            _counts[cat['name']] ??
                            0; // The old system uses category names, update if it uses IDs

                        return Container(
                          key: ValueKey(id),
                          margin: const EdgeInsets.only(bottom: 8),
                          decoration: BoxDecoration(
                            color: theme.McardBackground,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: theme.MstrokeColor),
                          ),
                          child: isEditing
                              ? _buildEditRow(theme)
                              : _buildViewRow(theme, cat, count, hasSearch),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildViewRow(
    ThemeConfig theme,
    Map<String, dynamic> cat,
    int count,
    bool hasSearch,
  ) {
    final hasDesc = (cat['description'] ?? '').toString().trim().isNotEmpty;
    final catDesc = (cat['description'] ?? '').toString().trim();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      child: Row(
        children: [
          if (!hasSearch) ...[
            Icon(
              Icons.drag_indicator,
              size: 20,
              color: theme.MsecondaryText.withValues(alpha: 0.5),
            ),
            const SizedBox(width: 8),
          ],
          Icon(
            Icons.local_offer_outlined,
            size: 16,
            color: theme.MsecondaryText,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  cat['name'] ?? '',
                  style: outfitMedium(fontSize: 15, color: theme.MprimaryText),
                ),
                const SizedBox(height: 2),
                Text(
                  hasDesc
                      ? '$catDesc • $count expense${count != 1 ? 's' : ''}'
                      : '$count expense${count != 1 ? 's' : ''}',
                  style: outfitRegular(
                    fontSize: 12,
                    color: theme.MsecondaryText,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: Icon(
                  Icons.edit_outlined,
                  size: 18,
                  color: theme.MsecondaryText,
                ),
                onPressed: () => _startEdit(cat),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                splashRadius: 18,
              ),
              const SizedBox(width: 4),
              IconButton(
                icon: Icon(
                  Icons.delete_outline,
                  size: 18,
                  color: Colors.red.withValues(alpha: 0.7),
                ),
                onPressed: () => _deleteCategory(cat, count),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                splashRadius: 18,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEditRow(ThemeConfig theme) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _editNameCtrl,
                  style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
                  decoration: InputDecoration(
                    hintText: 'Category name',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderSide: BorderSide(color: theme.MstrokeColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: theme.MstrokeColor),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _editDescCtrl,
                  style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
                  decoration: InputDecoration(
                    hintText: 'Description',
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 10,
                    ),
                    border: OutlineInputBorder(
                      borderSide: BorderSide(color: theme.MstrokeColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderSide: BorderSide(color: theme.MstrokeColor),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: _cancelEdit,
                child: Text(
                  'Cancel',
                  style: outfitMedium(
                    fontSize: 13,
                    color: theme.MsecondaryText,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _saveEdit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue.shade600,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  minimumSize: const Size(0, 36),
                ),
                child: const Text('Save', style: TextStyle(fontSize: 13)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
