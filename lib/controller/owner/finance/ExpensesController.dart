import 'dart:async';
import 'dart:io';
import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:file_picker/file_picker.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';

class ExpensesController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Real-time Lists
  final expenses = <Map<String, dynamic>>[].obs;
  final categories = <Map<String, dynamic>>[].obs;

  // Loading state
  var isLoading = true.obs;

  // Filter States
  var searchQuery = "".obs;
  var activeTab = "all".obs; // all, job, business
  var categoryFilter = "".obs; // categoryId or empty
  var dateFrom = Rxn<DateTime>();
  var dateTo = Rxn<DateTime>();
  var showArchived = false.obs;
  var viewMode = "card".obs; // card or list
  var currentPage = 1.obs;

  // Category Form State
  final categoryNameController = TextEditingController();

  // Expense Form State
  final amountController = TextEditingController();
  final descController = TextEditingController();
  final supplierController = TextEditingController();
  final notesController = TextEditingController();
  var selectedCatId = RxnString();
  var incurredAt = DateTime.now().obs;
  final localReceipts = <Map<String, dynamic>>[].obs;
  var isEditing = false.obs;
  var showCategoryError = false.obs;
  var expenseReference = "".obs;
  String? editingExpenseId;

  // Subscriptions
  StreamSubscription? _expensesSub;
  StreamSubscription? _categoriesSub;

  // User Role Check
  var isOwner = false.obs;

  @override
  void onInit() {
    super.onInit();
    final role = AppPreferences.getRole() ?? 'owner';
    isOwner.value = (role == 'owner' || role == 'admin');
    _startSubscriptions();
  }

  void _startSubscriptions() {
    final tenantId = AppPreferences.getTenantId() ?? '';
    if (tenantId.isEmpty) {
      isLoading.value = false;
      return;
    }

    isLoading.value = true;

    // Listen to Expenses
    _expensesSub?.cancel();
    _expensesSub = _db
        .collection('expenses')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen((snap) {
      final list = snap.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();

      // Sort by createdAt descending (fallback to incurredAt)
      list.sort((a, b) {
        final dynamic tA = a['createdAt'] ?? a['incurredAt'];
        final dynamic tB = b['createdAt'] ?? b['incurredAt'];
        DateTime dtA = DateTime.fromMillisecondsSinceEpoch(0);
        DateTime dtB = DateTime.fromMillisecondsSinceEpoch(0);
        
        if (tA is Timestamp) {
          dtA = tA.toDate();
        } else if (tA is String) {
          dtA = DateTime.tryParse(tA) ?? dtA;
        } else if (tA is DateTime) {
          dtA = tA;
        }

        if (tB is Timestamp) {
          dtB = tB.toDate();
        } else if (tB is String) {
          dtB = DateTime.tryParse(tB) ?? dtB;
        } else if (tB is DateTime) {
          dtB = tB;
        }

        return dtB.compareTo(dtA);
      });

      expenses.assignAll(list);
      isLoading.value = false;
    }, onError: (e) {
      debugPrint("ExpensesController: Error listening to expenses: $e");
      isLoading.value = false;
    });

    // Listen to Expense Categories
    _categoriesSub?.cancel();
    _categoriesSub = _db
        .collection('expenseCategories')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen((snap) {
      final list = snap.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();

      // Sort locally by sortOrder
      list.sort((a, b) {
        final orderA = (a['sortOrder'] as num?)?.toInt() ?? 999;
        final orderB = (b['sortOrder'] as num?)?.toInt() ?? 999;
        return orderA.compareTo(orderB);
      });

      categories.assignAll(list);
    }, onError: (e) {
      debugPrint("ExpensesController: Error listening to categories: $e");
    });
  }

  @override
  void onClose() {
    _expensesSub?.cancel();
    _categoriesSub?.cancel();
    categoryNameController.dispose();
    amountController.dispose();
    descController.dispose();
    supplierController.dispose();
    notesController.dispose();
    super.onClose();
  }

  // ─────────────────────────────────────────
  //  COMPUTED PROPERTIES (MVVM)
  // ─────────────────────────────────────────
  List<Map<String, dynamic>> get filteredExpenses {
    final showArch = showArchived.value;
    final tab = activeTab.value;
    final q = searchQuery.value.toLowerCase();
    final catFilter = categoryFilter.value;
    final from = dateFrom.value;
    final to = dateTo.value;

    return expenses.where((e) {
      final String status = e['status'] ?? 'active';
      if (!showArch && status == 'archived') return false;
      if (showArch && status != 'archived') return false;

      final String type = e['type'] ?? 'business';
      if (tab == 'job' && type != 'job') return false;
      if (tab == 'business' && type != 'business') return false;

      if (q.isNotEmpty) {
        final ref = (e['expenseReference'] ?? '').toString().toLowerCase();
        final jobRef = (e['jobReference'] ?? '').toString().toLowerCase();
        final custName = (e['customerName'] ?? '').toString().toLowerCase();
        final supplier = (e['supplier'] ?? '').toString().toLowerCase();
        final catName = (e['categoryName'] ?? '').toString().toLowerCase();
        final desc = (e['description'] ?? '').toString().toLowerCase();
        final notes = (e['notes'] ?? '').toString().toLowerCase();

        final matches = ref.contains(q) ||
            jobRef.contains(q) ||
            custName.contains(q) ||
            supplier.contains(q) ||
            catName.contains(q) ||
            desc.contains(q) ||
            notes.contains(q);

        if (!matches) return false;
      }

      if (catFilter.isNotEmpty && e['categoryId'] != catFilter) return false;

      if (from != null || to != null) {
        final dynamic incurredField = e['incurredAt'];
        if (incurredField == null) return false;
        DateTime incurred;
        if (incurredField is Timestamp) {
          incurred = incurredField.toDate();
        } else {
          incurred = DateTime.tryParse(incurredField.toString()) ?? DateTime.fromMillisecondsSinceEpoch(0);
        }

        if (from != null && incurred.isBefore(DateTime(from.year, from.month, from.day))) {
          return false;
        }
        if (to != null && incurred.isAfter(DateTime(to.year, to.month, to.day, 23, 59, 59))) {
          return false;
        }
      }

      return true;
    }).toList();
  }

  // Summary Metrics calculations
  double get totalAmt {
    final active = expenses.where((e) => e['status'] != 'archived');
    return active.fold(0.0, (tot, e) => tot + (double.tryParse(e['amount'].toString()) ?? 0.0));
  }

  double get jobAmt {
    final active = expenses.where((e) => e['status'] != 'archived' && e['type'] == 'job');
    return active.fold(0.0, (tot, e) => tot + (double.tryParse(e['amount'].toString()) ?? 0.0));
  }

  double get businessAmt {
    final active = expenses.where((e) => e['status'] != 'archived' && e['type'] == 'business');
    return active.fold(0.0, (tot, e) => tot + (double.tryParse(e['amount'].toString()) ?? 0.0));
  }

  double get archivedAmt {
    final archived = expenses.where((e) => e['status'] == 'archived');
    return archived.fold(0.0, (tot, e) => tot + (double.tryParse(e['amount'].toString()) ?? 0.0));
  }

  int get activeCount => expenses.where((e) => e['status'] != 'archived').length;
  int get jobCount => expenses.where((e) => e['status'] != 'archived' && e['type'] == 'job').length;
  int get businessCount => expenses.where((e) => e['status'] != 'archived' && e['type'] == 'business').length;
  int get archivedCount => expenses.where((e) => e['status'] == 'archived').length;

  // Pagination getters
  int get totalPages {
    final len = filteredExpenses.length;
    if (len == 0) return 1;
    return (len / 15).ceil();
  }

  int get startIndex => (currentPage.value - 1) * 15;
  int get endIndex {
    final end = currentPage.value * 15;
    final len = filteredExpenses.length;
    return end > len ? len : end;
  }

  List<Map<String, dynamic>> get paginatedExpenses {
    final filtered = filteredExpenses;
    if (filtered.isEmpty) return [];
    final start = startIndex;
    final end = endIndex;
    if (start >= filtered.length) return [];
    return filtered.sublist(start, end);
  }

  // ─────────────────────────────────────────
  //  FORM INITIALIZATION & MANAGEMENT
  // ─────────────────────────────────────────
  void initAddExpense() {
    amountController.clear();
    descController.clear();
    supplierController.clear();
    notesController.clear();
    selectedCatId.value = null;
    showCategoryError.value = false;
    expenseReference.value = "";
    incurredAt.value = DateTime.now();
    localReceipts.clear();
    isEditing.value = false;
    editingExpenseId = null;
  }

  void initEditExpense(Map<String, dynamic> expense) {
    amountController.text = (expense['amount'] ?? '').toString();
    descController.text = (expense['description'] ?? '').toString();
    supplierController.text = (expense['supplier'] ?? '').toString();
    notesController.text = (expense['notes'] ?? '').toString();
    selectedCatId.value = expense['categoryId'];
    showCategoryError.value = false;
    expenseReference.value = (expense['expenseReference'] ?? '').toString();
    
    final incurredVal = expense['incurredAt'];
    if (incurredVal is Timestamp) {
      incurredAt.value = incurredVal.toDate();
    } else if (incurredVal is String) {
      incurredAt.value = DateTime.tryParse(incurredVal) ?? DateTime.now();
    } else if (incurredVal is DateTime) {
      incurredAt.value = incurredVal;
    } else {
      incurredAt.value = DateTime.now();
    }

    if (expense['receipts'] != null) {
      final List<dynamic> raw = expense['receipts'] as List? ?? [];
      final parsed = raw.map<Map<String, dynamic>>((r) {
        if (r is Map) return Map<String, dynamic>.from(r);
        if (r is String) {
          return {
            'url': r,
            'fileType': r.toLowerCase().contains('.pdf') ? 'application/pdf' : 'image/jpeg',
            'fileName': r.split('/').last.split('?').first,
          };
        }
        return {};
      }).where((r) => r.isNotEmpty);
      localReceipts.addAll(parsed);
    }
    isEditing.value = true;
    editingExpenseId = expense['id'];
  }

  Future<void> pickReceiptFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'png', 'gif', 'pdf'],
        withData: true,
      );
      if (result != null && (result.files.single.path != null || result.files.single.bytes != null)) {
        final file = result.files.single;
        if (file.size > 10 * 1024 * 1024) {
          AppSnackbar().show(
            title: "Error",
            message: "File size exceeds 10MB limit.",
            type: SnackType.error,
          );
          return;
        }
        localReceipts.add({
          'fileName': file.name,
          'path': file.path,
          'bytes': file.bytes,
          'fileSize': file.size,
          'fileType': file.extension == 'pdf' ? 'application/pdf' : 'image/jpeg',
        });
      }
    } catch (e) {
      debugPrint("ExpensesController: Error picking file: $e");
    }
  }

  void removeLocalReceipt(int index) {
    if (index >= 0 && index < localReceipts.length) {
      localReceipts.removeAt(index);
    }
  }

  Future<void> saveCurrentExpense() async {
    final double amt = double.tryParse(amountController.text) ?? 0.0;
    final cat = categories.firstWhereOrNull((c) => c['id'] == selectedCatId.value);
    final catName = cat != null ? cat['name'] : 'Other';

    await saveExpense(
      expenseId: isEditing.value ? editingExpenseId : null,
      amount: amt,
      categoryId: selectedCatId.value ?? '',
      categoryName: catName ?? 'Other',
      description: descController.text.trim(),
      supplier: supplierController.text.trim(),
      notes: notesController.text.trim(),
      incurredAt: incurredAt.value,
      localReceipts: localReceipts.toList(),
    );
  }

  // ─────────────────────────────────────────
  //  CATEGORY ACTIONS
  // ─────────────────────────────────────────
  Future<void> addCategory(String name) async {
    final tenantId = AppPreferences.getTenantId() ?? '';
    if (tenantId.isEmpty) return;

    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    // Check duplicates
    if (categories.any((c) => c['name'].toString().toLowerCase() == trimmed.toLowerCase())) {
      AppSnackbar().show(
        title: "Warning",
        message: "Category already exists",
        type: SnackType.warning,
      );
      return;
    }

    try {
      await _db.collection('expenseCategories').add({
        'tenantId': tenantId,
        'name': trimmed,
        'createdAt': FieldValue.serverTimestamp(),
      });
      categoryNameController.clear();
      AppSnackbar().show(
        title: "Success",
        message: "Category created successfully",
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint("ExpensesController: Error adding category: $e");
      AppSnackbar().show(
        title: "Error",
        message: "Failed to add category",
        type: SnackType.error,
      );
    }
  }

  Future<void> deleteCategory(String categoryId) async {
    try {
      await _db.collection('expenseCategories').doc(categoryId).delete();
      AppSnackbar().show(
        title: "Success",
        message: "Category deleted successfully",
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint("ExpensesController: Error deleting category: $e");
      AppSnackbar().show(
        title: "Error",
        message: "Failed to delete category",
        type: SnackType.error,
      );
    }
  }

  // ─────────────────────────────────────────
  //  EXPENSE ACTIONS
  // ─────────────────────────────────────────
  Future<void> archiveExpense(String expenseId, String ref) async {
    try {
      await _db.collection('expenses').doc(expenseId).update({
        'status': 'archived',
        'archivedAt': FieldValue.serverTimestamp(),
      });
      AppSnackbar().show(
        title: "Success",
        message: "Expense $ref archived successfully",
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint("ExpensesController: Error archiving expense: $e");
      AppSnackbar().show(
        title: "Error",
        message: "Failed to archive expense",
        type: SnackType.error,
      );
    }
  }

  Future<void> removeExpenseReceipt(String expenseId, String receiptId) async {
    try {
      final doc = await _db.collection('expenses').doc(expenseId).get();
      if (!doc.exists) return;

      final data = doc.data();
      final receipts = List<Map<String, dynamic>>.from(data?['receipts'] ?? []);

      receipts.removeWhere((r) => r['receiptId'] == receiptId);

      await _db.collection('expenses').doc(expenseId).update({
        'receipts': receipts,
      });

      AppSnackbar().show(
        title: "Success",
        message: "Receipt removed successfully",
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint("ExpensesController: Error removing receipt: $e");
      AppSnackbar().show(
        title: "Error",
        message: "Failed to remove receipt",
        type: SnackType.error,
      );
    }
  }

  Future<String> _generateExpenseReference() async {
    final tenantId = AppPreferences.getTenantId() ?? '';
    final snapshot = await _db
        .collection('expenses')
        .where('tenantId', isEqualTo: tenantId)
        .get();
    final count = snapshot.docs.length + 1;
    return 'EXP-${count.toString().padLeft(3, '0')}';
  }

  Future<void> saveExpense({
    String? expenseId,
    required double amount,
    required String categoryId,
    required String categoryName,
    required String description,
    required String supplier,
    required String notes,
    required DateTime incurredAt,
    required List<Map<String, dynamic>> localReceipts,
  }) async {
    final tenantId = AppPreferences.getTenantId() ?? '';
    if (tenantId.isEmpty) return;

    isLoading.value = true;
    try {
      // 1. Upload new receipts to storage
      final List<Map<String, dynamic>> uploadedReceipts = [];
      for (var r in localReceipts) {
        if (r['url'] != null && r['url'].toString().isNotEmpty) {
          // Already uploaded
          uploadedReceipts.add(r);
        } else {
          // Needs upload
          final String name = r['fileName'] ?? 'receipt';
          final Uint8List? bytes = r['bytes'];
          final String? path = r['path'];
          final ext = name.split('.').last.toLowerCase();

          final ts = DateTime.now().millisecondsSinceEpoch;
          final storePath = 'expenses/$tenantId/receipts/${ts}_$name';
          final ref = _storage.ref().child(storePath);

          // Determine correct MIME type from extension
          final mimeType = _getMimeType(ext);
          final metadata = SettableMetadata(contentType: mimeType);

          String downloadUrl = "";
          if (kIsWeb && bytes != null) {
            final uploadTask = ref.putData(bytes, metadata);
            final snapshot = await uploadTask;
            downloadUrl = await snapshot.ref.getDownloadURL();
          } else if (!kIsWeb && path != null && path.isNotEmpty) {
            final uploadTask = ref.putFile(File(path), metadata);
            final snapshot = await uploadTask;
            downloadUrl = await snapshot.ref.getDownloadURL();
          }

          if (downloadUrl.isNotEmpty) {
            uploadedReceipts.add({
              'receiptId': ts.toString(),
              'fileName': name,
              'url': downloadUrl,
              'fileType': mimeType,
              'fileSize': r['fileSize'] ?? 0,
              'uploadedAt': Timestamp.now(),
            });
          }
        }
      }

      // 2. Save/Update doc in Firestore
      if (expenseId == null) {
        // Create new
        final docRef = _db.collection('expenses').doc();
        final refCode = await _generateExpenseReference();
        await docRef.set({
          'tenantId': tenantId,
          'expenseReference': refCode,
          'type': 'business',
          'categoryId': categoryId,
          'categoryName': categoryName,
          'description': description,
          'supplier': supplier,
          'notes': notes,
          'amount': amount,
          'incurredAt': Timestamp.fromDate(incurredAt),
          'status': 'active',
          'createdBy': AppPreferences.getUserId(),
          'createdByName': AppPreferences.getDisplayName(),
          'receipts': uploadedReceipts,
          'createdAt': FieldValue.serverTimestamp(),
        });
      } else {
        // Update existing
        await _db.collection('expenses').doc(expenseId).update({
          'categoryId': categoryId,
          'categoryName': categoryName,
          'description': description,
          'supplier': supplier,
          'notes': notes,
          'amount': amount,
          'incurredAt': Timestamp.fromDate(incurredAt),
          'receipts': uploadedReceipts,
        });
      }

      AppSnackbar().show(
        title: "Success",
        message: expenseId == null ? "Expense added successfully" : "Expense updated successfully",
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint("ExpensesController: Error saving expense: $e");
      AppSnackbar().show(
        title: "Error",
        message: "Failed to save expense",
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Returns the correct MIME type for a given file extension.
  /// Firebase Storage uses this as the Content-Type header, which controls
  /// how browsers open/display the file when the download URL is accessed.
  String _getMimeType(String ext) {
    switch (ext.toLowerCase()) {
      case 'pdf':
        return 'application/pdf';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'jpg':
      case 'jpeg':
      default:
        return 'image/jpeg';
    }
  }
}
