import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ExpenseCategoryService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const List<Map<String, dynamic>> defaultCategories = [
    {'systemKey': 'materials', 'name': 'Materials', 'sortOrder': 1, 'type': 'expense', 'isArchived': false},
    {'systemKey': 'subcontractor', 'name': 'Subcontractor', 'sortOrder': 2, 'type': 'expense', 'isArchived': false},
    {'systemKey': 'parking', 'name': 'Parking', 'sortOrder': 3, 'type': 'expense', 'isArchived': false},
    {'systemKey': 'skip_hire', 'name': 'Skip Hire', 'sortOrder': 4, 'type': 'expense', 'isArchived': false},
    {'systemKey': 'tool_hire', 'name': 'Tool Hire', 'sortOrder': 5, 'type': 'expense', 'isArchived': false},
    {'systemKey': 'accommodation', 'name': 'Accommodation', 'sortOrder': 6, 'type': 'expense', 'isArchived': false},
    {'systemKey': 'travel', 'name': 'Travel', 'sortOrder': 7, 'type': 'expense', 'isArchived': false},
    {'systemKey': 'fuel', 'name': 'Fuel', 'sortOrder': 8, 'type': 'expense', 'isArchived': false},
    {'systemKey': 'other', 'name': 'Other', 'sortOrder': 9, 'type': 'expense', 'isArchived': false},
  ];

  Future<void> ensureDefaultCategories(String tenantId) async {
    if (tenantId.isEmpty) return;

    final tenantRef = _db.collection('tenants').doc(tenantId);
    bool shouldSeed = false;

    try {
      await _db.runTransaction((transaction) async {
        final tenantSnap = await transaction.get(tenantRef);
        if (!tenantSnap.exists) {
          throw Exception('Tenant not found');
        }

        final data = tenantSnap.data();
        if (data != null && data['expenseCategoriesSeeded'] == true) {
          return;
        }

        transaction.update(tenantRef, {'expenseCategoriesSeeded': true});
        shouldSeed = true;
      });
    } catch (e) {
      // Handle missing tenant document or permissions gracefully during development
      debugPrint("Warning: Tenant seeding transaction failed - $e");
      shouldSeed = true;
    }

    if (!shouldSeed) return;

    final existingSnapshot = await _db
        .collection('expenseCategories')
        .where('tenantId', isEqualTo: tenantId)
        .get();

    final existingKeys = existingSnapshot.docs
        .map((d) => d.data()['systemKey'] as String?)
        .where((key) => key != null)
        .toSet();

    final toCreate = defaultCategories
        .where((cat) => !existingKeys.contains(cat['systemKey']))
        .toList();

    if (toCreate.isEmpty) return;

    final batch = _db.batch();
    for (var cat in toCreate) {
      final docRef = _db.collection('expenseCategories').doc();
      batch.set(docRef, {
        ...cat,
        'tenantId': tenantId,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  // List all categories for a tenant, sorted by sortOrder
  Future<List<Map<String, dynamic>>> listCategories(String tenantId, {bool includeArchived = true}) async {
    final checkSnap = await _db
        .collection('expenseCategories')
        .where('tenantId', isEqualTo: tenantId)
        .limit(1)
        .get();

    if (checkSnap.docs.isEmpty) {
      await ensureDefaultCategories(tenantId);
    }

    Query query = _db
        .collection('expenseCategories')
        .where('tenantId', isEqualTo: tenantId);

    if (!includeArchived) {
      query = query.where('isArchived', isEqualTo: false);
    }

    final snap = await query.get();
    
    final List<Map<String, dynamic>> categories = snap.docs.map((doc) {
      final data = doc.data() as Map<String, dynamic>;
      data['id'] = doc.id;
      return data;
    }).toList();

    // Sort locally by sortOrder
    categories.sort((a, b) {
      final orderA = (a['sortOrder'] as num?)?.toInt() ?? 999;
      final orderB = (b['sortOrder'] as num?)?.toInt() ?? 999;
      return orderA.compareTo(orderB);
    });

    return categories;
  }

  // Check if a category with the same name already exists
  Future<bool> isDuplicateCategoryName(String tenantId, String name, {String? excludeId}) async {
    final query = await _db
        .collection('expenseCategories')
        .where('tenantId', isEqualTo: tenantId)
        .where('name', isEqualTo: name.trim())
        .get();

    for (var doc in query.docs) {
      if (excludeId != null && doc.id == excludeId) continue;
      return true;
    }
    return false;
  }

  // Create a new category
  Future<void> addCategory({
    required String tenantId,
    required String name,
    String? description,
    required int sortOrder,
  }) async {
    await _db.collection('expenseCategories').add({
      'tenantId': tenantId,
      'name': name.trim(),
      'description': description?.trim(),
      'sortOrder': sortOrder,
      'type': 'expense',
      'systemKey': null,
      'isArchived': false,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Update a category name/description
  Future<void> updateCategory(String id, {required String name, String? description}) async {
    await _db.collection('expenseCategories').doc(id).update({
      'name': name.trim(),
      'description': description?.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Archive a category (unused right now but kept for completeness)
  Future<void> setArchived(String id, bool isArchived) async {
    await _db.collection('expenseCategories').doc(id).update({
      'isArchived': isArchived,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  // Delete a category
  Future<void> deleteCategory(String id) async {
    await _db.collection('expenseCategories').doc(id).delete();
  }

  // Batch update sort order
  Future<void> updateCategoriesOrder(List<Map<String, dynamic>> updates) async {
    final batch = _db.batch();
    
    for (var update in updates) {
      final id = update['id'];
      final sortOrder = update['sortOrder'];
      final docRef = _db.collection('expenseCategories').doc(id);
      batch.update(docRef, {
        'sortOrder': sortOrder,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }

    await batch.commit();
  }
}
