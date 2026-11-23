import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:day_done/services/expense_category_service.dart';
class EmployeeJobDetailController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  final Rx<HomeJobModel?> jobData = Rx<HomeJobModel?>(null);
  final RxString selectedTab = 'Details'.obs;
  final RxBool isLoading = true.obs;
  final RxMap<String, bool> updatingTasks = <String, bool>{}.obs;

  // Customer phone
  final RxString customerPhone = ''.obs;

  // UID → display name map for assigned employees
  final RxMap<String, String> employeeNames = <String, String>{}.obs;

  // Real-time photo lists
  final RxList<Map<String, dynamic>> generalPhotos = <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> beforePhotos = <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> afterPhotos = <Map<String, dynamic>>[].obs;

  // Real-time documents list
  final RxList<Map<String, dynamic>> jobDocuments = <Map<String, dynamic>>[].obs;

  // Uploading state
  final RxMap<String, bool> uploadingPhotos = <String, bool>{}.obs;

  // Synced tasks (line items)
  final RxList<Map<String, dynamic>> syncedTasks = <Map<String, dynamic>>[].obs;

  // Todo updating state
  final RxSet<String> updatingTodoIds = <String>{}.obs;

  // Expenses state
  final RxList<Map<String, dynamic>> jobExpenses = <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> expenseCategories = <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> legacyReceipts = <Map<String, dynamic>>[].obs;
  final RxBool isOwner = false.obs;
  final RxBool isExpensesLoading = false.obs;

  // Search and Category filters for Expenses
  final RxString expenseSearchQuery = ''.obs;
  final RxString expenseCategoryFilter = ''.obs;

  List<Map<String, dynamic>> get filteredExpenses {
    final q = expenseSearchQuery.value.toLowerCase();
    final catFilter = expenseCategoryFilter.value;
    return jobExpenses.where((exp) {
      final matchesSearch = q.isEmpty ||
          (exp['expenseReference'] ?? '').toString().toLowerCase().contains(q) ||
          (exp['description'] ?? '').toString().toLowerCase().contains(q) ||
          (exp['supplier'] ?? '').toString().toLowerCase().contains(q) ||
          (exp['notes'] ?? '').toString().toLowerCase().contains(q) ||
          (exp['categoryName'] ?? '').toString().toLowerCase().contains(q);

      final matchesCategory = catFilter.isEmpty ||
          exp['categoryId'] == catFilter ||
          exp['categoryName'] == catFilter;

      return matchesSearch && matchesCategory;
    }).toList();
  }

  StreamSubscription? _jobSub;
  StreamSubscription? _genSub;
  StreamSubscription? _befSub;
  StreamSubscription? _aftSub;
  StreamSubscription? _docSub;
  StreamSubscription? _expSub;
  StreamSubscription? _catSub;
  StreamSubscription? _legSub;
  StreamSubscription? _tasksSub;
  String? _jobId;

  void init(String jobId) {
    _jobId = jobId;
    _listen();
  }

  void _listen() {
    if (_jobId == null || _jobId!.isEmpty) return;
    isLoading.value = true;

    // Job listener
    _jobSub = _db
        .collection('jobs')
        .doc(_jobId)
        .snapshots()
        .listen(
          (snap) {
            if (snap.exists) {
              try {
                final job = HomeJobModel.fromFirestore(snap);
                jobData.value = job;
                _fetchCustomerPhone(job.customerId);
                _fetchEmployeeNames(job.assignedEmployees ?? []);
              } catch (e) {
                debugPrint('EmployeeJobDetailController: parse error $e');
              }
            }
            isLoading.value = false;
          },
          onError: (e) {
            debugPrint('EmployeeJobDetailController: Firestore error $e');
            isLoading.value = false;
          },
        );

    // Photos listeners
    _genSub = _db
        .collection('jobs')
        .doc(_jobId)
        .collection('generalPhotos')
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .listen((snap) {
      generalPhotos.value = snap.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
    });

    _befSub = _db
        .collection('jobs')
        .doc(_jobId)
        .collection('beforePhotos')
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .listen((snap) {
      beforePhotos.value = snap.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
    });

    _aftSub = _db
        .collection('jobs')
        .doc(_jobId)
        .collection('afterPhotos')
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .listen((snap) {
      afterPhotos.value = snap.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
    });

    // Documents listener
    _docSub = _db
        .collection('jobs')
        .doc(_jobId)
        .collection('documents')
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .listen((snap) {
      jobDocuments.value = snap.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
    });

    // Tasks (line items) listener
    _tasksSub = _db
        .collection('tasks')
        .where('jobId', isEqualTo: _jobId)
        .snapshots()
        .listen((snap) {
      syncedTasks.value = snap.docs.map((doc) {
        final data = doc.data();
        data['id'] = doc.id;
        return data;
      }).toList();
    });

    final tenantId = AppPreferences.getTenantId() ?? '';
    final role = AppPreferences.getRole() ?? 'owner';
    isOwner.value = (role == 'owner' || role == 'admin');

    if (tenantId.isNotEmpty) {
      isExpensesLoading.value = true;
      _expSub?.cancel();
      _expSub = _db
          .collection('expenses')
          .where('tenantId', isEqualTo: tenantId)
          .where('jobId', isEqualTo: _jobId)
          .snapshots()
          .listen((snap) {
        final list = snap.docs.map((doc) {
          final data = doc.data();
          data['id'] = doc.id;
          return data;
        }).toList();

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

        jobExpenses.assignAll(list.where((e) => e['status'] != 'archived').toList());
        isExpensesLoading.value = false;
      }, onError: (e) {
        debugPrint('EmployeeJobDetailController: Expenses error $e');
        isExpensesLoading.value = false;
      });

      _catSub?.cancel();
      _catSub = _db
          .collection('expenseCategories')
          .where('tenantId', isEqualTo: tenantId)
          .snapshots()
          .listen((snap) {
        final list = snap.docs.map((doc) {
          final data = doc.data();
          data['id'] = doc.id;
          return data;
        }).toList();

        list.sort((a, b) {
          final orderA = (a['sortOrder'] as num?)?.toInt() ?? 999;
          final orderB = (b['sortOrder'] as num?)?.toInt() ?? 999;
          if (orderA != orderB) return orderA.compareTo(orderB);
          
          final String nameA = (a['name'] ?? '').toString().toLowerCase();
          final String nameB = (b['name'] ?? '').toString().toLowerCase();
          return nameA.compareTo(nameB);
        });

        expenseCategories.assignAll(list);
      });
    }

    _legSub?.cancel();
    _legSub = _db
        .collection('jobs')
        .doc(_jobId)
        .collection('receipts')
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .listen((snap) {
      legacyReceipts.assignAll(
        snap.docs.map((doc) {
          final data = doc.data();
          data['id'] = doc.id;
          return data;
        }).toList(),
      );
    });
  }

  Future<void> loadExpenseCategories() async {
    final tid = AppPreferences.getTenantId() ?? '';
    if (tid.isEmpty) return;
    try {
      final cats = await ExpenseCategoryService().listCategories(tid, includeArchived: true);
      expenseCategories.assignAll(cats);
    } catch (e) {
      debugPrint('Error loading expense categories: $e');
    }
  }

  Future<void> _fetchCustomerPhone(String customerId) async {
    if (customerId.isEmpty) return;
    try {
      final doc = await _db.collection('customers').doc(customerId).get();
      if (doc.exists) {
        final data = doc.data()!;
        customerPhone.value =
            (data['phone'] ?? data['phoneNumber'] ?? '').toString();
      }
    } catch (e) {
      debugPrint('EmployeeJobDetailController: customer phone error $e');
    }
  }

  Future<void> _fetchEmployeeNames(List<dynamic> uids) async {
    if (uids.isEmpty) return;
    final tenantId = AppPreferences.getTenantId() ?? '';
    for (final rawUid in uids) {
      final uid = rawUid.toString();
      if (employeeNames.containsKey(uid)) continue; // already cached
      try {
        final userDoc = await _db.collection('users').doc(uid).get();
        if (userDoc.exists) {
          final data = userDoc.data()!;
          final name = (data['displayName'] ??
                  data['fullName'] ??
                  data['name'] ??
                  data['email'] ??
                  uid)
              .toString();
          employeeNames[uid] = name;
          employeeNames.refresh();
          continue;
        }

        if (tenantId.isNotEmpty) {
          final empDoc = await _db
              .collection('tenants')
              .doc(tenantId)
              .collection('employees')
              .doc(uid)
              .get();
          if (empDoc.exists) {
            final data = empDoc.data()!;
            final name = (data['displayName'] ??
                    data['fullName'] ??
                    data['name'] ??
                    uid)
                .toString();
            employeeNames[uid] = name;
            employeeNames.refresh();
          }
        }
      } catch (e) {
        debugPrint('EmployeeJobDetailController: name fetch error for $uid: $e');
      }
    }
  }

  Future<void> pickAndUploadPhoto(String type, ImageSource source) async {
    if (_jobId == null || _jobId!.isEmpty) return;
    if (uploadingPhotos[type] == true) return;

    try {
      final pickedFile = await _picker.pickImage(
        source: source,
        imageQuality: 70,
      );
      if (pickedFile == null) return;

      uploadingPhotos[type] = true;
      uploadingPhotos.refresh();

      final file = File(pickedFile.path);
      final fileName = pickedFile.name;
      final ts = DateTime.now().millisecondsSinceEpoch;
      final storePath = 'jobs/$_jobId/${type}Photos/${ts}_$fileName';

      // 1. Upload to Firebase Storage
      final ref = _storage.ref(storePath);
      await ref.putFile(file);
      final url = await ref.getDownloadURL();

      // 2. Add to subcollection
      await _db
          .collection('jobs')
          .doc(_jobId)
          .collection('${type}Photos')
          .add({
        'url': url,
        'fileName': fileName,
        'fileSize': await file.length(),
        'photoType': type,
        'uploadedAt': FieldValue.serverTimestamp(),
        'uploadedByName': AppPreferences.getDisplayName() ?? 'Unknown',
      });

      AppSnackbar().show(
        title: 'Success',
        message: '${type.capitalizeFirst} photo uploaded!',
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint('EmployeeJobDetailController: photo upload error $e');
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to upload photo',
        type: SnackType.error,
      );
    } finally {
      uploadingPhotos[type] = false;
      uploadingPhotos.refresh();
    }
  }

  String get currentUid =>
      AppPreferences.getUserId() ?? _auth.currentUser?.uid ?? '';

  /// Returns tasks visible to the current employee
  List<Map<String, dynamic>> get myTasks {
    return syncedTasks.toList();
  }

  /// Returns todos assigned to the current employee (using the same filter logic from React)
  List<Map<String, dynamic>> get assignedTodos {
    final job = jobData.value;
    if (job == null || job.todos == null) return [];
    final uid = currentUid;
    return job.todos!
        .where((t) {
          if (t is! Map) return false;
          final dynamic rawAssigned = t['assignees'] ?? t['assignedTo'] ?? t['assignedEmployees'];
          
          if (rawAssigned is List && rawAssigned.isNotEmpty) {
            // Check if any element in the list matches the UID directly (String)
            // or if it's a Map containing the ID.
            return rawAssigned.any((e) {
              if (e is String) return e == uid;
              if (e is Map) return e['id'] == uid;
              return false;
            });
          }
          if (rawAssigned is String && rawAssigned.isNotEmpty) return rawAssigned == uid;
          
          // Inherit assignment from the job if task doesn't have specific assignment
          return (job.assignedEmployees ?? []).contains(uid);
        })
        .map((t) => Map<String, dynamic>.from(t as Map))
        .toList();
  }

  Future<void> updateTodoStatus(String todoId, String newStatus, {String? reason}) async {
    if (newStatus == 'skipped' && (reason == null || reason.trim().isEmpty)) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Reason is required to skip this task',
        type: SnackType.error,
      );
      return;
    }

    final job = jobData.value;
    if (job == null || _jobId == null || _jobId!.isEmpty) return;
    if (updatingTodoIds.contains(todoId)) return;

    final todosList = job.todos ?? [];
    final targetIndex = todosList.indexWhere((t) => t is Map && t['id'] == todoId);
    if (targetIndex == -1) return;

    updatingTodoIds.add(todoId);
    updatingTodoIds.refresh();

    try {
      final docRef = _db.collection('jobs').doc(_jobId);
      final displayName = AppPreferences.getDisplayName() ?? 'Employee';

      await _db.runTransaction((transaction) async {
        final snap = await transaction.get(docRef);
        if (!snap.exists) throw Exception('Job not found');

        final currentTodos = List<dynamic>.from(snap.data()?['todos'] ?? []);
        final transactionUpdated = currentTodos.map((t) {
          if (t is Map && t['id'] == todoId) {
            final updatedTodo = Map<String, dynamic>.from(t);
            
            if (newStatus == 'completed') {
              updatedTodo['completed'] = true;
              updatedTodo['skipped'] = false;
              updatedTodo['status'] = 'completed';
              updatedTodo['completedBy'] = currentUid;
              updatedTodo['completedByName'] = displayName;
              updatedTodo['completedAt'] = Timestamp.now();
              updatedTodo['skippedAt'] = null;
              updatedTodo['skipReason'] = null;
            } else if (newStatus == 'skipped') {
              updatedTodo['completed'] = false;
              updatedTodo['skipped'] = true;
              updatedTodo['status'] = 'skipped';
              updatedTodo['skippedAt'] = Timestamp.now();
              updatedTodo['skipReason'] = reason;
              updatedTodo['completedBy'] = null;
              updatedTodo['completedByName'] = null;
              updatedTodo['completedAt'] = null;
            } else if (newStatus == 'pending') {
              updatedTodo['completed'] = false;
              updatedTodo['skipped'] = false;
              updatedTodo['status'] = 'pending';
              updatedTodo['completedBy'] = null;
              updatedTodo['completedByName'] = null;
              updatedTodo['completedAt'] = null;
              updatedTodo['skippedAt'] = null;
              updatedTodo['skipReason'] = null;
            }
            
            return updatedTodo;
          }
          return t;
        }).toList();

        transaction.update(docRef, {
          'todos': transactionUpdated,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      });
    } catch (e) {
      debugPrint('EmployeeJobDetailController: updateTodoStatus error: $e');
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to update task. Please try again.',
        type: SnackType.error,
      );
    } finally {
      updatingTodoIds.remove(todoId);
      updatingTodoIds.refresh();
    }
  }

  Future<void> updateTaskStatus(String taskId, bool completed) async {
    if (_jobId == null) return;
    updatingTasks[taskId] = true;
    updatingTasks.refresh();

    try {
      final taskSnap = await _db.collection('tasks').doc(taskId).get();
      if (taskSnap.exists) {
        await _db.collection('tasks').doc(taskId).update({
          'completed': completed,
          'completedAt': completed ? FieldValue.serverTimestamp() : null,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      final jobSnap = await _db.collection('jobs').doc(_jobId).get();
      if (!jobSnap.exists) return;
      final data = jobSnap.data()!;
      List<dynamic> embedded =
          List.from(data['employeeTasks'] ?? data['tasks'] ?? []);

      for (int i = 0; i < embedded.length; i++) {
        final t = embedded[i];
        if (t is Map && (t['id'] == taskId || t['name'] == taskId)) {
          embedded[i]['completed'] = completed;
          break;
        }
      }

      final allDone = embedded.every((t) => t is Map && t['completed'] == true);
      final Map<String, dynamic> updates = {
        'employeeTasks': embedded,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (allDone) {
        updates['status'] = 'completed';
        updates['completedAt'] = FieldValue.serverTimestamp();
      } else if (!completed && data['status'] == 'completed') {
        updates['status'] = 'in_progress';
      }

      await _db.collection('jobs').doc(_jobId).update(updates);
    } catch (e) {
      debugPrint('EmployeeJobDetailController: updateTask error $e');
    } finally {
      updatingTasks[taskId] = false;
      updatingTasks.refresh();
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
    if (tenantId.isEmpty || _jobId == null) return;

    isExpensesLoading.value = true;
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

          String downloadUrl = "";
          if (kIsWeb && bytes != null) {
            final uploadTask = ref.putData(bytes);
            final snapshot = await uploadTask;
            downloadUrl = await snapshot.ref.getDownloadURL();
          } else if (!kIsWeb && path != null && path.isNotEmpty) {
            final uploadTask = ref.putFile(File(path));
            final snapshot = await uploadTask;
            downloadUrl = await snapshot.ref.getDownloadURL();
          }

          if (downloadUrl.isNotEmpty) {
            uploadedReceipts.add({
              'receiptId': ts.toString(),
              'fileName': name,
              'url': downloadUrl,
              'fileType': ext == 'pdf' ? 'application/pdf' : 'image/jpeg',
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
          'type': 'job',
          'jobId': _jobId,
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
      debugPrint("EmployeeJobDetailController: Error saving expense: $e");
      AppSnackbar().show(
        title: "Error",
        message: "Failed to save expense",
        type: SnackType.error,
      );
    } finally {
      isExpensesLoading.value = false;
    }
  }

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
      debugPrint("EmployeeJobDetailController: Error archiving expense: $e");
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
      debugPrint("EmployeeJobDetailController: Error removing receipt: $e");
      AppSnackbar().show(
        title: "Error",
        message: "Failed to remove receipt",
        type: SnackType.error,
      );
    }
  }

  String formatIncurredDate(dynamic dateish) {
    if (dateish == null) return '';
    try {
      final DateTime d = dateish is Timestamp
          ? dateish.toDate()
          : (dateish is String ? DateTime.parse(dateish) : dateish as DateTime);
      return DateFormat('d MMM yyyy').format(d);
    } catch (_) {
      return '';
    }
  }

  String formatFileSize(int bytes) {
    if (bytes <= 0) return '0 B';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Future<Map<String, dynamic>?> pickReceiptFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'png', 'gif', 'pdf'],
        withData: true,
      );
      if (result != null) {
        final file = result.files.single;
        if (file.size > 10 * 1024 * 1024) {
          AppSnackbar().show(
            title: "Error",
            message: "File size exceeds 10MB limit.",
            type: SnackType.error,
          );
          return null;
        }
        return {
          'fileName': file.name,
          'path': file.path,
          'bytes': file.bytes,
          'fileSize': file.size,
          'fileType': file.extension == 'pdf' ? 'application/pdf' : 'image/jpeg',
        };
      }
    } catch (e) {
      debugPrint("Error picking file: $e");
    }
    return null;
  }

  @override
  void onClose() {
    _jobSub?.cancel();
    _genSub?.cancel();
    _befSub?.cancel();
    _aftSub?.cancel();
    _docSub?.cancel();
    _expSub?.cancel();
    _catSub?.cancel();
    _legSub?.cancel();
    _tasksSub?.cancel();
    super.onClose();
  }
}
