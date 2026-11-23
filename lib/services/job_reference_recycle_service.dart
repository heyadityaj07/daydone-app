import 'package:cloud_firestore/cloud_firestore.dart';

class JobReferenceRecycleService {
  static const String _referencesField = 'availableJobReferences';

  static Future<void> releaseDeletedReferences(
    FirebaseFirestore firestore,
    String tenantId,
    Iterable<String> references,
  ) async {
    final uniqueReferences = references
        .map((reference) => reference.trim())
        .where((reference) => reference.isNotEmpty)
        .toSet()
        .toList();
    if (uniqueReferences.isEmpty) return;

    await firestore.collection('tenants').doc(tenantId).update({
      _referencesField: FieldValue.arrayUnion(uniqueReferences),
    });
  }
}
