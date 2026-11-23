import 'package:flutter/foundation.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/widget/confirmation_dialog.dart';
import 'package:get/get.dart';

class TodoTemplateModel {
  final String id;
  final String name;
  final String description;
  final String category;
  final String tenantId;
  final DateTime? createdAt;

  TodoTemplateModel({
    required this.id,
    required this.name,
    this.description = '',
    this.category = '',
    required this.tenantId,
    this.createdAt,
  });

  factory TodoTemplateModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TodoTemplateModel(
      id: doc.id,
      name: data['name'] ?? data['title'] ?? '',
      description: data['description'] ?? '',
      category: data['category'] ?? '',
      tenantId: data['tenantId'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'title': name,
      'description': description,
      'category': category,
      'tenantId': tenantId,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
    };
  }
}

class TodoTemplatesController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  var templates = <TodoTemplateModel>[].obs;
  var isLoading = false.obs;
  var searchText = ''.obs;
  var selectedCategory = 'all'.obs;

  StreamSubscription? _subscription;

  @override
  void onInit() {
    super.onInit();
    _startListener();
  }

  void _startListener() {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    isLoading.value = true;
    _subscription = _db
        .collection('todoTemplates')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen(
          (snapshot) {
            final list = snapshot.docs
                .map((doc) => TodoTemplateModel.fromFirestore(doc))
                .toList();
            list.sort((a, b) => (b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)).compareTo(a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0)));
            templates.value = list;
            isLoading.value = false;
          },
          onError: (error) {
            debugPrint('Error loading todo templates: $error');
            isLoading.value = false;
          },
        );
  }

  List<String> get categories {
    final set = <String>{'all'};
    for (var t in templates) {
      if (t.category.trim().isNotEmpty) {
        set.add(t.category.trim());
      }
    }
    return set.toList();
  }

  List<TodoTemplateModel> get filteredTemplates {
    return templates.where((t) {
      final matchesCategory = selectedCategory.value == 'all' ||
          t.category.trim().toLowerCase() == selectedCategory.value.trim().toLowerCase();
      final query = searchText.value.trim().toLowerCase();
      final matchesSearch = query.isEmpty ||
          t.name.toLowerCase().contains(query) ||
          t.description.toLowerCase().contains(query);
      return matchesCategory && matchesSearch;
    }).toList();
  }

  Future<void> addTemplate({
    required String name,
    String description = '',
    String category = '',
  }) async {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      AppSnackbar().show(
        title: "Error",
        message: "Tenant session invalid.",
        type: SnackType.error,
      );
      return;
    }

    try {
      await _db.collection('todoTemplates').add({
        'name': name,
        'title': name,
        'description': description,
        'category': category,
        'tenantId': tenantId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      AppSnackbar().show(
        title: "Success",
        message: "To-Do template added successfully.",
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to add to-do template: $e",
        type: SnackType.error,
      );
    }
  }

  Future<void> updateTemplate(String id, Map<String, dynamic> updates) async {
    try {
      if (updates.containsKey('name')) {
        updates['title'] = updates['name'];
      }
      await _db.collection('todoTemplates').doc(id).update(updates);
      AppSnackbar().show(
        title: "Success",
        message: "To-Do template updated successfully.",
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to update to-do template: $e",
        type: SnackType.error,
      );
    }
  }

  Future<void> deleteTemplate(String id, String templateName) async {
    final confirm = await ConfirmationDialog.show(
      context: Get.context!,
      title: "Delete Template",
      message: "Are you sure you want to delete '$templateName'?",
      confirmText: "Delete",
      isDestructive: true,
    );

    if (confirm != true) return;

    try {
      await _db.collection('todoTemplates').doc(id).delete();
      AppSnackbar().show(
        title: "Success",
        message: "To-Do template deleted.",
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to delete to-do template: $e",
        type: SnackType.error,
      );
    }
  }

  @override
  void onClose() {
    _subscription?.cancel();
    super.onClose();
  }
}
