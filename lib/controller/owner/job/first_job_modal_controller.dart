import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:day_done/controller/owner/job/AddJobController.dart';
import 'package:day_done/model/task_model.dart';
import 'package:day_done/views/job/widget/onboarding_job_dialog.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class FirstJobModalController extends GetxController {
  // ─── Modal visibility & step ───────────────────────────────────────────────
  final RxBool isVisible = false.obs;
  final RxInt step = 1.obs; // 1 = welcome, 2 = example-job form, 3 = send-quote

  // ─── Welcome page ──────────────────────────────────────────────────────────
  final RxBool dontShowAgain = false.obs;
  final RxBool isSkipping = false.obs;

  // ─── Example-job form (COMMENTED OUT AS PER REQUEST) ──────────────
  /*
  final RxString scheduledDate = ''.obs;
  final RxString scheduledTime = '15:00'.obs;
  final RxBool sendQuote = false.obs;
  final RxBool isLoading = false.obs;
  final RxnString exampleCustomerId = RxnString(null);

  // Fixed demo values (read-only in UI, matching the React version)
  static const String kCustomerName = 'Example Customer';
  static const String kJobTitle = 'Cut Grass';
  static const String kAmount = '30';
  static const String kReference = 'CUST-001';
  static const String kQuantity = '1';
  */

  // ─── Firebase ──────────────────────────────────────────────────────────────
  final _db = FirebaseFirestore.instance;
  final _functions = FirebaseFunctions.instance;

  // ─── Callbacks ─────────────────────────────────────────────────────────────
  VoidCallback? onJobCreatedCallback;

  // ─── Public API ────────────────────────────────────────────────────────────

  /// Call this after the user signs-up to decide whether to show the dialog.
  Future<void> checkAndShow({VoidCallback? onJobCreated}) async {
    onJobCreatedCallback = onJobCreated;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    try {
      final doc = await _db.collection('users').doc(uid).get();
      final skipped = doc.data()?['hasSkippedOnboarding'] ?? false;
      if (!skipped) {
        _resetState();
        isVisible.value = true;
      }
    } catch (_) {
      // If we can't read Firestore just show the modal; it's non-blocking.
      _resetState();
      isVisible.value = true;
    }
  }

  void show({VoidCallback? onJobCreated}) {
    onJobCreatedCallback = onJobCreated;
    _resetState();
    isVisible.value = true;
  }

  Future<void> goToForm() async {
    isSkipping.value = true;
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        await _db.collection('users').doc(uid).update({
          'hasSkippedOnboarding': true,
        });
      }
    } catch (e) {
      debugPrint('FirstJobModal: error persisting skip – $e');
    } finally {
      isSkipping.value = false;
      close();

      // Initialize AddJobController for the new dialog
      Get.delete<AddJobController>();
      final controller = Get.put(AddJobController());

      // Add a default task so validation passes
      controller.tasks.add(
        JobTask(name: 'Initial Job Task', quantity: 1, price: 10),
      );

      // Open the simplified onboarding dialog
      Get.dialog(const OnboardingJobDialog(), barrierDismissible: false);
    }
  }

  /* 
  // ─── Form step (step 2) ────────────────────────────────────────────────────

  void goToQuoteStep() => step.value = 3;

  void backToForm() => step.value = 2;

  void backToWelcome() => step.value = 1;

  void toggleSendQuote(bool value) => sendQuote.value = value;

  Future<void> finishOnboarding() async {
    if (isLoading.value) return;
    isLoading.value = true;

    try {
      final customerId = exampleCustomerId.value;
      if (customerId == null || customerId.isEmpty) {
        throw Exception(
          'Example Customer not found. Please wait a moment and try again.',
        );
      }

      final tenantId = AppPreferences.getTenantId() ?? '';
      final uid = FirebaseAuth.instance.currentUser?.uid;

      // 1. Build scheduled timestamp
      DateTime scheduledAt;
      try {
        scheduledAt = DateTime.parse(
          '${scheduledDate.value}T${scheduledTime.value}:00',
        );
      } catch (_) {
        scheduledAt = DateTime.now().add(const Duration(days: 1));
      }

      // 2. Fetch tenant data to get accounting default
      Map<String, dynamic> tenantDataMap = {};
      try {
        final tenantSnap = await _db.collection('tenants').doc(tenantId).get();
        if (tenantSnap.exists) tenantDataMap = tenantSnap.data() ?? {};
      } catch (_) {}

      // 3. Create the Job document
      final jobData = {
        'customerId': customerId,
        'tenantId': tenantId,
        'title': kJobTitle,
        'reference': kReference,
        'status': sendQuote.value ? 'waiting' : 'pending',
        'totalAmount': double.tryParse(kAmount) ?? 30.0,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'scheduledAt': Timestamp.fromDate(scheduledAt),
        'customerName': kCustomerName,
        'jobNumber':
            'JOB-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}',
        'type': sendQuote.value ? 'quote' : 'job',
        'syncToAccounting': (tenantDataMap['accountingIntegration'] as Map<String, dynamic>?)?['autoSync'] ?? true,
      };

      final jobRef = await _db.collection('jobs').add(jobData);
      final jobId = jobRef.id;

      // 3. Create Task
      final taskData = {
        'jobId': jobId,
        'tenantId': tenantId,
        'name': kJobTitle,
        'price': double.tryParse(kAmount) ?? 30.0,
        'quantity': int.tryParse(kQuantity) ?? 1,
        'completed': false,
        'createdAt': FieldValue.serverTimestamp(),
      };
      await _db.collection('tasks').add(taskData);

      // 4. Increment customer activeJobs
      try {
        await _db.collection('customers').doc(customerId).update({
          'activeJobs': FieldValue.increment(1),
          'lastActive': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        debugPrint('FirstJobModal: customer update error (non-fatal): $e');
      }

      // 5. Optionally send quotation email via Cloud Function
      if (sendQuote.value) {
        try {
          final tenantSnap = await _db
              .collection('tenants')
              .doc(tenantId)
              .get();
          final customerSnap = await _db
              .collection('customers')
              .doc(customerId)
              .get();

          if (tenantSnap.exists && customerSnap.exists) {
            final callable = _functions.httpsCallable('sendQuotationEmail');
            await callable.call({
              'job': {'id': jobId, ...jobData},
              'tasks': [
                {'id': 'temp-task-id', ...taskData},
              ],
              'tenant': {'id': tenantId, ...tenantSnap.data()!},
              'customerData': {'id': customerId, ...customerSnap.data()!},
              'validUntil': DateTime.now()
                  .add(const Duration(days: 30))
                  .toIso8601String(),
            });
          }
        } catch (e) {
          debugPrint('FirstJobModal: quote email error (non-fatal): $e');
          AppSnackbar().show(
            title: 'Note',
            message: 'Job created, but failed to send example quote email.',
            type: SnackType.warning,
          );
        }
      }

      // 6. Mark onboarding complete in Firestore
      if (uid != null) {
        try {
          await _db.collection('users').doc(uid).update({
            'hasSkippedOnboarding': true,
          });
        } catch (_) {}
      }

      AppSnackbar().show(
        title: 'Success',
        message: 'Example job created successfully!',
        type: SnackType.success,
      );

      onJobCreatedCallback?.call();
      close();
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: e.toString().replaceFirst('Exception: ', ''),
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }
  */

  // ─── Helpers ───────────────────────────────────────────────────────────────

  void close() {
    isVisible.value = false;
    _resetState();
  }

  void toggleDontShowAgain(bool value) => dontShowAgain.value = value;

  Future<void> skipOnboarding() async {
    isSkipping.value = true;
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        await _db.collection('users').doc(uid).update({
          'hasSkippedOnboarding': true,
        });
      }
    } catch (e) {
      debugPrint('FirstJobModal: error persisting skip – $e');
    } finally {
      isSkipping.value = false;
      close();
    }
  }

  void _resetState() {
    step.value = 1;
    dontShowAgain.value = false;
    isSkipping.value = false;
  }
}
