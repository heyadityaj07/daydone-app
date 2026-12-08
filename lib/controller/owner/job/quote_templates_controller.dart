import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class QuoteTemplateModel {
  final String id;
  final String name;
  final String description;
  final String tenantId;
  final List<Map<String, dynamic>> lineItems;
  final List<Map<String, dynamic>> lineItemGroups;
  final DateTime? createdAt;

  QuoteTemplateModel({
    required this.id,
    required this.name,
    this.description = '',
    required this.tenantId,
    this.lineItems = const [],
    this.lineItemGroups = const [],
    this.createdAt,
  });

  factory QuoteTemplateModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};
    final rawItems = (data['lineItems'] ?? data['tasks'] ?? []) as List;
    final rawGroups = (data['lineItemGroups'] ?? data['groups'] ?? []) as List;
    return QuoteTemplateModel(
      id: doc.id,
      name: (data['name'] ?? data['title'] ?? '').toString(),
      description: (data['description'] ?? '').toString(),
      tenantId: (data['tenantId'] ?? '').toString(),
      lineItems: rawItems
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
      lineItemGroups: rawGroups
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList(),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  int get packagesCount => lineItemGroups
      .where((g) => g['isPackage'] == true || g['packageType'] != null)
      .length;

  int get mandatoryCount =>
      lineItems.where((t) => t['isMandatory'] == true).length;
}

class QuoteTemplatesController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final RxList<QuoteTemplateModel> templates = <QuoteTemplateModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxString searchText = ''.obs;

  StreamSubscription? _subscription;

  @override
  void onInit() {
    super.onInit();
    _startListener();
  }

  void _startListener() {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    isLoading.value = true;
    _subscription = _db
        .collection('quoteTemplates')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen(
          (snapshot) {
            final list = snapshot.docs
                .map((doc) => QuoteTemplateModel.fromFirestore(doc))
                .toList();
            list.sort((a, b) {
              final ta = a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
              final tb = b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
              return tb.compareTo(ta);
            });
            templates.value = list;
            isLoading.value = false;
          },
          onError: (e) {
            debugPrint('Error listening to quoteTemplates: $e');
            isLoading.value = false;
          },
        );
  }

  List<QuoteTemplateModel> get filteredTemplates {
    final q = searchText.value.trim().toLowerCase();
    if (q.isEmpty) return templates;
    return templates.where((t) {
      return t.name.toLowerCase().contains(q) ||
          t.description.toLowerCase().contains(q);
    }).toList();
  }

  Future<bool> saveTemplate({
    String? id,
    required String name,
    required String description,
    required List<Map<String, dynamic>> lineItems,
    List<Map<String, dynamic>> lineItemGroups = const [],
  }) async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return false;

    try {
      final data = <String, dynamic>{
        'name': name.trim(),
        'description': description.trim(),
        'tenantId': tenantId,
        'lineItems': lineItems,
        'lineItemGroups': lineItemGroups,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (id != null && id.isNotEmpty) {
        await _db.collection('quoteTemplates').doc(id).update(data);
        AppSnackbar().show(
          title: 'Success',
          message: 'Quote template updated',
          type: SnackType.success,
        );
      } else {
        data['createdAt'] = FieldValue.serverTimestamp();
        await _db.collection('quoteTemplates').add(data);
        AppSnackbar().show(
          title: 'Success',
          message: 'Quote template created',
          type: SnackType.success,
        );
      }
      return true;
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to save quote template: $e',
        type: SnackType.error,
      );
      return false;
    }
  }

  Future<void> deleteTemplate(QuoteTemplateModel template) async {
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete Quote Template'),
        content: Text('Are you sure you want to delete "${template.name}"?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Get.back(result: true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await _db.collection('quoteTemplates').doc(template.id).delete();
      AppSnackbar().show(
        title: 'Success',
        message: 'Quote template deleted',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to delete quote template: $e',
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
