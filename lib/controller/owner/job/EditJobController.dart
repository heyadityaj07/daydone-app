import 'package:day_done/model/money.dart';
import 'package:day_done/model/payment_update.dart';
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/controller/owner/job/jobs_controller.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/model/task_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/services/job_reference_recycle_service.dart';
import 'package:day_done/services/notification_service.dart';
import 'package:day_done/views/job/bottom_sheet/DeleteJobBottomSheet.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

double _parseToDouble(dynamic value, {double defaultValue = 0.0}) {
  if (value == null) return defaultValue;
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? defaultValue;
  return defaultValue;
}

bool _parseToBool(dynamic value, {bool defaultValue = false}) {
  if (value is bool) return value;
  if (value is String) return value.toLowerCase() == 'true';
  return defaultValue;
}

class EditJobController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final Rxn<HomeJobModel> jobData = Rxn<HomeJobModel>();
  final RxBool isLoading = false.obs;

  bool get isLocked {
    final job = jobData.value;
    if (job == null) return false;
    return job.status.toLowerCase() == 'completed' &&
        job.paymentStatus.toLowerCase() == 'paid';
  }

  StreamSubscription? _holidaySub;
  var approvedHolidays = <Map<String, dynamic>>[].obs;

  // Form Controllers
  final titleController =
      TextEditingController(); // Job Title / Work Order Number
  final customerController = TextEditingController();
  final jobIdController = TextEditingController(); // Job Reference
  final customerAddressController = TextEditingController();
  final descriptionController = TextEditingController();
  final dateController = TextEditingController();
  final timeController = TextEditingController();
  final endTimeController = TextEditingController();
  final internalNotesController = TextEditingController();
  final customerNotesController = TextEditingController();
  final tagInputController = TextEditingController();
  final tagsController = TextEditingController();
  final availableAddresses = <String>[].obs;

  // Selected Data
  final jobTags = <String>[].obs;
  String selectedCustomerId = '';
  var selectedPropertyId = "".obs;
  final assignedEmployees = <String>[].obs;

  String? get currentUserId =>
      FirebaseAuth.instance.currentUser?.uid ?? AppPreferences.getUserId();

  bool get isAssignedToMe {
    final uid = currentUserId;
    return uid != null && assignedEmployees.contains(uid);
  }

  void toggleAssignToMe() {
    final uid = currentUserId;
    if (uid != null) {
      if (assignedEmployees.contains(uid)) {
        assignedEmployees.remove(uid);
      } else {
        assignedEmployees.add(uid);
      }
    }
  }

  final allowedPaymentMethods = <String>[].obs;
  final paymentTerms = "due_on_completion".obs;
  final customDepositPercentage = 20.obs;
  final sendQuote = false.obs;
  final isRecurring = false.obs;
  final remindCustomer24h = false.obs;
  final noTimeRequired = false.obs;
  final noDateRequired = false.obs;

  // VAT properties
  var vatEnabled = false.obs;
  var pricesIncludeVAT = false.obs;
  var vatRate = 0.0.obs;
  var jobsRequireWorkOrderNumbers = false.obs;
  var customerVatExempt = false.obs;

  // Data Lists
  final tasks = <JobTask>[].obs;
  final allEmployees = <Map<String, dynamic>>[].obs;
  final allCustomers = <Map<String, dynamic>>[].obs;
  final taskTemplates = <Map<String, dynamic>>[].obs;

  // Recurring Options
  final recurringInterval = 1.obs;
  final recurringFrequency = "Weeks".obs;
  final recurringDays = <String>[].obs;
  final recurringEndCondition = "Never".obs;
  final Rxn<DateTime> recurringEndDate = Rxn<DateTime>();
  final recurringOccurrences = 1.obs;

  // View Totals
  final subtotal = 0.0.obs;
  final vatAmount = 0.0.obs;
  final totalAmount = 0.0.obs;

  @override
  void onInit() {
    super.onInit();
    final String? jobId = Get.arguments;
    _fetchEmployees();
    _fetchCustomers();
    _fetchTaskTemplates();
    if (jobId != null) {
      fetchJobDetails(jobId);
    }
    final tenantId = AppPreferences.getTenantId();
    if (tenantId != null) {
      _listenToApprovedHolidays(tenantId);
    }
  }

  Future<void> _fetchEmployees() async {
    try {
      final tenantId = AppPreferences.getTenantId();
      if (tenantId == null || tenantId.isEmpty) return;

      final snap = await _db
          .collection('users')
          .where('tenantId', isEqualTo: tenantId)
          .get();
      allEmployees.assignAll(
        snap.docs.map((d) => {'id': d.id, ...d.data()}).toList(),
      );
    } catch (_) {}
  }

  Future<void> _fetchCustomers() async {
    try {
      final tenantId = AppPreferences.getTenantId();
      if (tenantId == null || tenantId.isEmpty) return;

      final snap = await _db
          .collection('customers')
          .where('tenantId', isEqualTo: tenantId)
          .where('status', isEqualTo: 'Active')
          .get();
      allCustomers.assignAll(
        snap.docs.map((d) => {'id': d.id, ...d.data()}).toList(),
      );
    } catch (_) {}
  }

  Future<void> _fetchTaskTemplates() async {
    try {
      final tenantId = AppPreferences.getTenantId();
      if (tenantId == null || tenantId.isEmpty) return;

      final snap = await _db
          .collection('taskTemplates')
          .where('tenantId', isEqualTo: tenantId)
          .get();
      taskTemplates.assignAll(
        snap.docs.map((d) => {'id': d.id, ...d.data()}).toList(),
      );
    } catch (_) {}
  }

  Future<void> fetchJobDetails(String id) async {
    isLoading.value = true;
    try {
      DocumentSnapshot doc = await _db.collection('jobs').doc(id).get();
      if (doc.exists) {
        final rawJob = doc.data() as Map<String, dynamic>;
        final job = HomeJobModel.fromFirestore(doc);
        jobData.value = job;
        Map<String, dynamic> tenantData = const {};

        // Resolve VAT exactly once using the same priority as the web app:
        // job-level values, then the locked quote snapshot, then tenant defaults.
        // `containsKey` is important: an explicit 0% rate or disabled flag is
        // a valid saved choice and must never be replaced by the tenant default.
        final tenantId = AppPreferences.getTenantId();
        if (tenantId != null) {
          final tenantDoc = await _db.collection('tenants').doc(tenantId).get();
          if (tenantDoc.exists) {
            tenantData = tenantDoc.data() as Map<String, dynamic>;
            jobsRequireWorkOrderNumbers.value =
                tenantData['jobsRequireWorkOrderNumbers'] ?? false;
          }
        }
        _resolveVatSettings(rawJob, tenantData);

        await _populateFields(job);
      }
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Fetch failed: $e",
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void _resolveVatSettings(
    Map<String, dynamic> job,
    Map<String, dynamic> tenant,
  ) {
    final snapshot = job['vatSnapshot'] is Map
        ? Map<String, dynamic>.from(job['vatSnapshot'] as Map)
        : const <String, dynamic>{};
    final tenantVat = tenant['vatSettings'] is Map
        ? Map<String, dynamic>.from(tenant['vatSettings'] as Map)
        : const <String, dynamic>{};

    vatEnabled.value = job.containsKey('vatEnabled')
        ? _parseToBool(job['vatEnabled'])
        : snapshot.containsKey('enabled')
        ? _parseToBool(snapshot['enabled'])
        : _parseToBool(tenantVat['enabled']);
    pricesIncludeVAT.value = job.containsKey('pricesIncludeVAT')
        ? _parseToBool(job['pricesIncludeVAT'])
        : snapshot.containsKey('pricesIncludeVAT')
        ? _parseToBool(snapshot['pricesIncludeVAT'])
        : _parseToBool(
            tenantVat['pricesIncludeVAT'] ?? tenantVat['pricesIncludeVat'],
          );
    vatRate.value = job.containsKey('vatRate')
        ? _parseToDouble(job['vatRate'])
        : snapshot.containsKey('defaultRate')
        ? _parseToDouble(snapshot['defaultRate'])
        : _parseToDouble(
            tenantVat['defaultRate'] ?? tenantVat['defaultVatRate'],
          );
  }

  Future<void> _populateFields(HomeJobModel job) async {
    titleController.text = job.worksOrder;
    customerController.text = job.customerName;
    selectedCustomerId = job.customerId;
    selectedPropertyId.value = job.propertyId;
    // Use the value stored with the job until the current customer record is
    // available. This avoids charging VAT while an exempt customer is loading.
    customerVatExempt.value = job.customerVatExempt;

    // Population logic updated to handle multiple addresses
    if (selectedCustomerId.isNotEmpty) {
      try {
        final custDoc = await _db
            .collection('customers')
            .doc(selectedCustomerId)
            .get();
        if (custDoc.exists) {
          final customerData = custDoc.data() as Map<String, dynamic>;
          customerVatExempt.value = customerData['vatExempt'] ?? false;
          _updateAvailableAddresses(customerData);

          // Determine initial address from job, favoring propertyAddress if available
          String initialAddress = job.propertyAddress.isNotEmpty
              ? job.propertyAddress
              : job.customerAddress;

          // Ensure the job's current address is in the list so dropdown can show it
          if (initialAddress.isNotEmpty &&
              !availableAddresses.contains(initialAddress)) {
            availableAddresses.insert(0, initialAddress);
          }

          customerAddressController.text = initialAddress.isNotEmpty
              ? initialAddress
              : (availableAddresses.isNotEmpty ? availableAddresses.first : '');
        } else {
          customerAddressController.text = job.customerAddress;
          availableAddresses.assignAll(
            [job.customerAddress].where((a) => a.isNotEmpty),
          );
        }
      } catch (_) {
        customerAddressController.text = job.customerAddress;
        availableAddresses.assignAll(
          [job.customerAddress].where((a) => a.isNotEmpty),
        );
      }
    } else {
      customerAddressController.text = job.customerAddress;
      availableAddresses.assignAll(
        [job.customerAddress].where((a) => a.isNotEmpty),
      );
    }

    // Use jobReference for reference controller, no fallback
    jobIdController.text = job.jobReference;

    descriptionController.text = job.description;

    List<String> tags = (job.tags ?? []).map((e) => e.toString()).toList();
    jobTags.assignAll(tags);

    internalNotesController.text = job.internalNotes;
    customerNotesController.text = job.customerNotes;
    String rawPaymentTerms = job.paymentTerms.isEmpty
        ? "due_on_completion"
        : job.paymentTerms;

    // Map legacy readable labels to technical underscored keys
    if (rawPaymentTerms == "Due on Completion" ||
        rawPaymentTerms == "total" ||
        rawPaymentTerms == "on_completion") {
      rawPaymentTerms = "due_on_completion";
    } else if (rawPaymentTerms.contains("10%")) {
      rawPaymentTerms = "deposit_10";
    } else if (rawPaymentTerms.contains("50%")) {
      rawPaymentTerms = "deposit_50";
    }

    if (rawPaymentTerms.startsWith('deposit_') &&
        rawPaymentTerms != 'deposit_10' &&
        rawPaymentTerms != 'deposit_50') {
      final valStr = rawPaymentTerms.replaceAll('deposit_', '');
      final pct = int.tryParse(valStr);
      if (pct != null && pct > 0 && pct < 100) {
        customDepositPercentage.value = pct;
      }
      rawPaymentTerms = 'custom';
    } else if (![
      'due_on_completion',
      'deposit_10',
      'deposit_50',
    ].contains(rawPaymentTerms)) {
      rawPaymentTerms = 'due_on_completion';
    }

    paymentTerms.value = rawPaymentTerms;
    sendQuote.value = job.sendQuote;

    // Tasks (Line Items) - Handle ID list vs Object snapshots
    // Priority: embedded employeeTasks/tasks array → tasks sub-collection → blank row
    final List<JobTask> loadedTasks = [];
    final rawTasks = job.effectiveTasks;

    if (rawTasks.isNotEmpty) {
      // Embedded array path (tasks stored on the job document)
      for (var t in rawTasks) {
        try {
          if (t is String) {
            // Legacy: array contains task document IDs
            final taskDoc = await _db.collection('tasks').doc(t).get();
            if (taskDoc.exists) {
              final task = JobTask.fromFirestore(taskDoc);
              task.vatRate ??= vatRate.value;
              loadedTasks.add(task);
            }
          } else if (t is Map) {
            loadedTasks.add(
              JobTask(
                id: t['id']?.toString(),
                name: t['name'] ?? '',
                description: t['description'] ?? '',
                price: _parseToDouble(t['price']),
                quantity: _parseToDouble(t['quantity'], defaultValue: 1.0),
                vatRate: t.containsKey('vatRate')
                    ? _parseToDouble(t['vatRate'])
                    : vatRate.value,
                completed: t['completed'] ?? false,
              ),
            );
          }
        } catch (e) {
          debugPrint("EditJobController: Error parsing embedded task: $e");
        }
      }
    }

    // Fallback: query the dedicated tasks sub-collection (matches JobDetailsController)
    if (loadedTasks.isEmpty) {
      try {
        final taskSnap = await _db
            .collection('tasks')
            .where('jobId', isEqualTo: job.id)
            .get();
        for (final doc in taskSnap.docs) {
          try {
            final task = JobTask.fromFirestore(doc);
            task.vatRate ??= vatRate.value;
            loadedTasks.add(task);
          } catch (e) {
            debugPrint(
              "EditJobController: Error parsing task from sub-collection: $e",
            );
          }
        }
      } catch (e) {
        debugPrint("EditJobController: Error fetching tasks fallback: $e");
      }
    }

    // Always ensure at least one blank row so the user can add tasks
    if (loadedTasks.isEmpty) {
      loadedTasks.add(
        JobTask(name: '', quantity: 1, price: 0, vatRate: vatRate.value),
      );
    }
    tasks.assignAll(loadedTasks);

    // Team
    final employeesList = (job.assignedEmployees ?? [])
        .map((e) => e.toString())
        .toList();
    assignedEmployees.assignAll(employeesList);

    // Schedule
    if (job.scheduledAt != null) {
      dateController.text = DateFormat('dd-MM-yyyy').format(job.scheduledAt!);
      timeController.text = DateFormat('HH:mm').format(job.scheduledAt!);
    }
    if (job.endDate != null) {
      endTimeController.text = DateFormat('HH:mm').format(job.endDate!);
    }
    noTimeRequired.value = job.noTimeRequired;

    // No date required
    noDateRequired.value = job.noDateRequired;

    // Recurring
    isRecurring.value = job.isRecurring;

    // Reverse mapping for UI labels
    String uiFreq = "Weeks";
    switch (job.recurringFrequency.toLowerCase()) {
      case 'daily':
      case 'days':
        uiFreq = "Days";
        break;
      case 'weekly':
      case 'weeks':
        uiFreq = "Weeks";
        break;
      case 'monthly':
      case 'months':
        uiFreq = "Months";
        break;
      case 'yearly':
      case 'years':
        uiFreq = "Years";
        break;
      default:
        uiFreq = "Weeks";
    }
    recurringFrequency.value = uiFreq;
    recurringInterval.value = (job.recurringInterval is int)
        ? job.recurringInterval
        : int.tryParse(job.recurringInterval.toString()) ?? 1;
    recurringEndDate.value = job.recurringEndDate;

    // Map days back to short format for UI: Sunday -> Sun
    final Map<String, String> reverseDayMap = {
      'Sunday': 'Sun',
      'Monday': 'Mon',
      'Tuesday': 'Tue',
      'Wednesday': 'Wed',
      'Thursday': 'Thu',
      'Friday': 'Fri',
      'Saturday': 'Sat',
    };
    recurringDays.assignAll(
      (job.recurringDays ?? []).map((d) => reverseDayMap[d] ?? d).toList(),
    );

    remindCustomer24h.value = job.remind24Hrs;

    // Payment Methods
    allowedPaymentMethods.assignAll(
      (job.allowedPaymentMethods ?? []).map((e) {
        String method = e.toString();
        // Map legacy readable labels to new technical keys
        if (method == "Bank Transfer") return "bank_transfer";
        if (method == "Cash") return "cash";
        if (method == "Online Payment") return "online_payment";
        return method;
      }).toList(),
    );

    calculateTotals();
  }

  void calculateTotals() {
    final lines = <PricedLine>[];

    for (var task in tasks) {
      double rate = 0;
      if (vatEnabled.value && !customerVatExempt.value) {
        rate = task.vatRate ?? vatRate.value;
        task.vatRate = rate; // Ensure it's not null before saving
      }
      lines.add((amount: task.lineTotal, vatRate: rate));
    }

    // The job keeps its overall discount while it is edited here.
    final totals = jobTotals(
      lines,
      pricesIncludeVAT: pricesIncludeVAT.value,
      discountType: jobData.value?.discountType,
      discountValue: jobData.value?.discountValue ?? 0,
    );

    subtotal.value = totals.subtotal - totals.discount;
    vatAmount.value = totals.vat;
    totalAmount.value = totals.total;
    tasks.refresh();
  }

  void addTask() {
    tasks.add(JobTask(name: "", vatRate: vatRate.value));
    calculateTotals();
  }

  void removeTask(int index) {
    if (tasks.length > 1) {
      tasks.removeAt(index);
      calculateTotals();
    }
  }

  void toggleRecurringDay(String day) {
    if (recurringDays.contains(day)) {
      recurringDays.remove(day);
    } else {
      recurringDays.add(day);
    }
  }

  // NEW: Toggle payment method
  void togglePaymentMethod(String method) {
    if (allowedPaymentMethods.contains(method)) {
      if (allowedPaymentMethods.length > 1) {
        allowedPaymentMethods.remove(method);
      } else {
        AppSnackbar().show(
          title: "Warning",
          message: "At least one payment method must be selected",
          type: SnackType.warning,
        );
      }
    } else {
      allowedPaymentMethods.add(method);
    }
  }

  void addTag(String tag) {
    final trimmed = tag.trim();
    if (trimmed.isNotEmpty && !jobTags.contains(trimmed)) {
      jobTags.add(trimmed);
    }
    tagInputController.clear();
  }

  void removeTag(String tag) {
    jobTags.remove(tag);
  }

  Future<void> stopRecurringSeries({bool deleteFuture = true}) async {
    final job = jobData.value;
    if (job == null || job.seriesId.isEmpty) return;

    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text("Stop Recurring Series"),
        content: Text(
          deleteFuture
              ? "All future scheduled occurrences in this series will be deleted. This cannot be undone."
              : "All future scheduled occurrences will remain as individual jobs, but the recurring connection will be broken.",
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: deleteFuture ? errorRed : primary,
            ),
            onPressed: () => Get.back(result: true),
            child: Text(
              deleteFuture ? "Delete Series" : "Stop Recurring",
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    isLoading.value = true;
    try {
      final batch = _db.batch();
      final seriesId = job.seriesId;

      if (deleteFuture) {
        // Find future scheduled jobs in same series
        final snap = await _db
            .collection('jobs')
            .where('seriesId', isEqualTo: seriesId)
            .where('status', isEqualTo: 'scheduled')
            .get();

        for (var doc in snap.docs) {
          if (doc.id == job.id) continue;

          // Delete tasks for each job
          final taskSnap = await _db
              .collection('tasks')
              .where('jobId', isEqualTo: doc.id)
              .get();
          for (var t in taskSnap.docs) {
            batch.delete(t.reference);
          }

          batch.delete(doc.reference);
        }
      } else {
        // Just remove seriesId from future scheduled jobs to break the link
        final snap = await _db
            .collection('jobs')
            .where('seriesId', isEqualTo: seriesId)
            .where('status', isEqualTo: 'scheduled')
            .get();
        for (var doc in snap.docs) {
          batch.update(doc.reference, {'seriesId': '', 'isRecurring': false});
        }
      }

      // Update current job
      batch.update(_db.collection('jobs').doc(job.id), {
        'isRecurring': false,
        'seriesId': '',
        'updatedAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      isRecurring.value = false;
      jobData.value = job.copyWith(isRecurring: false, seriesId: '');

      AppSnackbar().show(
        title: "Success",
        message: "Recurring series stopped successfully",
        type: SnackType.success,
      );

      Get.back();
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to stop series: $e",
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _deleteFutureJobsInSeries(
    String seriesId,
    String currentJobId,
  ) async {
    final snap = await _db
        .collection('jobs')
        .where('seriesId', isEqualTo: seriesId)
        .where('status', isEqualTo: 'scheduled')
        .get();

    WriteBatch batch = _db.batch();
    int count = 0;
    for (var doc in snap.docs) {
      if (doc.id == currentJobId) continue;

      final taskSnap = await _db
          .collection('tasks')
          .where('jobId', isEqualTo: doc.id)
          .get();
      for (var t in taskSnap.docs) {
        batch.delete(t.reference);
      }

      batch.delete(doc.reference);
      count++;
      if (count > 400) {
        await batch.commit();
        batch = _db.batch();
        count = 0;
      }
    }
    if (count > 0) await batch.commit();
  }

  Future<void> deleteJob() async {
    final job = jobData.value;
    if (job == null) return;

    final hasGeneratedSeries = job.seriesId.isNotEmpty;

    showModalBottomSheet(
      context: Get.context!,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DeleteJobBottomSheet(
        jobName: job.title,
        isRecurring: hasGeneratedSeries,
        onConfirm: () => _performDeletion(job: job, deleteSeries: false),
        onConfirmSeries: hasGeneratedSeries
            ? () => _performDeletion(job: job, deleteSeries: true)
            : null,
      ),
    );
  }

  Future<void> _performDeletion({
    required HomeJobModel job,
    required bool deleteSeries,
  }) async {
    try {
      final batch = _db.batch();

      final String? tenantId = AppPreferences.getTenantId();
      if (deleteSeries && job.seriesId.isNotEmpty && tenantId != null) {
        // 1. Delete all jobs in the series
        final seriesSnap = await _db
            .collection('jobs')
            .where('recurringJobId', isEqualTo: job.seriesId)
            .where('tenantId', isEqualTo: tenantId)
            .get();

        const batchLimit = 490;
        WriteBatch currentBatch = _db.batch();
        int opCount = 0;
        final List<WriteBatch> batches = [];
        final Map<String, int> customerDecrements = {};
        int totalJobsDeleted = 0;

        for (final doc in seriesSnap.docs) {
          final id = doc.id;
          final refStr = (doc.data()['jobReference'] ?? '').toString();

          final taskSnap = await _db
              .collection('tasks')
              .where('jobId', isEqualTo: id)
              .get();

          final draftSnapByRef = refStr.isNotEmpty
              ? await _db
                    .collection('jobDrafts')
                    .where('jobReference', isEqualTo: refStr)
                    .get()
              : null;

          final jobOps =
              1 + taskSnap.docs.length + 1 + (draftSnapByRef?.docs.length ?? 0);
          if (opCount + jobOps > batchLimit) {
            batches.add(currentBatch);
            currentBatch = _db.batch();
            opCount = 0;
          }

          for (final td in taskSnap.docs) {
            currentBatch.delete(td.reference);
          }
          currentBatch.delete(_db.collection('jobDrafts').doc(id));
          if (draftSnapByRef != null) {
            for (final d in draftSnapByRef.docs) {
              currentBatch.delete(d.reference);
            }
          }
          currentBatch.delete(doc.reference);
          opCount += jobOps;
          totalJobsDeleted++;

          final cid = (doc.data()['customerId'] ?? '').toString();
          if (cid.isNotEmpty) {
            customerDecrements[cid] = (customerDecrements[cid] ?? 0) + 1;
          }
        }
        if (opCount > 0) batches.add(currentBatch);

        for (final b in batches) {
          await b.commit();
        }

        try {
          await JobReferenceRecycleService.releaseDeletedReferences(
            _db,
            tenantId,
            seriesSnap.docs
                .where((doc) {
                  final data = doc.data();
                  final reference = (data['jobReference'] ?? '')
                      .toString()
                      .toUpperCase();
                  return data['isSiteVisit'] != true &&
                      data['jobType'] != 'site_visit' &&
                      data['type'] != 'site_visit' &&
                      !reference.startsWith('SV-');
                })
                .map((doc) => (doc.data()['jobReference'] ?? '').toString()),
          );
        } catch (e) {
          debugPrint('Could not recycle recurring job references: $e');
        }

        // 2. Delete the recurring definition
        try {
          await _db
              .collection('recurringJobDefinitions')
              .doc(job.seriesId)
              .delete();
        } catch (_) {}

        // 3. Update metrics
        try {
          await _db.collection('tenants').doc(tenantId).update({
            'jobCount': FieldValue.increment(-totalJobsDeleted),
          });
        } catch (e) {
          debugPrint('Could not update tenant jobCount: $e');
        }
        for (final entry in customerDecrements.entries) {
          try {
            await _db.collection('customers').doc(entry.key).update({
              'activeJobs': FieldValue.increment(-entry.value),
            });
          } catch (_) {}
        }
      } else {
        // Single job deletion
        final taskSnap = await _db
            .collection('tasks')
            .where('jobId', isEqualTo: job.id)
            .get();
        for (final d in taskSnap.docs) {
          batch.delete(d.reference);
        }
        batch.delete(_db.collection('jobs').doc(job.id));

        // Also delete from jobDrafts collection
        batch.delete(_db.collection('jobDrafts').doc(job.id));
        final draftSnapById = await _db
            .collection('jobDrafts')
            .where('jobId', isEqualTo: job.id)
            .get();
        for (final d in draftSnapById.docs) {
          batch.delete(d.reference);
        }
        if (job.jobReference.isNotEmpty) {
          final draftSnapByRef = await _db
              .collection('jobDrafts')
              .where('jobReference', isEqualTo: job.jobReference)
              .get();
          for (final d in draftSnapByRef.docs) {
            batch.delete(d.reference);
          }
        }
      }

      await batch.commit();

      if (!deleteSeries && !job.isSiteVisit) {
        try {
          await JobReferenceRecycleService.releaseDeletedReferences(
            _db,
            tenantId ?? job.tenantId,
            [job.jobReference],
          );
        } catch (e) {
          debugPrint('Could not recycle job reference: $e');
        }
      }

      if (!deleteSeries) {
        if (job.customerId.isNotEmpty) {
          try {
            await _db.collection('customers').doc(job.customerId).update({
              'activeJobs': FieldValue.increment(-1),
            });
          } catch (e) {
            debugPrint('Could not update customer activeJobs: $e');
          }
        }
        try {
          await _db.collection('tenants').doc(job.tenantId).update({
            'jobCount': FieldValue.increment(-1),
          });
        } catch (e) {
          debugPrint('Could not update tenant jobCount: $e');
        }
      }

      AppSnackbar().show(
        title: 'Deleted',
        message: deleteSeries
            ? 'Recurring series deleted successfully'
            : 'Job deleted successfully',
        type: SnackType.success,
      );

      Get.back(); // Close edit screen
    } catch (e) {
      debugPrint('Failed to delete: $e');
    }
  }

  bool get isJobFullyPaidAndCompleted {
    final job = jobData.value;
    if (job == null) return false;
    return job.status.toLowerCase() == 'completed' &&
        job.paymentStatus.toLowerCase() == 'paid';
  }

  bool get isRecurringInstance {
    final job = jobData.value;
    if (job == null) return false;
    return job.isRecurring && job.seriesId.isNotEmpty;
  }

  Future<void> updateJob() async {
    if (jobData.value == null) return;

    if (isJobFullyPaidAndCompleted) {
      AppSnackbar().show(
        title: "Error",
        message: "Cannot edit a completed job with full payment received.",
        type: SnackType.error,
      );
      return;
    }

    if (isRecurringInstance && sendQuote.value) {
      AppSnackbar().show(
        title: "Error",
        message:
            "Cannot send quotation for recurring job instances. This would create duplicate series.",
        type: SnackType.error,
      );
      return;
    }

    if (allowedPaymentMethods.isEmpty) {
      AppSnackbar().show(
        title: "Validation Error",
        message: "Please select at least one allowed payment method.",
        type: SnackType.error,
      );
      return;
    }

    if (tasks.isEmpty) {
      AppSnackbar().show(
        title: "Error",
        message: "Please add at least one line item",
        type: SnackType.error,
      );
      return;
    }

    for (int i = 0; i < tasks.length; i++) {
      final task = tasks[i];
      if (task.name.trim().isEmpty) {
        AppSnackbar().show(
          title: "Error",
          message: "Please enter a name for line item #${i + 1}",
          type: SnackType.error,
        );
        return;
      }
      if (task.quantity <= 0) {
        AppSnackbar().show(
          title: "Error",
          message: "Quantity for '${task.name}' must be greater than 0",
          type: SnackType.error,
        );
        return;
      }
      if (task.price <= 0) {
        AppSnackbar().show(
          title: "Error",
          message: "Price for '${task.name}' must be greater than 0",
          type: SnackType.error,
        );
        return;
      }
    }

    if (isRecurring.value &&
        recurringEndCondition.value == "On date" &&
        recurringEndDate.value != null &&
        dateController.text.isNotEmpty) {
      try {
        final start = DateFormat('dd-MM-yyyy').parse(dateController.text);
        final end = DateTime(
          recurringEndDate.value!.year,
          recurringEndDate.value!.month,
          recurringEndDate.value!.day,
        );
        if (end.isBefore(start)) {
          AppSnackbar().show(
            title: "Error",
            message: "Recurring end date cannot be before the start date",
            type: SnackType.error,
          );
          return;
        }
      } catch (_) {}
    }

    isLoading.value = true;
    try {
      DateTime? scheduledAt;
      DateTime? endDate;

      // If "No date required" is checked, skip date/time entirely
      if (!noDateRequired.value && dateController.text.isNotEmpty) {
        final datePart = DateFormat('dd-MM-yyyy').parse(dateController.text);
        TimeOfDay time = const TimeOfDay(hour: 0, minute: 0);
        if (timeController.text.isNotEmpty && !noTimeRequired.value) {
          final t = timeController.text.split(':');
          time = TimeOfDay(hour: int.parse(t[0]), minute: int.parse(t[1]));
        }
        scheduledAt = DateTime(
          datePart.year,
          datePart.month,
          datePart.day,
          time.hour,
          time.minute,
        );

        if (endTimeController.text.isNotEmpty && !noTimeRequired.value) {
          final et = endTimeController.text.split(':');
          endDate = DateTime(
            datePart.year,
            datePart.month,
            datePart.day,
            int.parse(et[0]),
            int.parse(et[1]),
          );
        }
      }

      final List<String> taskIds = [];
      final WriteBatch taskBatch = _db.batch();

      final List<Map<String, dynamic>> fullTaskMaps = [];
      for (int i = 0; i < tasks.length; i++) {
        var t = tasks[i];
        DocumentReference tRef;
        if (t.id != null && t.id!.isNotEmpty) {
          tRef = _db.collection('tasks').doc(t.id);
        } else {
          tRef = _db.collection('tasks').doc();
          t.id = tRef.id;
        }

        t.jobId = jobData.value!.id;
        t.tenantId = jobData.value!.tenantId;
        t.order = i;

        final map = t.toFirestore();

        taskBatch.set(tRef, map, SetOptions(merge: true));
        taskIds.add(tRef.id);

        final localMap = Map<String, dynamic>.from(map);
        localMap['id'] = tRef.id;
        fullTaskMaps.add(localMap);
      }

      // Update the job document with full task maps for consistency
      final jobRef = _db.collection('jobs').doc(jobData.value!.id);
      taskBatch.update(jobRef, {
        'tasks': taskIds,
        'employeeTasks': fullTaskMaps,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Delete tasks that are no longer in the list
      final oldTaskSnap = await _db
          .collection('tasks')
          .where('jobId', isEqualTo: jobData.value!.id)
          .get();
      for (var doc in oldTaskSnap.docs) {
        if (!taskIds.contains(doc.id)) {
          taskBatch.delete(doc.reference);
        }
      }

      await taskBatch.commit();

      final taskMaps = tasks.map((t) => t.toFirestore()).toList();

      final List<String> finalEmployees = List<String>.from(assignedEmployees);

      final currentJobStatus = jobData.value?.status ?? 'waiting';
      String newStatus = currentJobStatus;

      // If updating a previously-confirmed/waiting job with a date and employees, treat it as scheduled.
      if (scheduledAt != null &&
          (currentJobStatus == 'confirmed' || currentJobStatus == 'waiting') &&
          finalEmployees.isNotEmpty) {
        newStatus = 'scheduled';
      }

      // If noDateRequired, force status to waiting
      if (noDateRequired.value) {
        newStatus = 'waiting';
      }

      // Quote mode overrides everything to 'waiting'
      if (sendQuote.value) {
        newStatus = 'waiting';
      }

      // Scheduling fields are only strictly required if the job is being scheduled
      if (newStatus == 'scheduled') {
        if (finalEmployees.isEmpty) {
          AppSnackbar().show(
            title: "Validation Error",
            message: "Please assign at least one employee to schedule this job.",
            type: SnackType.error,
          );
          isLoading.value = false;
          return;
        }
      }

      String jobTitle = "";
      if (jobsRequireWorkOrderNumbers.value) {
        jobTitle = titleController.text.trim();
      } else {
        jobTitle = jobIdController.text.trim();
      }

      if (jobTitle.isEmpty) {
        final firstTask = tasks.isNotEmpty ? tasks[0].name.trim() : "";
        jobTitle = firstTask.isNotEmpty
            ? firstTask
            : "Job for ${customerController.text}";
      }

      final updatedJob = jobData.value!.copyWith(
        title: jobTitle,
        jobReference: jobIdController.text,
        description: descriptionController.text,
        customerName: customerController.text,
        customerId: selectedCustomerId,
        customerAddress: customerAddressController.text,
        tags: jobTags.toList(),
        internalNotes: internalNotesController.text,
        customerNotes: customerNotesController.text,
        paymentTerms: paymentTerms.value == 'custom'
            ? 'deposit_${customDepositPercentage.value}'
            : paymentTerms.value,
        sendQuote: sendQuote.value,
        allowedPaymentMethods: allowedPaymentMethods.toList(),
        assignedEmployees: finalEmployees,
        tasks: taskIds,
        employeeTasks: fullTaskMaps,
        totalAmount: totalAmount.value,
        vatEnabled: vatEnabled.value,
        vatRate: vatRate.value,
        pricesIncludeVAT: pricesIncludeVAT.value,
        scheduledAt: scheduledAt,
        endDate: endDate,
        // A date with no time is "any time"; web reads this flag, not "N/A".
        noTimeRequired: noDateRequired.value
            ? true
            : noTimeRequired.value ||
                  (!noDateRequired.value &&
                      dateController.text.isNotEmpty &&
                      timeController.text.isEmpty),
        isRecurring: isRecurring.value,
        recurringFrequency: _mapFrequency(recurringFrequency.value),
        recurringInterval: recurringInterval.value.toString(),
        recurringDays: recurringDays.map((d) => _mapDay(d)).toList(),
        recurringEndDate: recurringEndDate.value,
        status: newStatus,
        propertyAddress: customerAddressController.text.trim(),
        propertyId: selectedPropertyId.value,
        remind24Hrs: remindCustomer24h.value,
        worksOrder: jobIdController.text.trim(),
        quoteMode: sendQuote.value ? 'send' : 'none',
      );

      // ── Holiday Check ──────────────────────────────────────────────────────
      if (scheduledAt != null) {
        final employeesOnHoliday = finalEmployees.where((empId) {
          return isEmployeeOnHoliday(empId, scheduledAt!);
        }).toList();

        if (employeesOnHoliday.isNotEmpty) {
          final employeeNames = employeesOnHoliday
              .map((empId) {
                final emp = allEmployees.firstWhere(
                  (e) => e['id'] == empId,
                  orElse: () => {},
                );
                return emp['name'] ?? emp['fullName'] ?? "Unknown";
              })
              .join(", ");

          AppSnackbar().show(
            title: "Holiday Conflict",
            message:
                "$employeeNames ${employeesOnHoliday.length == 1 ? 'is' : 'are'} on holiday on this date.",
            type: SnackType.warning,
          );
          isLoading.value = false;
          return;
        }
      }

      // ── Overlap Check ──────────────────────────────────────────────────────
      if (scheduledAt != null) {
        final employeesOverlapping = finalEmployees.where((empId) {
          return isEmployeeOverlapping(empId, scheduledAt!);
        }).toList();

        if (employeesOverlapping.isNotEmpty) {
          final employeeNames = employeesOverlapping
              .map((empId) {
                final emp = allEmployees.firstWhere(
                  (e) => e['id'] == empId,
                  orElse: () => {},
                );
                return emp['name'] ?? emp['fullName'] ?? "Unknown";
              })
              .join(", ");

          AppSnackbar().show(
            title: "Schedule Conflict",
            message:
                "Cannot save job: $employeeNames ${employeesOverlapping.length == 1 ? 'is' : 'are'} already assigned to another job on this date.",
            type: SnackType.warning,
          );
          isLoading.value = false;
          return;
        }
      }

      await _db
          .collection('jobs')
          .doc(jobData.value!.id)
          .update(withoutServerOwnedFields(updatedJob.toMap()));

      // Check if recurring settings changed for an existing series
      bool recurringSettingsChanged = false;
      if (jobData.value!.isRecurring && isRecurring.value) {
        final oldJob = jobData.value!;
        final newFreq = _mapFrequency(recurringFrequency.value);
        final newInterval = recurringInterval.value.toString();
        final List<String> newDays = recurringDays
            .map((d) => _mapDay(d))
            .toList();

        if (oldJob.recurringFrequency != newFreq ||
            oldJob.recurringInterval.toString() != newInterval ||
            oldJob.recurringEndDate != recurringEndDate.value ||
            oldJob.recurringDays?.length != newDays.length ||
            (oldJob.recurringDays != null &&
                !oldJob.recurringDays!.every((d) => newDays.contains(d)))) {
          recurringSettingsChanged = true;
        }
      }

      // If newly marked as recurring, or settings changed, create a definition for the backend
      if ((isRecurring.value &&
              !jobData.value!.isRecurring &&
              scheduledAt != null) ||
          (recurringSettingsChanged && scheduledAt != null)) {
        String seriesId = jobData.value!.seriesId;

        // If updating existing series, delete future occurrences first
        if (recurringSettingsChanged && seriesId.isNotEmpty) {
          await _deleteFutureJobsInSeries(seriesId, jobData.value!.id);
        } else if (seriesId.isEmpty) {
          seriesId = _db.collection('jobs').doc().id;
          await _db.collection('jobs').doc(jobData.value!.id).update({
            'seriesId': seriesId,
          });
        }

        // Prepare tags as an array
        final List<String> tagsList = tagsController.text
            .trim()
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();

        // Mapping days to integers (1=Mon, 7=Sun)
        List<int> validDaysInt = recurringDays
            .map((d) => _mapDayToInt(d))
            .toList();
        if (validDaysInt.isEmpty) {
          validDaysInt = [scheduledAt.weekday];
        }

        final definition = {
          'tenantId': jobData.value!.tenantId,
          'createdBy': currentUserId,
          'status': 'pending',
          'createdAt': DateTime.now(),
          'recurrenceRule': {
            'interval': recurringInterval.value,
            'frequency': _mapFrequency(recurringFrequency.value),
            'days': validDaysInt,
            'endCondition': recurringEndCondition.value.toLowerCase(),
            'endDate': recurringEndDate.value != null
                ? DateFormat('yyyy-MM-dd').format(recurringEndDate.value!)
                : "",
            'occurrences': recurringOccurrences.value,
            'startDate': DateFormat('yyyy-MM-dd').format(scheduledAt),
            'startTime':
                '${scheduledAt.hour.toString().padLeft(2, '0')}:${scheduledAt.minute.toString().padLeft(2, '0')}',
            'noTimeRequired': noDateRequired.value
                ? true
                : noTimeRequired.value,
            'status': 'pending',
          },
          'jobTemplate': {
            'title': jobTitle,
            'jobReference': jobIdController.text.trim(),
            'description': descriptionController.text.trim(),
            'customerId': selectedCustomerId,
            'customerName': customerController.text,
            'customerAddress': customerAddressController.text.trim(),
            'propertyAddress': customerAddressController.text.trim(),
            'propertyId': selectedPropertyId.value,
            'tags': tagsList,
            'paymentTerms': paymentTerms.value == 'custom'
                ? 'deposit_${customDepositPercentage.value}'
                : paymentTerms.value,
            'allowedPaymentMethods': allowedPaymentMethods.toList(),
            'internalNotes': internalNotesController.text.trim(),
            'customerNotes': customerNotesController.text.trim(),
            'tasks': taskMaps,
            'sendQuote': sendQuote.value,
            'assignedEmployees': finalEmployees,
            'vatEnabled': jobData.value!.vatEnabled,
            'pricesIncludeVAT': jobData.value!.pricesIncludeVAT,
            'defaultVatRate': jobData.value!.vatRate,
            'customerVatExempt': jobData.value!.customerVatExempt,
            'seriesId': seriesId,
            'remind24Hrs': remindCustomer24h.value,
            'worksOrder': jobIdController.text.trim(),
            'quoteMode': sendQuote.value ? 'send' : 'none',
          },
        };

        await _db.collection('recurringJobDefinitions').add(definition);

        AppSnackbar().show(
          title: "Series Updated",
          message:
              "The recurring series has been updated. New occurrences will be generated shortly.",
          type: SnackType.success,
        );
      }

      // Notify assigned employees
      final List<String> targetIds = finalEmployees
          .where((id) => id != currentUserId)
          .toList();
      if (targetIds.isNotEmpty) {
        // 1. Send Push Notification
        await NotificationService.sendPushNotification(
          employeeIds: targetIds,
          title: 'Job Assignment Updated',
          body:
              'You have been assigned to/updated on job: ${jobIdController.text.trim()}',
          jobId: jobData.value!.id,
          type: 'job_updated',
          tenantId: AppPreferences.getTenantId(),
          businessName: AppPreferences.getDisplayName(),
        );

        // 2. Create In-App Notifications (Tenant Stream)
        final List<Map<String, dynamic>> newNotifications = targetIds.map((
          targetId,
        ) {
          return {
            'id': DateTime.now().millisecondsSinceEpoch.toString() + targetId,
            'title': 'Job Assignment Updated',
            'message':
                'You have been assigned to/updated on job: ${jobIdController.text.trim()}',
            'type': 'job_updated',
            'createdAt': DateTime.now().millisecondsSinceEpoch,
            'isRead': false,
            'metadata': {
              'jobId': jobData.value!.id,
              'jobReference': jobIdController.text.trim(),
              'employeeId': targetId,
            },
          };
        }).toList();

        await _db
            .collection('notifications')
            .doc(AppPreferences.getTenantId()!)
            .set({
              'notifications': FieldValue.arrayUnion(newNotifications),
            }, SetOptions(merge: true));
        debugPrint(
          "EditJobController: In-app notifications updated in tenant stream.",
        );
      }

      Get.back();

      AppSnackbar().show(
        title: "Success",
        message: "Job updated successfully",
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Update failed: $e",
        type: SnackType.error,
      );
      debugPrint(e.toString());
    } finally {
      isLoading.value = false;
    }
  }

  List<DateTime> _generateOccurrenceDates(DateTime startDate) {
    List<DateTime> dates = [];

    DateTime current = DateTime(startDate.year, startDate.month, startDate.day);

    String freq = _mapFrequency(recurringFrequency.value);
    int interval = recurringInterval.value;
    List<String> validDays = recurringDays.map((d) => _mapDay(d)).toList();

    // Default to current date's weekday if none selected for weekly/biweekly
    if ((freq == 'weekly' || freq == 'biweekly') && validDays.isEmpty) {
      List<String> weekDaysMap = [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday',
      ];
      validDays = [weekDaysMap[current.weekday - 1]];
    }

    int maxOccurrences = 52;
    if (recurringEndCondition.value == 'After') {
      maxOccurrences = recurringOccurrences.value;
    }

    DateTime? maxDate;
    if (recurringEndCondition.value == 'On date' &&
        recurringEndDate.value != null) {
      maxDate = DateTime(
        recurringEndDate.value!.year,
        recurringEndDate.value!.month,
        recurringEndDate.value!.day,
        23,
        59,
        59,
      );
    } else if (recurringEndCondition.value == 'Never') {
      maxDate = current.add(const Duration(days: 365 * 2));
    }

    List<String> weekDaysMap = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    int count = 0;

    if (freq == 'daily' ||
        freq == 'monthly' ||
        freq == 'yearly' ||
        freq == 'quarterly') {
      while (count < maxOccurrences) {
        if (maxDate != null && current.isAfter(maxDate)) break;
        dates.add(current);
        count++;

        if (freq == 'daily') {
          current = current.add(Duration(days: interval));
        } else if (freq == 'monthly') {
          current = DateTime(
            current.year,
            current.month + interval,
            current.day,
          );
        } else if (freq == 'yearly') {
          current = DateTime(
            current.year + interval,
            current.month,
            current.day,
          );
        } else if (freq == 'quarterly') {
          current = DateTime(
            current.year,
            current.month + (3 * interval),
            current.day,
          );
        }
      }
    } else if (freq == 'weekly' || freq == 'biweekly') {
      // Logic for weekly/biweekly: iterate by weeks
      int weekInterval = (freq == 'biweekly') ? interval * 2 : interval;

      // We start from the week containing 'current'
      DateTime weekStart = current.subtract(
        Duration(days: current.weekday - 1),
      );

      while (count < maxOccurrences) {
        if (maxDate != null && weekStart.isAfter(maxDate)) break;

        // Check each day in the current active week
        for (int d = 0; d < 7; d++) {
          DateTime day = weekStart.add(Duration(days: d));

          if (day.isBefore(current)) continue;
          if (maxDate != null && day.isAfter(maxDate)) break;
          if (count >= maxOccurrences) break;

          String weekdayName = weekDaysMap[day.weekday - 1];
          if (validDays.contains(weekdayName)) {
            dates.add(day);
            count++;
          }
        }

        weekStart = weekStart.add(Duration(days: 7 * weekInterval));
      }
    }

    return dates;
  }

  String _mapFrequency(String uiValue) {
    switch (uiValue) {
      case 'Days':
        return 'daily';
      case 'Weeks':
        return 'weekly';
      case 'Biweekly':
        return 'biweekly';
      case 'Months':
        return 'monthly';
      case 'Quarterly':
        return 'quarterly';
      default:
        return uiValue.toLowerCase();
    }
  }

  String _mapDay(String shortDay) {
    switch (shortDay) {
      case 'Sun':
        return 'Sunday';
      case 'Mon':
        return 'Monday';
      case 'Tue':
        return 'Tuesday';
      case 'Wed':
        return 'Wednesday';
      case 'Thu':
        return 'Thursday';
      case 'Fri':
        return 'Friday';
      case 'Sat':
        return 'Saturday';
      default:
        return shortDay;
    }
  }

  int _mapDayToInt(String shortDay) {
    switch (shortDay) {
      case 'Mon':
        return 1;
      case 'Tue':
        return 2;
      case 'Wed':
        return 3;
      case 'Thu':
        return 4;
      case 'Fri':
        return 5;
      case 'Sat':
        return 6;
      case 'Sun':
        return 7;
      default:
        return 0;
    }
  }

  void selectCustomer(Map<String, dynamic> customer) {
    selectedCustomerId = customer['id'] ?? '';
    customerController.text = customer['fullName'] ?? customer['name'] ?? '';
    _updateAvailableAddresses(customer);

    if (availableAddresses.isNotEmpty) {
      customerAddressController.text = availableAddresses.first;
    } else {
      customerAddressController.text = '';
    }
    calculateTotals();
  }

  void _updateAvailableAddresses(Map<String, dynamic> customer) {
    final List<String> addresses = [];
    final primaryAddr =
        customer['address'] ?? customer['customerAddress'] ?? '';
    if (primaryAddr.toString().isNotEmpty) {
      addresses.add(primaryAddr.toString());
    }

    if (customer['addresses'] != null && customer['addresses'] is List) {
      for (var addr in customer['addresses']) {
        if (addr.toString().isNotEmpty &&
            !addresses.contains(addr.toString())) {
          addresses.add(addr.toString());
        }
      }
    }

    // Check for 'sites' (often used for property management)
    if (customer['sites'] != null && customer['sites'] is List) {
      for (var site in customer['sites']) {
        String siteAddr = '';
        if (site is String) {
          siteAddr = site;
        } else if (site is Map)
          siteAddr = site['address'] ?? '';

        if (siteAddr.isNotEmpty && !addresses.contains(siteAddr)) {
          addresses.add(siteAddr);
        }
      }
    }

    // Check for 'properties' (Map or List)
    if (customer['properties'] != null) {
      final props = customer['properties'];
      if (props is List) {
        for (var prop in props) {
          if (prop is Map && prop['address'] != null) {
            String addr = prop['address'].toString();
            if (addr.isNotEmpty && !addresses.contains(addr)) {
              addresses.add(addr);
            }
          }
        }
      } else if (props is Map) {
        props.forEach((key, value) {
          if (value is Map && value['address'] != null) {
            String addr = value['address'].toString();
            if (addr.isNotEmpty && !addresses.contains(addr)) {
              addresses.add(addr);
            }
          }
        });
      }
    }

    availableAddresses.assignAll(addresses);
  }

  void selectAddress(String address) {
    customerAddressController.text = address;
    if (selectedCustomerId.isNotEmpty) {
      final customer = allCustomers.firstWhereOrNull(
        (c) => c['id'] == selectedCustomerId,
      );
      if (customer != null && customer['properties'] != null) {
        final props = customer['properties'];
        if (props is List) {
          final matchedProp = props.firstWhereOrNull(
            (p) => p is Map && p['address'] == address,
          );
          if (matchedProp is Map) {
            selectedPropertyId.value = (matchedProp['id'] ?? '').toString();
            return;
          }
        }
      }
    }
    selectedPropertyId.value = '';
  }

  @override
  void onClose() {
    titleController.dispose();
    customerController.dispose();
    customerAddressController.dispose();
    jobIdController.dispose();
    descriptionController.dispose();
    tagsController.dispose();
    dateController.dispose();
    timeController.dispose();
    endTimeController.dispose();
    internalNotesController.dispose();
    customerNotesController.dispose();
    super.onClose();
  }

  void _listenToApprovedHolidays(String tenantId) {
    _holidaySub?.cancel();
    _holidaySub = _db
        .collection('holidayRequests')
        .where('tenantId', isEqualTo: tenantId)
        .where('status', isEqualTo: 'approved')
        .snapshots()
        .listen((snap) {
          approvedHolidays.assignAll(
            snap.docs.map((doc) {
              final data = doc.data();
              return {
                'id': doc.id,
                ...data,
                'startDate': (data['startDate'] as Timestamp?)?.toDate(),
                'endDate': (data['endDate'] as Timestamp?)?.toDate(),
                'employeeId': data['employeeId'],
              };
            }),
          );
        }, onError: (e) => debugPrint("Holiday listener error: $e"));
  }

  bool isEmployeeOnHoliday(String employeeId, DateTime date) {
    final checkDate = DateTime(date.year, date.month, date.day);

    for (var holiday in approvedHolidays) {
      if (holiday['employeeId'] == employeeId) {
        final start = holiday['startDate'] as DateTime?;
        final end = holiday['endDate'] as DateTime?;
        if (start != null && end != null) {
          final sShifted = start.add(const Duration(hours: 12));
          final eShifted = end.add(const Duration(hours: 12));

          final holidayStart = DateTime(
            sShifted.year,
            sShifted.month,
            sShifted.day,
          );
          final holidayEnd = DateTime(
            eShifted.year,
            eShifted.month,
            eShifted.day,
          );

          if (!checkDate.isBefore(holidayStart) &&
              !checkDate.isAfter(holidayEnd)) {
            return true;
          }
        }
      }
    }
    return false;
  }

  bool isEmployeeOverlapping(String empId, DateTime date) {
    if (noDateRequired.value) return false;

    if (!Get.isRegistered<JobsController>()) return false;
    final jobsController = Get.find<JobsController>();

    // In EditJobController, `date` already contains the time from `scheduledAt`
    final newStart = date;
    final newEnd = newStart.add(const Duration(hours: 1));

    return jobsController.allJobs.any((job) {
      // Ignore current job
      if (job.id == jobData.value?.id) return false;

      final status = job.status.toLowerCase();
      if (status == 'completed' ||
          status == 'cancelled' ||
          status == 'declined' ||
          status == 'skipped') {
        return false;
      }

      final isAssigned = (job.assignedEmployees ?? []).contains(empId);
      if (!isAssigned) return false;

      if (job.scheduledAt == null) return false;

      final existingStart = job.scheduledAt!;
      final existingEnd =
          job.endDate ?? existingStart.add(const Duration(hours: 1));

      // If existing job was scheduled at exactly midnight (00:00) and ends at midnight,
      // it was likely saved without a time slot. We shouldn't block.
      if (existingStart.hour == 0 &&
          existingStart.minute == 0 &&
          existingEnd.hour == 0 &&
          existingEnd.minute == 0) {
        return false;
      }

      // Time overlap condition
      return newStart.isBefore(existingEnd) && newEnd.isAfter(existingStart);
    });
  }

  /// Checks if any assigned employee is on holiday on the given date
  bool isDateHoliday(DateTime date) {
    if (assignedEmployees.isEmpty) return false;
    for (String empId in assignedEmployees) {
      if (isEmployeeOnHoliday(empId, date)) return true;
    }
    return false;
  }
}
