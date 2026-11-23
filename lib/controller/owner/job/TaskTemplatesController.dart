import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/widget/confirmation_dialog.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class TaskTemplateModel {
  final String id;
  final String name;
  final String description;
  final double price;
  final String category;
  final String tenantId;
  final DateTime? createdAt;
  final bool requiresMarkup;
  final double? itemCost;
  final String? markupType;
  final double? markupValue;

  TaskTemplateModel({
    required this.id,
    required this.name,
    this.description = '',
    this.price = 0.0,
    this.category = '',
    required this.tenantId,
    this.createdAt,
    this.requiresMarkup = false,
    this.itemCost,
    this.markupType,
    this.markupValue,
  });

  factory TaskTemplateModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return TaskTemplateModel(
      id: doc.id,
      name: data['name'] ?? '',
      description: data['description'] ?? '',
      price: (data['price'] ?? 0.0).toDouble(),
      category: data['category'] ?? '',
      tenantId: data['tenantId'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
      requiresMarkup: data['requiresMarkup'] == true,
      itemCost: data['itemCost'] != null ? (data['itemCost'] as num).toDouble() : null,
      markupType: data['markupType']?.toString(),
      markupValue: data['markupValue'] != null ? (data['markupValue'] as num).toDouble() : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'description': description,
      'price': price,
      'category': category,
      'tenantId': tenantId,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
      'requiresMarkup': requiresMarkup,
      if (requiresMarkup) ...{
        if (itemCost != null) 'itemCost': itemCost,
        if (markupType != null) 'markupType': markupType,
        if (markupValue != null) 'markupValue': markupValue,
      },
    };
  }
}

class TaskTemplatesController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  var templates = <TaskTemplateModel>[].obs;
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
        .collection('taskTemplates')
        .where('tenantId', isEqualTo: tenantId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen(
          (snapshot) {
            templates.value = snapshot.docs
                .map((doc) => TaskTemplateModel.fromFirestore(doc))
                .toList();
            isLoading.value = false;
          },
          onError: (e) {
            debugPrint('Error listening to templates: $e');
            isLoading.value = false;
          },
        );
  }

  List<TaskTemplateModel> get filteredTemplates {
    return templates.where((t) {
      final matchesSearch =
          searchText.isEmpty ||
          t.name.toLowerCase().contains(searchText.value.toLowerCase()) ||
          t.description.toLowerCase().contains(searchText.value.toLowerCase());

      final matchesCategory =
          selectedCategory.value == 'all' ||
          t.category == selectedCategory.value ||
          (t.category.isEmpty && selectedCategory.value == 'Uncategorized');

      return matchesSearch && matchesCategory;
    }).toList();
  }

  List<String> get categories {
    final cats = templates
        .map((t) => t.category)
        .where((c) => c.isNotEmpty)
        .toSet()
        .toList();
    cats.sort();
    return cats;
  }

  Future<bool> isDuplicateTemplate({
    required String name,
    required String category,
    String? excludeId,
  }) async {
    final String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return false;

    final normName = name.trim().toLowerCase();
    final normCategory = category.trim().toLowerCase();

    // Check in local reactive list first
    final hasLocalMatch = templates.any((t) {
      if (excludeId != null && t.id == excludeId) return false;
      return t.name.trim().toLowerCase() == normName &&
          t.category.trim().toLowerCase() == normCategory;
    });
    if (hasLocalMatch) return true;

    // Check directly in Firestore for consistency
    try {
      final snap = await _db
          .collection('taskTemplates')
          .where('tenantId', isEqualTo: tenantId)
          .get();
      return snap.docs.any((doc) {
        if (excludeId != null && doc.id == excludeId) return false;
        final d = doc.data();
        final docName = (d['name'] ?? '').toString().trim().toLowerCase();
        final docCategory =
            (d['category'] ?? '').toString().trim().toLowerCase();
        return docName == normName && docCategory == normCategory;
      });
    } catch (e) {
      debugPrint('Error checking duplicate template: $e');
      return hasLocalMatch;
    }
  }

  Future<bool> addTemplate({
    required String name,
    required String description,
    required double price,
    required String category,
    bool requiresMarkup = false,
    double? itemCost,
    String? markupType,
    double? markupValue,
  }) async {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Cannot create template: User data not found.',
        type: SnackType.error,
      );
      return false;
    }

    try {
      final docData = <String, dynamic>{
        'name': name.trim(),
        'description': description,
        'price': price,
        'category': category.trim(),
        'tenantId': tenantId,
        'createdAt': FieldValue.serverTimestamp(),
        'requiresMarkup': requiresMarkup,
      };

      if (requiresMarkup && itemCost != null && markupValue != null) {
        docData['itemCost'] = itemCost;
        docData['markupType'] = markupType ?? 'percentage';
        docData['markupValue'] = markupValue;
      }

      await _db.collection('taskTemplates').add(docData);
      AppSnackbar().show(
        title: 'Success',
        message: 'Line Item template created successfully!',
        type: SnackType.success,
      );
      return true;
    } catch (e) {
      debugPrint('Error creating line item template: $e');
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to create line item template.',
        type: SnackType.error,
      );
      return false;
    }
  }

  Future<bool> editTemplate({
    required String id,
    required String name,
    required String description,
    required double price,
    required String category,
    bool requiresMarkup = false,
    double? itemCost,
    String? markupType,
    double? markupValue,
  }) async {
    try {
      final updates = <String, dynamic>{
        'name': name.trim(),
        'description': description,
        'price': price,
        'category': category.trim(),
        'requiresMarkup': requiresMarkup,
      };

      if (requiresMarkup && itemCost != null && markupValue != null) {
        updates['itemCost'] = itemCost;
        updates['markupType'] = markupType ?? 'percentage';
        updates['markupValue'] = markupValue;
      } else {
        updates['itemCost'] = FieldValue.delete();
        updates['markupType'] = FieldValue.delete();
        updates['markupValue'] = FieldValue.delete();
      }

      await _db.collection('taskTemplates').doc(id).update(updates);
      AppSnackbar().show(
        title: 'Success',
        message: 'Line Item template updated successfully!',
        type: SnackType.success,
      );
      return true;
    } catch (e) {
      debugPrint('Error updating line item template: $e');
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to update line item template.',
        type: SnackType.error,
      );
      return false;
    }
  }

  Future<bool> updateTemplate(String id, Map<String, dynamic> updates) async {
    try {
      await _db.collection('taskTemplates').doc(id).update(updates);
      AppSnackbar().show(
        title: 'Success',
        message: 'Line Item template updated successfully!',
        type: SnackType.success,
      );
      return true;
    } catch (e) {
      debugPrint('Error updating line item template: $e');
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to update line item template.',
        type: SnackType.error,
      );
      return false;
    }
  }

  Future<void> deleteTemplate(String id) async {
    final confirmed = await ConfirmationDialog.show(
      context: Get.context!,
      title: "Delete Template",
      message: "Are you sure you want to delete this template?",
      confirmText: "Delete",
      isDestructive: true,
    );

    if (confirmed != true) return;

    try {
      await _db.collection('taskTemplates').doc(id).delete();
      AppSnackbar().show(
        title: 'Success',
        message: 'Template deleted',
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint('Failed to delete: $e');
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to delete: $e',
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
