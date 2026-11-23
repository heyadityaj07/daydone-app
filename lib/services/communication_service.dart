import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:day_done/configure/api_config.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:intl/intl.dart';

class CommunicationService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;
  static final FirebaseFunctions _functions = FirebaseFunctions.instance;

  static Future<void> sendInvoiceOnCompletion(String jobId, String tenantId) async {
    try {
      // 1. Fetch Job Data
      final jobDoc = await _db.collection('jobs').doc(jobId).get();
      if (!jobDoc.exists) return;
      final jobData = jobDoc.data()!;

      // 2. Fetch Tenant Data
      final tenantDoc = await _db.collection('tenants').doc(tenantId).get();
      if (!tenantDoc.exists) return;
      final tenantData = tenantDoc.data()!;

      // 3. Check automation settings
      final autoSet = tenantData['automationSettings'] as Map?;
      if (autoSet?['sendInvoiceOnComplete'] != true) return;

      // 4. Fetch Tasks
      final tasksSnap = await _db.collection('tasks').where('jobId', isEqualTo: jobId).get();
      final tasks = tasksSnap.docs.map((d) {
        final data = d.data();
        data['id'] = d.id;
        return data;
      }).toList();

      // 5. Fetch Customer Data
      final customerId = jobData['customerId'];
      Map<String, dynamic> customerData = {};
      if (customerId != null) {
        final custDoc = await _db.collection('customers').doc(customerId).get();
        if (custDoc.exists) {
          customerData = custDoc.data()!;
          customerData['id'] = custDoc.id;
        }
      }

      // 6. Prepare Payload
      final payload = _sanitizeData({
        'job': {...jobData, 'id': jobId},
        'tasks': tasks,
        'tenantData': {...tenantData, 'id': tenantId},
        'invoiceType': 'full', // Default for completion
        'customerData': customerData,
        'frontendUrl': ApiConfig.webUrl,
      });

      // 7. Call Cloud Function
      final result = await _functions.httpsCallable('sendInvoiceEmail').call(payload);

      if (result.data['success'] == true) {
        await _db.collection('jobs').doc(jobId).update({
          'invoiceSent': true,
          'invoiceSentAt': FieldValue.serverTimestamp(),
        });
        debugPrint("Invoice sent automatically for job $jobId");
      }
    } catch (e) {
      debugPrint("Error in auto-sending invoice: $e");
    }
  }

  static dynamic _sanitizeData(dynamic data) {
    if (data is Timestamp) {
      return data.toDate().toIso8601String();
    } else if (data is DateTime) {
      return data.toIso8601String();
    } else if (data is Map) {
      return data.map((k, v) => MapEntry(k, _sanitizeData(v)));
    } else if (data is List) {
      return data.map((e) => _sanitizeData(e)).toList();
    }
    return data;
  }
}
