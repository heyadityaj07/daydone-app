import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:day_done/configure/api_config.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/AddJobController.dart';
import 'package:day_done/controller/owner/job/jobs_controller.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/model/payment_record.dart';
import 'package:day_done/model/task_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/services/expense_category_service.dart';
import 'package:day_done/services/job_reference_recycle_service.dart';
import 'package:day_done/services/notification_service.dart';
import 'package:day_done/services/payment_identity_service.dart';
import 'package:day_done/services/site_visit_schedule_service.dart';
import 'package:day_done/views/job/bottom_sheet/DeleteJobBottomSheet.dart';
import 'package:day_done/views/job/widget/dialogs/completing_job_progress_dialog.dart';
import 'package:day_done/views/job/widget/dialogs/deleting_progress_dialog.dart';
import 'package:day_done/views/job/widget/dialogs/past_dated_job_dialog.dart';
import 'package:day_done/views/job/widget/dialogs/sending_quote_progress_dialog.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

class JobDetailsController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  FirebaseFirestore get db => _db;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  // ─── Core job data ────────────────────────────────
  final Rxn<HomeJobModel> jobData = Rxn<HomeJobModel>();
  final RxMap<String, dynamic> rawJobData = <String, dynamic>{}.obs;
  final RxBool isLoading = false.obs;
  final RxString jobId = ''.obs;
  final RxString selectedTab = 'Details'.obs;

  // ─── Tenant / customer ────────────────────────────
  final RxMap<String, dynamic> tenantData = <String, dynamic>{}.obs;
  final RxMap<String, dynamic> customerData = <String, dynamic>{}.obs;

  // ─── Tasks ────────────────────────────────────────
  final RxList<Map<String, dynamic>> jobTasks = <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> tempTasks = <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> employees = <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> taskTemplates =
      <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> quoteTemplates =
      <Map<String, dynamic>>[].obs;

  // ─── Photos ───────────────────────────────────────
  final RxList<Map<String, dynamic>> generalPhotos =
      <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> beforePhotos =
      <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> afterPhotos = <Map<String, dynamic>>[].obs;
  final RxBool uploadingPhoto = false.obs;

  // ─── Documents ─────────────────────────────────────
  final RxList<Map<String, dynamic>> documents = <Map<String, dynamic>>[].obs;
  final RxBool uploadingDocument = false.obs;

  // ─── Expenses ────────────────────────────────────
  final RxList<Map<String, dynamic>> expenses = <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> expenseCategories =
      <Map<String, dynamic>>[].obs;
  final ExpenseCategoryService _expenseCategoryService =
      ExpenseCategoryService();

  // ─── Receipts ─────────────────────────────────────
  final RxList<Map<String, dynamic>> receipts = <Map<String, dynamic>>[].obs;
  final RxBool uploadingReceipt = false.obs;
  final RxBool isGeneratingReport = false.obs;

  // ─── UI state ─────────────────────────────────────
  final RxBool showStatusDropdown = false.obs;
  final RxBool isUpdatingStatus = false.obs;
  final RxBool isSending = false.obs;
  final RxBool invoiceSent = false.obs;
  final RxBool quotationSent = false.obs;
  final RxBool isSendingInvoice = false.obs;
  final RxBool isSendingQuote = false.obs;
  final RxBool isDownloadingQuote = false.obs;
  final RxBool sendQuoteToCustomer = false.obs;

  final RxBool noDateRequired = false.obs;
  final RxBool noTimeRequired = false.obs;
  final RxBool isRecurring = false.obs;
  final RxString recurringFrequency = "Weeks".obs;
  final RxInt recurringInterval = 1.obs;
  final RxString recurringEndCondition = "Specific Date".obs;
  final Rx<DateTime?> recurringEndDate = Rx<DateTime?>(null);
  final RxInt recurringOccurrences = 1.obs;
  final RxList<String> recurringDays = <String>[].obs;

  void toggleRecurringDay(String day) {
    if (recurringDays.contains(day)) {
      recurringDays.remove(day);
    } else {
      recurringDays.add(day);
    }
  }

  final RxBool isResendingReceipt = false.obs;
  final RxString resendingReceiptId = ''.obs;

  // New tracking for photo/file operations
  final RxBool isOperationInProgress = false.obs;
  final RxString operationMessage = 'Processing...'.obs;

  // Unsaved changes tracking
  final RxBool hasUnsavedChanges = false.obs;
  final RxBool isSavingChanges = false.obs;
  final Map<String, dynamic> _unsavedFields = {};
  final List<Map<String, dynamic>> _unsavedTasks = [];
  bool _hasUnsavedTasks = false;

  void markUnsavedChange(String field, dynamic value) {
    final job = jobData.value;
    if (job == null) return;

    // Simplistic check to unmark if it returns to original for description
    if (field == 'description' &&
        value.toString().trim() == job.description.trim()) {
      _unsavedFields.remove(field);
    } else {
      _unsavedFields[field] = value;
    }

    hasUnsavedChanges.value = _unsavedFields.isNotEmpty || _hasUnsavedTasks;

    // Apply updates on top of fetched jobData so local edits are not lost when switching tabs
    Map<String, dynamic> extra = {};
    if (field == 'endDate') {
      if (value is DateTime) {
        extra['scheduledEndAt'] = Timestamp.fromDate(value);
        extra['scheduledEndDate'] = DateFormat('yyyy-MM-dd').format(value);
      } else if (value is Timestamp) {
        extra['scheduledEndAt'] = value;
        extra['scheduledEndDate'] = DateFormat(
          'yyyy-MM-dd',
        ).format(value.toDate());
      } else if (value == null) {
        extra['scheduledEndAt'] = null;
        extra['scheduledEndDate'] = null;
      }
    }

    jobData.value = HomeJobModel.fromMap({
      ...jobData.value!.toMap(),
      ...extra,
      field: value,
    });
    jobData.refresh();
  }

  dynamic getUnsavedField(String field) => _unsavedFields[field];

  void clearUnsavedChanges() {
    _unsavedFields.clear();
    _unsavedTasks.clear();
    _hasUnsavedTasks = false;
    hasUnsavedChanges.value = false;
    refreshJobData(); // re-fetch to overwrite any local modified state
  }

  Future<bool> saveUnsavedChanges({
    BuildContext? context,
    bool skipConflictCheck = false,
    bool showSnackbar = true,
  }) async {
    if (_unsavedFields.isEmpty && !_hasUnsavedTasks) return true;

    final currentJob = jobData.value;
    if (currentJob != null) {
      final flexStart = currentJob.flexibleDateStart;
      final flexEnd = currentJob.flexibleDateEnd;
      final scheduledAt = currentJob.scheduledAt;
      final scheduledEnd = currentJob.endDate;

      if (flexStart != null && flexEnd != null) {
        final startDay = DateTime(
          flexStart.year,
          flexStart.month,
          flexStart.day,
        );
        final endDay = DateTime(flexEnd.year, flexEnd.month, flexEnd.day);

        if (scheduledAt != null) {
          final schedDay = DateTime(
            scheduledAt.year,
            scheduledAt.month,
            scheduledAt.day,
          );
          if (schedDay.isBefore(startDay)) {
            AppSnackbar().show(
              title: "Error",
              message:
                  "Please enter a valid date for the scheduled date. It must be between the Earliest and Latest Start Date.",
              type: SnackType.error,
            );
            return false;
          }
        }

        if (scheduledEnd != null) {
          final schedEndDay = DateTime(
            scheduledEnd.year,
            scheduledEnd.month,
            scheduledEnd.day,
          );
          if (schedEndDay.isAfter(endDay)) {
            AppSnackbar().show(
              title: "Error",
              message:
                  "Please enter a valid date for the scheduled date. It must be between the Earliest and Latest Start Date.",
              type: SnackType.error,
            );
            return false;
          }
        }
      }

      // ── Past-dated booking confirmation check ───────────────────────
      if (_unsavedFields.containsKey('scheduledAt') &&
          !_unsavedFields.containsKey('skipConfirmation')) {
        final dynamic rawDate = _unsavedFields['scheduledAt'];
        final DateTime? newDate = rawDate is DateTime
            ? rawDate
            : (rawDate != null ? DateTime.tryParse(rawDate.toString()) : null);
        final bool noDate = _unsavedFields.containsKey('noDateRequired')
            ? _unsavedFields['noDateRequired'] == true
            : currentJob.noDateRequired;
        if (!noDate &&
            newDate != null &&
            isPastScheduledDate(newDate) &&
            hasEligibleBookingConfirmation()) {
          final BuildContext? ctx = context ?? Get.context;
          if (ctx != null) {
            final theme = ThemeConfig(ctx);
            final bool? shouldSkip = await showDialog<bool>(
              context: ctx,
              barrierDismissible: true,
              builder: (c) => PastDatedJobDialog(isDarkMode: theme.isDarkMode),
            );
            if (shouldSkip == null) {
              return false; // User dismissed / cancelled
            }
            _unsavedFields['skipConfirmation'] = shouldSkip;
          }
        }
      }

      // ── Holiday / scheduling conflict check ──────────────────────────
      // Run when the date or assigned employees have been changed
      if (!skipConflictCheck &&
          (_unsavedFields.containsKey('scheduledAt') ||
              _unsavedFields.containsKey('assignedEmployees')) &&
          !currentJob.noDateRequired &&
          currentJob.scheduledAt != null &&
          currentJob.assignedEmployees != null &&
          currentJob.assignedEmployees!.isNotEmpty) {
        final List<Map<String, String>> conflicts = await _checkConflictsForJob(
          currentJob,
        );

        if (conflicts.isNotEmpty) {
          final BuildContext? ctx = context ?? Get.context;
          if (ctx != null) {
            final bool? proceed = await _showSchedulingConflictsDialog(
              ctx,
              conflicts,
            );
            // If user taps "Go Back" (or dismisses), cancel the save
            if (proceed != true) return false;
            // If user taps "Save Anyway", fall through to save normally
          }
        }
      }
    }
    isSavingChanges.value = true;

    try {
      final jobId = jobData.value?.id;
      if (jobId == null) return false;

      final batch = _db.batch();

      if (_unsavedFields.isNotEmpty) {
        final jobRef = _db.collection('jobs').doc(jobId);
        final payload = Map<String, dynamic>.from(_unsavedFields);
        payload['updatedAt'] = FieldValue.serverTimestamp();

        if (payload.containsKey('endDate')) {
          final val = payload['endDate'];
          if (val is DateTime) {
            payload['scheduledEndAt'] = Timestamp.fromDate(val);
            payload['scheduledEndDate'] = DateFormat('yyyy-MM-dd').format(val);
          } else if (val is Timestamp) {
            payload['scheduledEndAt'] = val;
            payload['scheduledEndDate'] = DateFormat(
              'yyyy-MM-dd',
            ).format(val.toDate());
          } else if (val == null) {
            payload['scheduledEndAt'] = null;
            payload['scheduledEndDate'] = null;
          }
        }

        if (payload.containsKey('scheduledAt') &&
            payload['scheduledAt'] == null) {
          payload['scheduledAt'] = null;
          payload['scheduledDate'] = null;
        }

        if (payload.containsKey('sendQuote') && payload['sendQuote'] == null) {
          payload['sendQuote'] = FieldValue.delete();
        }

        // Allow saving job cards without scheduling fields, enforcing scheduling separately.
        // If the job was currently scheduled, but scheduling fields (date or assigned employee)
        // are removed during save, safely revert status to waiting so it cannot remain in an
        // invalid scheduled state.
        final bool isCurrentlyScheduled =
            (currentJob?.status ?? '').toLowerCase() == 'scheduled';
        if (isCurrentlyScheduled && !payload.containsKey('status')) {
          final effectiveNoDate = payload.containsKey('noDateRequired')
              ? payload['noDateRequired'] == true
              : (currentJob?.noDateRequired ?? false);
          final effectiveDate = payload.containsKey('scheduledAt')
              ? payload['scheduledAt']
              : currentJob?.scheduledAt;
          final effectiveEmployees = payload.containsKey('assignedEmployees')
              ? payload['assignedEmployees'] as List?
              : currentJob?.assignedEmployees;

          final bool hasDate = effectiveNoDate || effectiveDate != null;
          final bool hasEmployees =
              effectiveEmployees != null && effectiveEmployees.isNotEmpty;

          if (!hasDate || !hasEmployees) {
            payload['status'] = 'waiting';
            if (jobData.value != null) {
              jobData.value = jobData.value!.copyWith(status: 'waiting');
            }
            if (showSnackbar) {
              AppSnackbar().show(
                title: "Status Updated",
                message:
                    "Job status set to Waiting because scheduling fields were removed.",
                type: SnackType.info,
              );
            }
          }
        }

        batch.update(jobRef, payload);

        // If this is a site visit, also sync notes to linked siteVisits document
        final svId =
            currentJob?.siteVisitId ??
            (currentJob?.origin?['siteVisitId'] as String?);
        if (currentJob?.isSiteVisit == true &&
            svId != null &&
            svId.isNotEmpty) {
          final svDoc = _db.collection('siteVisits').doc(svId);
          final svUpdates = <String, dynamic>{
            'updatedAt': FieldValue.serverTimestamp(),
          };
          if (payload.containsKey('internalNotes')) {
            svUpdates['notes'] = payload['internalNotes'];
            svUpdates['siteVisitNotes'] = payload['internalNotes'];
            svUpdates['internalNotes'] = payload['internalNotes'];
          }
          if (payload.containsKey('customerNotes')) {
            svUpdates['customerNotes'] = payload['customerNotes'];
          }
          batch.update(svDoc, svUpdates);
        }
      }

      if (_hasUnsavedTasks) {
        // Delete all existing tasks for this job from 'tasks' collection (cleaning all identifier variants)
        final Set<String> jobIdsToClean = {jobId};
        final currentJob = jobData.value;
        if (currentJob != null) {
          if (currentJob.jobReference.isNotEmpty) {
            jobIdsToClean.add(currentJob.jobReference);
          }
          if (currentJob.jobid.isNotEmpty) {
            jobIdsToClean.add(currentJob.jobid);
          }
        }

        for (final jId in jobIdsToClean) {
          final existingTasks = await _db
              .collection('tasks')
              .where('jobId', isEqualTo: jId)
              .get();
          for (var doc in existingTasks.docs) {
            batch.delete(doc.reference);
          }
        }

        for (var taskData in _unsavedTasks) {
          final docRef = _db.collection('tasks').doc();
          batch.set(docRef, taskData);
        }

        // Also update the job's tasks list field and sync lineItemGroups
        final jobRef = _db.collection('jobs').doc(jobId);
        final finalTotal = calculateQuoteTotal(_unsavedTasks);

        // Sync lineItemGroups directly without overwriting with categories
        final jobDoc = await jobRef.get();
        final List<dynamic> currentGroups =
            jobData.value?.lineItemGroups ??
            (jobDoc.exists && jobDoc.data()!.containsKey('lineItemGroups')
                ? jobDoc.data()!['lineItemGroups']
                : []);

        batch.update(jobRef, {
          'tasks': _unsavedTasks,
          'employeeTasks': _unsavedTasks,
          'lineItemGroups': currentGroups,
          'totalAmount': finalTotal,
        });
      }

      final bool shouldSendQuoteOnSave = _unsavedFields['sendQuote'] == true;

      await batch.commit();

      _unsavedFields.clear();
      _unsavedTasks.clear();
      _hasUnsavedTasks = false;
      hasUnsavedChanges.value = false;

      // Reset isSavingChanges before triggering quotation so sendQuotation is not blocked
      isSavingChanges.value = false;

      if (shouldSendQuoteOnSave) {
        if (jobData.value != null) {
          jobData.value = jobData.value!.copyWith(sendQuote: false);
          jobData.refresh();
        }
        // Send quotation directly with progress dialog
        await sendQuotation();
      } else if (showSnackbar) {
        AppSnackbar().show(
          title: "Success",
          message: "Changes saved successfully",
          type: SnackType.success,
        );
      }

      final job = jobData.value;
      if (job != null &&
          job.isRecurring &&
          !job.noDateRequired &&
          job.seriesId.isEmpty &&
          job.status.toLowerCase() == 'scheduled') {
        await createRecurringSeriesForJob(job);
      }
      return true;
    } catch (e) {
      if (showSnackbar) {
        AppSnackbar().show(
          title: "Error",
          message: "Failed to save changes: $e",
          type: SnackType.error,
        );
      }
      return false;
    } finally {
      isSavingChanges.value = false;
    }
  }

  // ─── Firestore subscriptions ──────────────────────
  final List<Function()> _unsubs = [];
  int _jobSnapshotVersion = 0;

  String get tenantId => AppPreferences.getTenantId() ?? '';

  // ══════════════════════════════════════════════════
  // LIFECYCLE
  // ══════════════════════════════════════════════════
  @override
  void onClose() {
    _jobSnapshotVersion++;
    for (final u in _unsubs) {
      u();
    }
    super.onClose();
  }

  // ═══════════════════════════════════════════════════════
  // Inline Quote Editor Logic
  // ═══════════════════════════════════════════════════════
  RxBool isSavingTasks = false.obs;

  Future<void> saveLineItems(
    List<JobTask> newTasks, {
    bool showSnackbar = true,
    List<dynamic>? lineItemGroups,
  }) async {
    final jobId = jobData.value?.id;
    if (jobId == null) return;
    isSavingTasks.value = true;
    try {
      final currentJob = jobData.value;
      final filteredTasks = newTasks
          .where((t) => t.name.trim().isNotEmpty)
          .toList();

      final List<Map<String, dynamic>> tasksList = [];
      for (int i = 0; i < filteredTasks.length; i++) {
        var task = filteredTasks[i];
        task.jobId = jobId;
        task.tenantId = tenantId;
        task.order = i;
        final taskData = task.toFirestore();
        tasksList.add(taskData);
      }

      final finalTotal = calculateQuoteTotal(tasksList);

      final existingHasQuote = currentJob?.hasQuote ?? false;
      final existingQuoteMode = currentJob?.quoteMode ?? 'none';
      final hasItems = tasksList.isNotEmpty;
      final newHasQuote = existingHasQuote || hasItems;
      final newQuoteMode = (existingQuoteMode == 'none' && hasItems)
          ? 'send'
          : existingQuoteMode;

      // Update local state ONLY (no Firestore updates)
      jobTasks.assignAll(tasksList);
      tempTasks.clear();
      if (currentJob != null) {
        final updatedGroups = lineItemGroups ?? currentJob.lineItemGroups;

        jobData.value = currentJob.copyWith(
          tasks: tasksList,
          hasQuote: newHasQuote,
          quoteMode: newQuoteMode,
          totalAmount: finalTotal,
          lineItemGroups: updatedGroups,
        );
        jobData.refresh();
      }

      // Mark tasks as unsaved
      _unsavedTasks.clear();
      _unsavedTasks.addAll(tasksList);
      _hasUnsavedTasks = true;
      hasUnsavedChanges.value = true;
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to update line items: $e",
        type: SnackType.error,
      );
    } finally {
      isSavingTasks.value = false;
    }
  }

  List<Map<String, dynamic>> _deduplicateTasks(
    List<Map<String, dynamic>> tasks,
  ) {
    final List<Map<String, dynamic>> result = [];
    final Set<String> seenIds = {};

    for (var task in tasks) {
      final id = (task['id'] ?? '').toString().trim();
      if (id.isNotEmpty && seenIds.contains(id)) {
        continue;
      }

      if (id.isNotEmpty) seenIds.add(id);
      result.add(task);
    }

    return result;
  }

  void _listenToTaskTemplates(String tid) {
    if (tid.isEmpty) return;
    final sub = _db
        .collection('taskTemplates')
        .where('tenantId', isEqualTo: tid)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen((snap) {
          taskTemplates.assignAll(
            snap.docs.map((d) => {'id': d.id, ...d.data()}).toList(),
          );
        });
    _unsubs.add(sub.cancel);
  }

  void ensureTaskTemplatesListening() {
    final tid = tenantId.isNotEmpty ? tenantId : (AppPreferences.getTenantId() ?? '');
    if (taskTemplates.isEmpty && tid.isNotEmpty) {
      _listenToTaskTemplates(tid);
    }
  }

  void _listenToQuoteTemplates(String tid) {
    if (tid.isEmpty) return;
    try {
      final sub = _db
          .collection('quoteTemplates')
          .where('tenantId', isEqualTo: tid)
          .snapshots()
          .listen((snap) {
            quoteTemplates.assignAll(
              snap.docs.map((d) => {'id': d.id, ...d.data()}).toList(),
            );
          }, onError: (e) {
            debugPrint('Error listening to quoteTemplates: $e');
          });
      _unsubs.add(sub.cancel);
    } catch (e) {
      debugPrint('Error setting up quoteTemplates listener: $e');
    }
  }

  void ensureQuoteTemplatesListening() {
    final tid = tenantId.isNotEmpty ? tenantId : (AppPreferences.getTenantId() ?? '');
    if (quoteTemplates.isEmpty && tid.isNotEmpty) {
      _listenToQuoteTemplates(tid);
    }
  }

  Future<void> loadExpenseCategories() async {
    final tid = tenantId;
    if (tid.isEmpty) return;
    try {
      final cats = await _expenseCategoryService.listCategories(
        tid,
        includeArchived: true,
      );
      expenseCategories.value = cats;
    } catch (e) {
      debugPrint('Error loading expense categories: $e');
    }
  }

  Future<void> fetchJobDetails(String id) async {
    isLoading.value = true;
    jobId.value = id;
    jobData.value =
        null; // Clear old data to prevent flash of previous job details

    // Cancel old subscriptions
    for (final u in _unsubs) {
      u();
    }
    _unsubs.clear();

    try {
      // Load Categories first or in parallel
      loadExpenseCategories();
      _listenToTaskTemplates(tenantId);
      _listenToQuoteTemplates(tenantId);

      // Check if doc(id) exists directly or if we need to resolve by jobReference/jobid
      String targetDocId = id;
      final directDoc = await _db.collection('jobs').doc(id).get();
      if (!directDoc.exists) {
        final tid = tenantId.isNotEmpty
            ? tenantId
            : (AppPreferences.getTenantId() ?? '');
        final querySnap = await _db
            .collection('jobs')
            .where('tenantId', isEqualTo: tid)
            .get();

        for (var doc in querySnap.docs) {
          final data = doc.data();
          final ref = (data['jobReference'] ?? '').toString().trim();
          final jid = (data['jobid'] ?? '').toString().trim();
          final title = (data['title'] ?? '').toString().trim();
          if (doc.id == id || ref == id || jid == id || title == id) {
            targetDocId = doc.id;
            break;
          }
        }
      }

      jobId.value = targetDocId;

      // Main job listener
      final jobSub = _db.collection('jobs').doc(targetDocId).snapshots().listen((
        doc,
      ) async {
        final snapshotVersion = ++_jobSnapshotVersion;
        if (doc.exists) {
          try {
            var job = HomeJobModel.fromFirestore(doc);
            try {
              job = await loadSiteVisitScheduleIfMissing(_db, job);
            } catch (e) {
              debugPrint(
                'Error loading site visit schedule for job ${job.id}: $e',
              );
            }
            if (snapshotVersion != _jobSnapshotVersion) return;
            rawJobData.value = doc.data() as Map<String, dynamic>;

            if (hasUnsavedChanges.value) {
              // Apply updates on top of fetched jobData so local edits are not overwritten
              final mappedUpdates = Map<String, dynamic>.from(_unsavedFields);
              if (mappedUpdates.containsKey('endDate')) {
                final val = mappedUpdates['endDate'];
                if (val is DateTime) {
                  mappedUpdates['scheduledEndAt'] = Timestamp.fromDate(val);
                  mappedUpdates['scheduledEndDate'] = DateFormat(
                    'yyyy-MM-dd',
                  ).format(val);
                } else if (val is Timestamp) {
                  mappedUpdates['scheduledEndAt'] = val;
                  mappedUpdates['scheduledEndDate'] = DateFormat(
                    'yyyy-MM-dd',
                  ).format(val.toDate());
                } else if (val == null) {
                  mappedUpdates['scheduledEndAt'] = null;
                  mappedUpdates['scheduledEndDate'] = null;
                }
              }
              try {
                jobData.value = HomeJobModel.fromMap({
                  ...job.toMap(),
                  ...mappedUpdates,
                });
              } catch (e, stack) {
                debugPrint("Error parsing job in snapshot: $e\n$stack");
                Get.snackbar('Error', 'Failed to load job data: $e');
              }
            } else {
              jobData.value = job;
            }

            // Sync jobTasks from job.effectiveTasks if available (Matches React web app)
            if (!_hasUnsavedTasks) {
              final rawEffective = job.effectiveTasks;
              if (rawEffective.isNotEmpty &&
                  rawEffective.any((t) => t is Map)) {
                final embeddedMaps = rawEffective
                    .whereType<Map>()
                    .map((m) => Map<String, dynamic>.from(m))
                    .where(
                      (t) => (t['name'] ?? '').toString().trim().isNotEmpty,
                    )
                    .toList();
                if (embeddedMaps.isNotEmpty) {
                  embeddedMaps.sort(
                    (a, b) => (a['order'] as int? ?? 0).compareTo(
                      b['order'] as int? ?? 0,
                    ),
                  );
                  jobTasks.value = _deduplicateTasks(embeddedMaps);
                }
              }
            }

            isLoading.value = false;
            _loadRelated();
          } catch (e) {
            debugPrint("Error parsing job details: $e");
            isLoading.value = false;
            AppSnackbar().show(
              title: 'Error',
              message: 'Failed to parse job data',
              type: SnackType.error,
            );
          }
        } else {
          rawJobData.clear();
          jobData.value = null;
          isLoading.value = false;
        }
      });
      _unsubs.add(jobSub.cancel);

      // Tasks listener
      final taskSub = _db
          .collection('tasks')
          .where('jobId', isEqualTo: targetDocId)
          .snapshots()
          .listen((snap) {
            if (_hasUnsavedTasks)
              return; // Skip updating from DB if we have unsaved local tasks

            // If the job document already has embedded tasks (employeeTasks or tasks),
            // those are the source of truth (matching React web app).
            final currentJob = jobData.value;
            final hasEmbeddedTasks =
                currentJob != null &&
                currentJob.effectiveTasks.isNotEmpty &&
                currentJob.effectiveTasks.any((t) => t is Map);
            if (hasEmbeddedTasks && jobTasks.isNotEmpty) {
              return;
            }

            final rawTasks = snap.docs
                .map((d) => {'id': d.id, ...d.data()})
                .toList();
            rawTasks.sort(
              (a, b) =>
                  (a['order'] as int? ?? 0).compareTo(b['order'] as int? ?? 0),
            );
            final cleanTasks = rawTasks
                .where((t) => (t['name'] ?? '').toString().trim().isNotEmpty)
                .toList();
            jobTasks.value = _deduplicateTasks(cleanTasks);
          });
      _unsubs.add(taskSub.cancel);

      // General photos listener
      final gSub = _db
          .collection('jobs')
          .doc(targetDocId)
          .collection('generalPhotos')
          .orderBy('uploadedAt', descending: true)
          .snapshots()
          .listen((snap) {
            generalPhotos.value = snap.docs
                .map((d) => {'id': d.id, ...d.data()})
                .toList();
          });
      _unsubs.add(gSub.cancel);

      // Documents listener
      final docSub = _db
          .collection('jobs')
          .doc(targetDocId)
          .collection('documents')
          .orderBy('uploadedAt', descending: true)
          .snapshots()
          .listen((snap) {
            documents.value = snap.docs
                .map((d) => {'id': d.id, ...d.data()})
                .toList();
          });
      _unsubs.add(docSub.cancel);

      // Expenses listener
      final expSub = _db
          .collection('expenses')
          .where('tenantId', isEqualTo: tenantId)
          .where('jobId', isEqualTo: targetDocId)
          .snapshots()
          .listen((snap) {
            final list = snap.docs
                .map((d) => {'id': d.id, ...d.data()})
                .where((e) => e['status'] != 'archived')
                .toList();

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

            expenses.value = list;
          });
      _unsubs.add(expSub.cancel);

      // Before photos listener
      final bSub = _db
          .collection('jobs')
          .doc(targetDocId)
          .collection('beforePhotos')
          .orderBy('uploadedAt', descending: true)
          .snapshots()
          .listen((snap) {
            beforePhotos.value = snap.docs
                .map((d) => {'id': d.id, ...d.data()})
                .toList();
          });
      _unsubs.add(bSub.cancel);

      // After photos listener
      final aSub = _db
          .collection('jobs')
          .doc(targetDocId)
          .collection('afterPhotos')
          .orderBy('uploadedAt', descending: true)
          .snapshots()
          .listen((snap) {
            afterPhotos.value = snap.docs
                .map((d) => {'id': d.id, ...d.data()})
                .toList();
          });
      _unsubs.add(aSub.cancel);

      // Receipts listener
      final rSub = _db
          .collection('jobs')
          .doc(id)
          .collection('receipts')
          .orderBy('uploadedAt', descending: true)
          .snapshots()
          .listen((snap) {
            receipts.value = snap.docs
                .map((d) => {'id': d.id, ...d.data()})
                .toList();
          });
      _unsubs.add(rSub.cancel);
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to load job: $e',
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Forces a one-time fresh fetch from Firestore to ensure data consistency
  /// before critical operations (like opening the payment dialog).
  Future<void> refreshJobData() async {
    if (jobId.isEmpty) return;
    try {
      final doc = await _db.collection('jobs').doc(jobId.value).get();
      if (doc.exists) {
        final job = HomeJobModel.fromFirestore(doc);
        jobData.value = job;
        if (!_hasUnsavedTasks) {
          final rawEffective = job.effectiveTasks;
          if (rawEffective.isNotEmpty && rawEffective.any((t) => t is Map)) {
            final embeddedMaps = rawEffective
                .whereType<Map>()
                .map((m) => Map<String, dynamic>.from(m))
                .where((t) => (t['name'] ?? '').toString().trim().isNotEmpty)
                .toList();
            if (embeddedMaps.isNotEmpty) {
              embeddedMaps.sort(
                (a, b) => (a['order'] as int? ?? 0).compareTo(
                  b['order'] as int? ?? 0,
                ),
              );
              jobTasks.value = _deduplicateTasks(embeddedMaps);
            }
          }
        }
        _loadRelated();
      }
    } catch (e) {
      debugPrint("Error refreshing job data: $e");
    }
  }

  // ── Recurring Series Jobs ────────────────────────────────────────────────────
  final RxList<HomeJobModel> recurringSeriesJobs = <HomeJobModel>[].obs;
  final RxBool recurringJobsLoading = false.obs;

  void _loadRelated() {
    final job = jobData.value;
    if (job == null) return;
    _fetchTenant();
    _fetchCustomer(job.customerId);
    _fetchEmployees();
    if (isRecurringInstance) {
      fetchRecurringSeries();
    }
  }

  Future<void> fetchRecurringSeries() async {
    final job = jobData.value;
    if (job == null || job.seriesId.isEmpty) return;
    recurringJobsLoading.value = true;
    try {
      final snap = await _db
          .collection('jobs')
          .where('recurringJobId', isEqualTo: job.seriesId)
          .get();
      final jobs = snap.docs.map((d) => HomeJobModel.fromFirestore(d)).toList();

      // Sort client-side to avoid needing a composite index in Firestore
      jobs.sort((a, b) {
        final dateA = a.scheduledAt ?? a.createdAt ?? DateTime(2000);
        final dateB = b.scheduledAt ?? b.createdAt ?? DateTime(2000);
        return dateA.compareTo(dateB);
      });

      recurringSeriesJobs.assignAll(jobs);
    } catch (e) {
      debugPrint('fetchRecurringSeries error: $e');
    } finally {
      recurringJobsLoading.value = false;
    }
  }

  Future<void> _fetchTenant() async {
    final tid =
        (tenantId.isNotEmpty ? tenantId : (jobData.value?.tenantId ?? ''))
            .trim();
    if (tid.isEmpty) return;
    try {
      final doc = await _db.collection('tenants').doc(tid).get();
      if (doc.exists) tenantData.value = doc.data()!;
    } catch (_) {}
  }

  Future<void> _fetchCustomer(String customerId) async {
    if (customerId.isEmpty) return;
    try {
      final doc = await _db.collection('customers').doc(customerId).get();
      if (doc.exists) {
        customerData.value = {'id': doc.id, ...doc.data()!};
      }
    } catch (e) {
      debugPrint('Error fetching customer: $e');
    }
  }

  List<String> getAvailableCustomerAddresses() {
    final List<String> addresses = [];
    final currentAddr = jobData.value?.customerAddress ?? '';
    if (currentAddr.isNotEmpty) {
      addresses.add(currentAddr);
    }

    final cust = customerData;
    if (cust.isNotEmpty) {
      final primaryAddr =
          (cust['address'] ??
                  cust['customerAddress'] ??
                  cust['propertyAddress'] ??
                  '')
              .toString();
      if (primaryAddr.isNotEmpty && !addresses.contains(primaryAddr)) {
        addresses.add(primaryAddr);
      }

      if (cust['properties'] != null) {
        final props = cust['properties'];
        if (props is List) {
          for (var p in props) {
            String pAddr = '';
            if (p is Map) {
              pAddr = (p['address'] ?? p['fullAddress'] ?? p['name'] ?? '')
                  .toString();
            } else if (p is String) {
              pAddr = p;
            }
            if (pAddr.isNotEmpty && !addresses.contains(pAddr)) {
              addresses.add(pAddr);
            }
          }
        } else if (props is Map) {
          props.forEach((key, value) {
            if (value is Map) {
              String pAddr = (value['address'] ?? value['fullAddress'] ?? '')
                  .toString();
              if (pAddr.isNotEmpty && !addresses.contains(pAddr)) {
                addresses.add(pAddr);
              }
            }
          });
        }
      }

      if (cust['addresses'] != null && cust['addresses'] is List) {
        for (var a in cust['addresses']) {
          final aStr = a.toString();
          if (aStr.isNotEmpty && !addresses.contains(aStr)) {
            addresses.add(aStr);
          }
        }
      }

      if (cust['sites'] != null && cust['sites'] is List) {
        for (var site in cust['sites']) {
          final sStr = site is Map
              ? (site['address'] ?? '').toString()
              : site.toString();
          if (sStr.isNotEmpty && !addresses.contains(sStr)) {
            addresses.add(sStr);
          }
        }
      }
    }

    return addresses;
  }

  Future<void> _fetchEmployees() async {
    if (tenantId.isEmpty) return;
    try {
      final snap = await _db
          .collection('users')
          .where('tenantId', isEqualTo: tenantId)
          .get();
      employees.value = snap.docs
          .map((d) => {...d.data(), 'id': d.id})
          .toList();
    } catch (_) {}
  }

  // ══════════════════════════════════════════════════
  // COMPUTED HELPERS
  // ══════════════════════════════════════════════════

  bool get isJobFullyPaidAndCompleted {
    final job = jobData.value;
    if (job == null) return false;
    return job.status.toLowerCase() == 'completed' &&
        job.paymentStatus.toLowerCase() == 'paid';
  }

  bool get isJobLocked => isJobFullyPaidAndCompleted;

  bool get isJobCompleted {
    final job = jobData.value;
    if (job == null) return false;
    return job.status.toLowerCase() == 'completed';
  }

  bool isPastScheduledDate(DateTime? scheduledAt) {
    if (scheduledAt == null) return false;
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);
    final jobDate = DateTime(
      scheduledAt.year,
      scheduledAt.month,
      scheduledAt.day,
    );
    return jobDate.isBefore(todayStart);
  }

  bool hasEligibleBookingConfirmation({
    Map<String, dynamic>? tenant,
    Map<String, dynamic>? customer,
  }) {
    final t = tenant ?? tenantData;
    final c = customer ?? customerData;

    final autoSettings = t['automationSettings'] as Map? ?? {};
    final bookingConf = autoSettings['bookingConfirmation'] as Map? ?? {};

    // Preferences enabled check matching web
    final bool isEnabled = bookingConf.containsKey('enabled')
        ? bookingConf['enabled'] == true
        : true;
    if (!isEnabled) return false;

    final bool emailPref = bookingConf.containsKey('email')
        ? bookingConf['email'] == true
        : true;
    final bool smsPref = bookingConf['sms'] == true;

    final String customerEmail = (c['email'] ?? '').toString().trim();
    final String customerPhone =
        (c['phone'] ?? c['phoneNumber'] ?? c['mobile'] ?? c['telephone'] ?? '')
            .toString()
            .trim();

    final int credits = int.tryParse(t['credits']?.toString() ?? '0') ?? 0;

    final bool emailEligible = emailPref && customerEmail.isNotEmpty;
    final bool smsEligible =
        smsPref && customerPhone.isNotEmpty && credits >= 1;

    return emailEligible || smsEligible;
  }

  bool get isRecurringInstance {
    final job = jobData.value;
    if (job == null) return false;
    return job.isRecurring && job.seriesId.isNotEmpty;
  }

  bool get isLegacyDraft {
    final job = jobData.value;
    if (job == null) return false;
    return job.status.toLowerCase() == 'draft';
  }

  bool get vatRefreshAvailable {
    if (jobData.value?.status != 'created') return false;
    if (tenantData.isEmpty) return false;
    final tenantSettings = tenantData['vatSettings'] as Map? ?? {};

    final tenantEnabled = tenantSettings['enabled'] == true;
    final tenantRate =
        (tenantSettings['defaultRate'] as num?)?.toDouble() ?? 0.0;
    final tenantInc = tenantSettings['pricesIncludeVAT'] == true;

    final currentSnapshot = jobData.value?.vatSnapshot ?? {};
    final currentEnabled = currentSnapshot['enabled'] == true;
    final currentRate =
        (currentSnapshot['defaultRate'] as num?)?.toDouble() ?? 0.0;
    final currentInc = currentSnapshot['pricesIncludeVAT'] == true;

    return tenantEnabled != currentEnabled ||
        tenantRate != currentRate ||
        tenantInc != currentInc;
  }

  void handleUseLatestVatSettings() {
    if (tenantData.isEmpty) return;
    final tenantSettings = tenantData['vatSettings'] as Map? ?? {};

    final tenantEnabled = tenantSettings['enabled'] == true;
    final tenantRate =
        (tenantSettings['defaultRate'] as num?)?.toDouble() ?? 0.0;
    final tenantInc = tenantSettings['pricesIncludeVAT'] == true;

    final newSnapshot = {
      'enabled': tenantEnabled,
      'defaultRate': tenantRate,
      'pricesIncludeVAT': tenantInc,
    };

    jobData.value = jobData.value?.copyWith(
      vatEnabled: tenantEnabled,
      vatRate: tenantRate,
      pricesIncludeVAT: tenantInc,
      vatSnapshot: newSnapshot,
    );
    markUnsavedChange('vatSnapshot', newSnapshot);
    markUnsavedChange('vatEnabled', tenantEnabled);
    markUnsavedChange('vatRate', tenantRate);
    markUnsavedChange('pricesIncludeVAT', tenantInc);
    jobData.refresh();
  }

  final RxBool isConverting = false.obs;

  Future<void> convertLegacyDraft() async {
    final job = jobData.value;
    if (job == null) return;

    try {
      isConverting.value = true;
      await _db.collection('jobs').doc(job.id).update({'status': 'created'});
      // Update local state to reflect change immediately
      jobData.value = job.copyWith(status: 'created');
    } catch (e) {
      Get.snackbar('Error', 'Failed to convert draft: $e');
    } finally {
      isConverting.value = false;
    }
  }

  double get totalAmount {
    final job = jobData.value;
    if (job == null) return 0.0;
    return job.calculateQuoteTotal(activeQuoteTasks);
  }

  List<Map<String, dynamic>> get activeQuoteTasks {
    final source = tempTasks.isNotEmpty ? tempTasks : jobTasks;
    return source
        .where(
          (task) =>
              task['status'] != 'deleted' &&
              (task['name'] ?? '').toString().trim().isNotEmpty,
        )
        .map((task) => Map<String, dynamic>.from(task))
        .toList();
  }

  double get amountPaid {
    final records = jobData.value?.paymentRecords ?? [];
    return records
        .where((r) => r['status'] == 'verified' || r['status'] == 'succeeded')
        .fold(0.0, (s, r) => s + (r['amount'] as num? ?? 0).toDouble());
  }

  double get remainingAmount =>
      (totalAmount - amountPaid).clamp(0, double.infinity);

  List<Map<String, dynamic>> get pendingPayments {
    return (jobData.value?.paymentRecords ?? [])
        .where((r) => r['status'] == 'pending_verification')
        .map((r) => Map<String, dynamic>.from(r))
        .toList();
  }

  List<String> get jobAssignedEmployeeIds {
    final Set<String> assignedIds = {};

    final topLevel = jobData.value?.assignedEmployees;
    if (topLevel != null && topLevel.isNotEmpty) {
      assignedIds.addAll(topLevel.map((e) => e.toString()));
    }

    final tasks = jobData.value?.tasks ?? [];
    for (var t in tasks) {
      if (t is Map && t['assignedEmployees'] is List) {
        for (var id in t['assignedEmployees']) {
          assignedIds.add(id.toString());
        }
      }
    }

    return assignedIds.toList();
  }

  List<Map<String, dynamic>> get jobAssignableEmployees {
    final ids = jobAssignedEmployeeIds;
    if (ids.isEmpty) return [];

    final idSet = ids.map((e) => e.toString()).toSet();
    return employees
        .where((e) => idSet.contains((e['id'] ?? '').toString()))
        .toList();
  }

  List<String> get assignedEmployeeNames {
    final assignedIds = jobAssignedEmployeeIds;
    if (assignedIds.isEmpty) return [];

    return assignedIds
        .map((id) {
          final emp = employees.firstWhereOrNull(
            (e) => (e['id'] ?? '').toString() == id,
          );
          return (emp?['fullName'] ?? emp?['name'] ?? 'Unknown').toString();
        })
        .where((n) => n != 'Unknown')
        .toList();
  }

  String getPaymentTermLabel(String value) {
    if (value == 'total' ||
        value == 'due_on_completion' ||
        value == 'on_completion') {
      return 'Due on Completion';
    }
    if (value == 'deposit_10') {
      return '10% Advance / 90% on Completion';
    }
    if (value == 'deposit_50') {
      return '50% Advance / 50% on Completion';
    }
    if (value.startsWith('deposit_')) {
      final valStr = value.replaceAll('deposit_', '');
      final pct = int.tryParse(valStr) ?? 0;
      if (pct > 0 && pct < 100) {
        return '$pct% Advance / ${100 - pct}% on Completion';
      }
    }
    return 'Due on Completion';
  }

  String getPaymentMethodLabel(String method) {
    switch (method) {
      case 'cash':
      case 'Cash':
        return 'Cash';
      case 'bank_transfer':
      case 'Bank Transfer':
        return 'Bank Transfer';
      case 'card_payment':
      case 'online_payment':
      case 'Online Payment':
        return 'Online Payment';
      case 'manual':
      case 'Manual':
        return 'Manual Payment';
      default:
        return method;
    }
  }

  Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'scheduled':
        return Colors.blue;
      case 'in_progress':
        return Colors.orange;
      case 'pending':
      case 'waiting':
        return Colors.yellow.shade700;
      // case 'confirmed':
      //   return Colors.teal;
      case 'cancelled':
      case 'skipped':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  Color getPaymentStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'paid':
      case 'verified':
      case 'succeeded':
        return Colors.green;
      case 'partial':
        return Colors.orange;
      case 'pending':
      case 'pending_verification':
        return Colors.amber;
      case 'rejected':
      case 'overdue':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String getStatusLabel(String raw) {
    return raw
        .replaceAll('_', ' ')
        .split(' ')
        .map((w) {
          if (w.isEmpty) return w;
          return w[0].toUpperCase() + w.substring(1);
        })
        .join(' ');
  }

  // ══════════════════════════════════════════════════
  // VAT CALCULATIONS
  // ══════════════════════════════════════════════════

  Map<String, dynamic> getJobVatMeta() {
    final job = jobData.value;
    final tenant = tenantData;
    final snapshot = job?.vatSnapshot ?? {};
    final raw = rawJobData;

    final tenantSettings = tenant['vatSettings'] as Map? ?? {};
    final bool tenantVatEnabled =
        tenantSettings['enabled'] == true ||
        tenantSettings['isVatRegistered'] == true ||
        tenant['isVatRegistered'] == true;

    bool vatEnabled;
    if (raw.containsKey('vatEnabled')) {
      // Explicitly set on the job document (true or false)
      vatEnabled = raw['vatEnabled'] == true || raw['vatEnabled'] == 'true';
    } else if (snapshot.containsKey('enabled')) {
      vatEnabled = snapshot['enabled'] == true || snapshot['enabled'] == 'true';
    } else {
      vatEnabled = tenantVatEnabled;
    }

    bool pricesIncludeVAT;
    if (raw.containsKey('pricesIncludeVAT')) {
      pricesIncludeVAT =
          raw['pricesIncludeVAT'] == true || raw['pricesIncludeVAT'] == 'true';
    } else if (snapshot.containsKey('pricesIncludeVAT')) {
      pricesIncludeVAT =
          snapshot['pricesIncludeVAT'] == true ||
          snapshot['pricesIncludeVAT'] == 'true';
    } else {
      pricesIncludeVAT = tenantSettings['pricesIncludeVAT'] == true;
    }

    double defaultRate;
    if (raw.containsKey('vatRate')) {
      defaultRate = _asDouble(raw['vatRate']);
    } else if (snapshot.containsKey('defaultRate')) {
      defaultRate = _asDouble(snapshot['defaultRate']);
    } else {
      defaultRate = _asDouble(
        tenantSettings['defaultRate'] ?? tenantSettings['defaultVatRate'],
      );
    }

    return {
      'vatEnabled': vatEnabled,
      'pricesIncludeVAT': pricesIncludeVAT,
      'defaultRate': defaultRate,
      'vatNumber':
          snapshot['vatNumber'] ?? tenant['vatSettings']?['vatNumber'] ?? "",
    };
  }

  double calculateQuoteTotal(List<Map<String, dynamic>> tasks) {
    return jobData.value?.calculateQuoteTotal(tasks) ??
        jobData.value?.totalAmount ??
        0.0;
  }

  double _asDouble(dynamic value, {double fallback = 0.0}) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? fallback;
    return fallback;
  }

  Map<String, double> calculateVAT(
    double amount,
    double vatRate,
    bool pricesIncludeVAT,
  ) {
    if (pricesIncludeVAT) {
      double netAmount = amount / (1 + vatRate / 100);
      double vatAmount = amount - netAmount;
      return {'net': netAmount, 'vat': vatAmount, 'gross': amount};
    } else {
      double vatAmount = amount * (vatRate / 100);
      double grossAmount = amount + vatAmount;
      return {'net': amount, 'vat': vatAmount, 'gross': grossAmount};
    }
  }

  Map<String, dynamic>? calculateJobVATBreakdown({
    List<Map<String, dynamic>>? tasks,
  }) {
    final vatMeta = getJobVatMeta();
    final activeTasks = (tasks ?? activeQuoteTasks)
        .where(
          (task) =>
              task['status'] != 'deleted' &&
              (task['name'] ?? '').toString().trim().isNotEmpty,
        )
        .toList();
    if (vatMeta['vatEnabled'] != true || activeTasks.isEmpty) return null;

    final pricesIncludeVAT = vatMeta['pricesIncludeVAT'] == true;
    final defaultRate = (vatMeta['defaultRate'] as num? ?? 0).toDouble();
    final customerIsVatExempt =
        customerData['vatExempt'] == true ||
        rawJobData['customerVatExempt'] == true;

    double rawNet = 0, rawVat = 0;
    final Set<double> rateSet = {};

    for (var task in activeTasks) {
      final price = (task['price'] is String)
          ? (double.tryParse(task['price']) ?? 0.0)
          : (task['price'] as num? ?? 0).toDouble();
      final quantity = _asDouble(task['quantity'], fallback: 1.0);
      final lineTotal = price * quantity;

      final rawVatRate = task['vatRate'] ?? task['vat'] ?? task['vat_rate'];
      final hasExplicitVatRate =
          rawVatRate != null &&
          !(rawVatRate is String && rawVatRate.trim().isEmpty);
      final double rate = customerIsVatExempt
          ? 0.0
          : hasExplicitVatRate
          ? _asDouble(rawVatRate)
          : defaultRate;
      rateSet.add(rate);

      final calc = rate > 0
          ? calculateVAT(lineTotal, rate, pricesIncludeVAT)
          : {'net': lineTotal, 'vat': 0.0, 'gross': lineTotal};
      rawNet += calc['net']!;
      rawVat += calc['vat']!;
    }

    String rateLabel = "";
    if (rateSet.length == 1) {
      rateLabel = "${rateSet.first}%";
    } else if (rateSet.length > 1) {
      rateLabel = "Mixed";
    }

    final double discountValue = jobData.value?.discountValue ?? 0.0;
    final String discountType = jobData.value?.discountType ?? 'percent';

    double discountAmount = 0.0;
    if (discountValue > 0) {
      if (discountType == 'percent' || discountType == 'percentage') {
        discountAmount = rawNet * (discountValue / 100);
      } else {
        discountAmount = discountValue;
      }
    }

    double discountedNet = (rawNet - discountAmount).clamp(
      0.0,
      double.infinity,
    );
    double discountedVat = rawNet > 0 ? (rawVat / rawNet) * discountedNet : 0.0;
    double finalGross = discountedNet + discountedVat;

    return {
      'rawNet': rawNet,
      'discountAmount': discountAmount,
      'net': discountedNet,
      'vat': discountedVat,
      'gross': finalGross,
      'rateLabel': rateLabel,
    };
  }

  Future<void> updatePaymentSettings({
    required String paymentTerms,
    required List<String> allowedPaymentMethods,
  }) async {
    final job = jobData.value;
    if (job == null) return;

    try {
      isLoading.value = true;
      await _db.collection('jobs').doc(job.id).update({
        'paymentTerms': paymentTerms,
        'allowedPaymentMethods': allowedPaymentMethods,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      jobData.value = job.copyWith(
        paymentTerms: paymentTerms,
        allowedPaymentMethods: allowedPaymentMethods,
      );

      AppSnackbar().show(
        title: "Success",
        message: "Payment settings updated successfully.",
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to update payment settings: $e",
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void updateOverallDiscount(String? type, double? value) {
    if (type != null) {
      markUnsavedChange('discountType', type);
    }
    if (value != null) {
      markUnsavedChange('discountValue', value);
    }
  }

  // ══════════════════════════════════════════════════
  // JOB ACTIONS
  // ══════════════════════════════════════════════════

  Future<void> enableQuoteMode() async {
    final job = jobData.value;
    if (job == null) return;

    try {
      isLoading.value = true;
      await _db.collection('jobs').doc(job.id).update({
        'quoteMode': 'send',
        'hasQuote': true,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Update local state
      jobData.value = job.copyWith(quoteMode: 'send', hasQuote: true);
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to create quote: $e",
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Future<void> updateJobFields(Map<String, dynamic> updates) async {
  //   final job = jobData.value;
  //   if (job == null) return;

  //   _unsavedFields.addAll(updates);
  //   hasUnsavedChanges.value = true;

  //   // Apply updates on top of local jobData so the UI refreshes
  //   final mappedUpdates = Map<String, dynamic>.from(updates);
  //   if (mappedUpdates.containsKey('endDate')) {
  //     final val = mappedUpdates['endDate'];
  //     if (val is DateTime) {
  //       mappedUpdates['scheduledEndAt'] = Timestamp.fromDate(val);
  //       mappedUpdates['scheduledEndDate'] = DateFormat('yyyy-MM-dd').format(val);
  //     } else if (val is Timestamp) {
  //       mappedUpdates['scheduledEndAt'] = val;
  //       mappedUpdates['scheduledEndDate'] = DateFormat('yyyy-MM-dd').format(val.toDate());
  //     } else if (val == null) {
  //       mappedUpdates['scheduledEndAt'] = null;
  //       mappedUpdates['scheduledEndDate'] = null;
  //     }
  //   }

  //   try {
  //     jobData.value = HomeJobModel.fromMap({
  //       ...jobData.value!.toMap(),
  //       ...mappedUpdates,
  //     });
  //     jobData.refresh();
  //   } catch (e, stacktrace) {
  //     Get.snackbar('Error', 'Update UI Error: $e', duration: const Duration(seconds: 10));
  //     debugPrint("Error in updateJobFields fromMap: $e");
  //     debugPrint(stacktrace);
  //   }
  // }

  Future<void> updateJobFields(Map<String, dynamic> updates) async {
    final job = jobData.value;
    if (job == null) return;

    // Normalize DateTime -> Timestamp for fields the model expects as Timestamp
    final normalized = Map<String, dynamic>.from(updates);

    if (normalized.containsKey('endDate')) {
      final val = normalized['endDate'];
      if (val is DateTime) {
        normalized['scheduledEndAt'] = Timestamp.fromDate(val);
        normalized['scheduledEndDate'] = DateFormat('yyyy-MM-dd').format(val);
      } else if (val is Timestamp) {
        normalized['scheduledEndAt'] = val;
        normalized['scheduledEndDate'] = DateFormat(
          'yyyy-MM-dd',
        ).format(val.toDate());
      } else if (val == null) {
        normalized['scheduledEndAt'] = null;
        normalized['scheduledEndDate'] = null;
      }
    }

    for (final key in ['flexibleDateStart', 'flexibleDateEnd']) {
      if (normalized.containsKey(key) && normalized[key] is DateTime) {
        normalized[key] = Timestamp.fromDate(normalized[key] as DateTime);
      }
    }

    _unsavedFields.addAll(normalized);
    hasUnsavedChanges.value = true;

    try {
      // Re-apply ALL accumulated unsaved edits (not just this call's updates)
      // so earlier local edits (e.g. flexibleDateStart) aren't lost when a
      // later, unrelated field update triggers a rebuild.
      jobData.value = HomeJobModel.fromMap({
        ...jobData.value!.toMap(),
        ..._unsavedFields,
      });
      jobData.refresh();
    } catch (e, stacktrace) {
      Get.snackbar(
        'Error',
        'Update UI Error: $e',
        duration: const Duration(seconds: 10),
      );
      debugPrint("Error in updateJobFields fromMap: $e");
      debugPrint(stacktrace.toString());
    }
  }

  void clearScheduledDate() {
    final currentJob = jobData.value;
    if (currentJob == null) return;

    final isScheduled = currentJob.status.toLowerCase() == 'scheduled';
    final updates = <String, dynamic>{
      'scheduledAt': null,
      'scheduledDate': null,
    };
    if (isScheduled && !currentJob.noDateRequired) {
      updates['status'] = 'waiting';
    }
    updateJobFields(updates);
  }

  void clearScheduledTime() {
    final currentJob = jobData.value;
    if (currentJob == null) return;

    final updates = <String, dynamic>{'scheduledTime': 'N/A:--'};
    updateJobFields(updates);
  }

  void updateTodos(List<Map<String, dynamic>> updatedTodos) {
    final currentJob = jobData.value;
    if (currentJob == null) return;

    // Mark as unsaved changes so the "Save Changes" button appears
    _unsavedFields['todos'] = updatedTodos;
    hasUnsavedChanges.value = true;

    // Immediately update local jobData for instant reactive UI feedback
    jobData.value = currentJob.copyWith(todos: updatedTodos);
    jobData.refresh();
  }

  Future<void> saveWasteManagementData({
    required String quantity,
    required String weight,
    required String skipNumber,
    required String notes,
  }) async {
    final job = jobData.value;
    if (job == null) return;

    if (isJobLocked) {
      AppSnackbar().show(
        title: "Error",
        message:
            "Changes have been disabled to maintain financial records integrity.",
        type: SnackType.error,
      );
      return;
    }

    final tenantDefaultSkipNumber =
        tenantData['wasteManagementSkipNumber']?.toString() ?? '';

    Map<String, dynamic> wasteManagementData = {
      'quantity': quantity,
      'weight': weight,
      'skipNumber': skipNumber.isNotEmpty
          ? skipNumber
          : tenantDefaultSkipNumber,
      'notes': notes,
    };

    isLoading.value = true;
    try {
      await _db.collection('jobs').doc(job.id).update({
        'wasteManagement': wasteManagementData,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      AppSnackbar().show(
        title: "Success",
        message: "Waste management details saved successfully",
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to save waste management details: $e",
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateStatus(String newStatus, {bool? skipConfirmation}) async {
    if (newStatus.toLowerCase() == 'completed') {
      await completeJobWithProgress();
      return;
    }
    final job = jobData.value;
    if (job == null || isUpdatingStatus.value) return;

    if (isJobFullyPaidAndCompleted) {
      AppSnackbar().show(
        title: "Error",
        message:
            "Changes have been disabled to maintain financial records integrity.",
        type: SnackType.error,
      );
      return;
    }

    // Prevent redundant status updates
    if (job.status == newStatus &&
        (skipConfirmation == null ||
            job.skipConfirmation == skipConfirmation)) {
      AppSnackbar().show(
        title: 'Info',
        message: 'Job is already ${getStatusLabel(newStatus)}',
        type: SnackType.info,
      );
      return;
    }

    final bool isScheduling =
        newStatus.toLowerCase() == 'scheduled' && !job.isSiteVisit;
    bool? resolvedSkipConfirmation = skipConfirmation;

    if (isScheduling && resolvedSkipConfirmation == null) {
      final bool alreadySent =
          job.bookingConfirmationSent || job.bookingConfirmationSentAt != null;

      if (!job.noDateRequired &&
          job.scheduledAt != null &&
          isPastScheduledDate(job.scheduledAt) &&
          hasEligibleBookingConfirmation()) {
        final BuildContext? ctx = Get.context;
        if (ctx != null) {
          final theme = ThemeConfig(ctx);
          final bool? shouldSkip = await showDialog<bool>(
            context: ctx,
            barrierDismissible: true,
            builder: (c) => PastDatedJobDialog(isDarkMode: theme.isDarkMode),
          );
          if (shouldSkip == null) {
            return;
          }
          resolvedSkipConfirmation = shouldSkip;
        } else {
          resolvedSkipConfirmation = false;
        }
      } else if (alreadySent) {
        resolvedSkipConfirmation = true;
      } else {
        resolvedSkipConfirmation = false;
      }
    }

    if (newStatus.toLowerCase() == 'scheduled' && !job.isSiteVisit) {
      final bool missingDate = (!job.noDateRequired && job.scheduledAt == null);
      final bool missingEmployee =
          (job.assignedEmployees == null || job.assignedEmployees!.isEmpty);
      final bool missingTime =
          (!job.noDateRequired &&
          !job.noTimeRequired &&
          (job.scheduledTime == null ||
              job.scheduledTime!.isEmpty ||
              job.scheduledTime == 'N/A:--' ||
              job.scheduledTime == 'N/A'));

      if (missingDate || missingEmployee || missingTime) {
        List<String> missingFields = [];
        if (missingEmployee) missingFields.add("Assigned Employee");
        if (missingDate) missingFields.add("Scheduled Date");
        if (missingTime) missingFields.add("Scheduled Time");

        AppSnackbar().show(
          title: "Incomplete Details",
          message:
              "Please assign: ${missingFields.join(', ')} in the Details tab before scheduling.",
          type: SnackType.warning,
        );
        return;
      }

      // Check conflicts if we're scheduling a job that has no unsaved changes (so saveUnsavedChanges won't run)
      if (!hasUnsavedChanges.value &&
          !job.noDateRequired &&
          job.scheduledAt != null) {
        final conflicts = await _checkConflictsForJob(job);
        if (conflicts.isNotEmpty) {
          final BuildContext? ctx = Get.context;
          if (ctx != null) {
            final bool? proceed = await _showSchedulingConflictsDialog(
              ctx,
              conflicts,
            );
            if (proceed != true) return;
          }
        }
      }
    }

    if (hasUnsavedChanges.value) {
      if (resolvedSkipConfirmation != null) {
        _unsavedFields['skipConfirmation'] = resolvedSkipConfirmation;
      }
      bool success = await saveUnsavedChanges();
      if (!success) return;
    }

    showStatusDropdown.value = false;
    isUpdatingStatus.value = true;
    try {
      final updates = <String, dynamic>{
        'status': newStatus,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      if (isScheduling) {
        updates['skipConfirmation'] = resolvedSkipConfirmation ?? false;
        if (resolvedSkipConfirmation != true) {
          updates['bookingConfirmationSent'] = true;
          updates['bookingConfirmationSentAt'] = FieldValue.serverTimestamp();
        }
      } else if (resolvedSkipConfirmation != null) {
        updates['skipConfirmation'] = resolvedSkipConfirmation;
      }

      if (newStatus == 'completed') {
        updates['completedAt'] = FieldValue.serverTimestamp();

        // Also mark all tasks as completed in Firestore for data consistency
        final batch = _db.batch();
        final jobRef = _db.collection('jobs').doc(job.id);

        // 1. Handle Inline Tasks (employeeTasks or tasks field)
        final jobSnap = await jobRef.get();
        final jobData = jobSnap.data() ?? {};

        if (jobData.containsKey('employeeTasks')) {
          final List tasksList = List.from(jobData['employeeTasks'] ?? []);
          for (var t in tasksList) {
            if (t is Map) {
              t['completed'] = true;
              t['updatedAt'] = Timestamp.now();
            }
          }
          updates['employeeTasks'] = tasksList;
        } else if (jobData.containsKey('tasks')) {
          final List tasksList = List.from(jobData['tasks'] ?? []);
          for (var t in tasksList) {
            if (t is Map) {
              t['completed'] = true;
              t['updatedAt'] = Timestamp.now();
            }
          }
          updates['tasks'] = tasksList;
        }

        // 2. Handle Standalone Tasks
        final standaloneTasks = await _db
            .collection('tasks')
            .where('jobId', isEqualTo: job.id)
            .get();
        for (var taskDoc in standaloneTasks.docs) {
          batch.update(taskDoc.reference, {
            'completed': true,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        batch.update(jobRef, updates);
        await batch.commit();
      } else {
        await _db.collection('jobs').doc(job.id).update(updates);
      }

      // If this is a site visit, also sync status to linked siteVisits doc
      if (job.isSiteVisit) {
        try {
          final svId =
              job.siteVisitId ?? (job.origin?['siteVisitId'] as String?);
          if (svId != null && svId.isNotEmpty) {
            await _db.collection('siteVisits').doc(svId).update({
              'status': newStatus,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
        } catch (e) {
          debugPrint("Error syncing status to siteVisits doc: $e");
        }
      }

      jobData.value = jobData.value?.copyWith(
        status: newStatus,
        skipConfirmation:
            resolvedSkipConfirmation ?? jobData.value?.skipConfirmation,
        bookingConfirmationSent:
            (isScheduling && resolvedSkipConfirmation != true)
            ? true
            : jobData.value?.bookingConfirmationSent,
        bookingConfirmationSentAt:
            (isScheduling &&
                resolvedSkipConfirmation != true &&
                jobData.value?.bookingConfirmationSentAt == null)
            ? DateTime.now()
            : jobData.value?.bookingConfirmationSentAt,
      );
      jobData.refresh();

      AppSnackbar().show(
        title: 'Success',
        message: job.isSiteVisit
            ? 'Site visit marked as ${getStatusLabel(newStatus)}'
            : 'Job marked as ${getStatusLabel(newStatus)}',
        type: SnackType.success,
      );

      // Auto-send invoice (sendInvoiceEmail cloud function) if enabled
      if (newStatus == 'completed') {
        // Runs in background so the status UI is not blocked
        _autoSendInvoiceOnComplete();
      }

      // Notify assigned employees
      final List<String> targetIds = List<String>.from(
        job.assignedEmployees ?? [],
      );
      final currentUid = AppPreferences.getUserId();

      // Filter out current user from push notifications to avoid overlapping feedback
      if (currentUid != null) {
        targetIds.removeWhere((id) => id == currentUid);
      }

      if (targetIds.isNotEmpty) {
        // 1. Push Notification
        await NotificationService.sendPushNotification(
          employeeIds: targetIds,
          title: 'Job Status Updated',
          body: 'Job "${job.title}" is now ${getStatusLabel(newStatus)}',
          jobId: job.id,
          type: 'status_updated',
          tenantId: tenantId,
          businessName: tenantData['businessName'],
        );

        // 2. In-App Notification (Tenant Stream)
        final List<Map<String, dynamic>> newNotifications = targetIds.map((
          targetId,
        ) {
          return {
            'id': DateTime.now().millisecondsSinceEpoch.toString() + targetId,
            'title': 'Job Status Updated',
            'message': 'Job "${job.title}" is now ${getStatusLabel(newStatus)}',
            'type': 'job_updated', // Using consistent type for navigation
            'createdAt': DateTime.now().millisecondsSinceEpoch,
            'isRead': false,
            'metadata': {
              'jobId': job.id,
              'jobReference': job.jobReference.isNotEmpty
                  ? job.jobReference
                  : job.id,
              'employeeId': targetId,
              'newStatus': newStatus,
            },
          };
        }).toList();

        await _db.collection('notifications').doc(tenantId).set({
          'notifications': FieldValue.arrayUnion(newNotifications),
        }, SetOptions(merge: true));
        debugPrint(
          "JobDetailsController: In-app notifications updated in tenant stream.",
        );
      }
    } on FirebaseException catch (fe, stack) {
      debugPrint(
        'FirebaseException updating status: ${fe.code} - ${fe.message}\n$stack',
      );
      String errorMsg = 'Failed to update status';
      if (fe.code == 'permission-denied') {
        errorMsg = 'You do not have permission to update this job status.';
      } else if (fe.code == 'unavailable') {
        errorMsg =
            'Network unavailable. Please check your internet connection.';
      } else if (fe.message != null && fe.message!.isNotEmpty) {
        errorMsg = fe.message!;
      }
      AppSnackbar().show(
        title: 'Error',
        message: errorMsg,
        type: SnackType.error,
      );
    } catch (e, stack) {
      debugPrint('Error updating status: $e\n$stack');
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to update status: $e',
        type: SnackType.error,
      );
    } finally {
      isUpdatingStatus.value = false;
    }
  }

  /// Deletes a single job occurrence by ID (used from the Recurring Jobs tab).
  /// Does NOT delete the entire series; only removes this one job document
  /// and its associated tasks.
  Future<void> deleteJobById(String id) async {
    try {
      final jobSnapshot = await _db.collection('jobs').doc(id).get();
      final jobData = jobSnapshot.data() ?? {};
      // Delete tasks for this job
      final taskSnap = await _db
          .collection('tasks')
          .where('jobId', isEqualTo: id)
          .get();
      final batch = _db.batch();
      for (final td in taskSnap.docs) {
        batch.delete(td.reference);
      }
      batch.delete(_db.collection('jobs').doc(id));
      await batch.commit();

      final reference = (jobData['jobReference'] ?? '').toString();
      final jobTenantId = (jobData['tenantId'] ?? tenantId).toString().trim();
      final isSiteVisit =
          jobData['isSiteVisit'] == true ||
          jobData['jobType'] == 'site_visit' ||
          jobData['type'] == 'site_visit' ||
          reference.toUpperCase().startsWith('SV-');
      if (!isSiteVisit && jobTenantId.isNotEmpty) {
        try {
          await JobReferenceRecycleService.releaseDeletedReferences(
            _db,
            jobTenantId,
            [reference],
          );
        } catch (e) {
          debugPrint('Could not recycle occurrence reference: $e');
        }
      }

      AppSnackbar().show(
        title: 'Deleted',
        message: 'Occurrence deleted successfully.',
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint('deleteJobById error: $e');
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to delete occurrence.',
        type: SnackType.error,
      );
      rethrow;
    }
  }

  Future<void> deleteJob(HomeJobModel job) async {
    // Owner-only guard
    final role = AppPreferences.getRole();
    if (role != 'owner') return;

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
    DeletingProgressDialog.show(
      title: deleteSeries ? 'Deleting Recurring Series' : 'Deleting Job',
      message: deleteSeries
          ? 'Please wait, deleting all jobs in this recurring series. This may take a few moments...'
          : 'Please wait, deleting job...',
    );

    try {
      final String? tenantId = AppPreferences.getTenantId();
      if (tenantId == null || tenantId.isEmpty) {
        throw Exception('Tenant ID not found. Cannot delete job.');
      }

      if (deleteSeries && job.seriesId.isNotEmpty) {
        // ── Recurring series deletion ─────────────────────────────────
        // Query by 'recurringJobId' (the actual Firestore field name) AND
        // tenant-scope to prevent cross-tenant collisions.
        // Flutter model reads: seriesId: data['seriesId'] ?? data['recurringJobId']
        // so job.seriesId holds the recurringJobId value.
        final seriesSnap = await _db
            .collection('jobs')
            .where('recurringJobId', isEqualTo: job.seriesId)
            .where('tenantId', isEqualTo: tenantId)
            .get();

        // Step 1: batch-delete tasks + job docs (split at 490 ops)
        const batchLimit = 490;
        WriteBatch currentBatch = _db.batch();
        int opCount = 0;
        final List<WriteBatch> batches = [];
        final List<String> seriesJobIds = [];

        // Per-customer aggregation map (matches Web behaviour)
        final Map<String, int> customerDecrements = {};
        int totalJobsDeleted = 0;

        for (final jobDoc in seriesSnap.docs) {
          final taskSnap = await _db
              .collection('tasks')
              .where('jobId', isEqualTo: jobDoc.id)
              .get();

          final jobOps = 1 + taskSnap.docs.length;
          if (opCount + jobOps > batchLimit) {
            batches.add(currentBatch);
            currentBatch = _db.batch();
            opCount = 0;
          }

          for (final td in taskSnap.docs) {
            currentBatch.delete(td.reference);
          }
          currentBatch.delete(jobDoc.reference);
          opCount += jobOps;
          totalJobsDeleted++;
          seriesJobIds.add(jobDoc.id);

          // Accumulate per-customer decrements
          final cid = (jobDoc.data()['customerId'] ?? '').toString();
          if (cid.isNotEmpty) {
            customerDecrements[cid] = (customerDecrements[cid] ?? 0) + 1;
          }
        }
        if (opCount > 0) batches.add(currentBatch);

        // Commit all batches (core deletion)
        for (final batch in batches) {
          await batch.commit();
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

        if (Get.context != null) {
          Navigator.of(Get.context!).pop();
        }
        AppSnackbar().show(
          title: 'Deleted',
          message: 'Recurring series deleted successfully',
          type: SnackType.success,
        );

        // Run counters + cleanup silently in background
        Future(() async {
          try {
            await _db
                .collection('recurringJobDefinitions')
                .doc(job.seriesId)
                .delete();
          } catch (_) {}
          try {
            await _db.collection('tenants').doc(tenantId).update({
              'jobCount': FieldValue.increment(-totalJobsDeleted),
            });
          } catch (_) {}
          for (final entry in customerDecrements.entries) {
            try {
              await _db.collection('customers').doc(entry.key).update({
                'activeJobs': FieldValue.increment(-entry.value),
              });
            } catch (_) {}
          }
          for (final jid in seriesJobIds) {
            try {
              await _cleanupJobOwnedData(jid, tenantId);
            } catch (_) {}
          }
        });
      } else {
        // ── Single job deletion ───────────────────────────────────────
        // Step 1: delete tasks + job doc FIRST (core — must succeed)
        final taskSnap = await _db
            .collection('tasks')
            .where('jobId', isEqualTo: job.id)
            .get();

        final batch = _db.batch();
        for (final d in taskSnap.docs) {
          batch.delete(d.reference);
        }
        batch.delete(_db.collection('jobs').doc(job.id));
        await batch.commit();

        if (!job.isSiteVisit) {
          try {
            await JobReferenceRecycleService.releaseDeletedReferences(
              _db,
              tenantId,
              [job.jobReference],
            );
          } catch (e) {
            debugPrint('Could not recycle job reference: $e');
          }
        }

        if (Get.context != null) {
          Navigator.of(Get.context!).pop();
        }
        AppSnackbar().show(
          title: 'Deleted',
          message: 'Job deleted successfully',
          type: SnackType.success,
        );

        // Run counters + cleanup silently in background (permission errors ignored)
        final capturedJobId = job.id;
        final capturedCustomerId = job.customerId;
        Future(() async {
          try {
            await _db.collection('tenants').doc(tenantId).update({
              'jobCount': FieldValue.increment(-1),
            });
          } catch (_) {}
          if (capturedCustomerId.isNotEmpty) {
            try {
              await _db.collection('customers').doc(capturedCustomerId).update({
                'activeJobs': FieldValue.increment(-1),
              });
            } catch (_) {}
          }
          try {
            await _cleanupJobOwnedData(capturedJobId, tenantId);
          } catch (_) {}
        });
      }
    } catch (e) {
      debugPrint('Failed to delete job. Please try again.');
      debugPrint('_performDeletion error: $e');
    } finally {
      DeletingProgressDialog.hide();
    }
  }

  Future<void> _cleanupJobOwnedData(String jobId, String tenantId) async {
    // 1. Media subcollections + Storage files
    await _cleanupJobMediaSubcollections(jobId);

    // 2. employee_notifications (best-effort — rules may reject owner writes)
    try {
      final empNotifSnap1 = await _db
          .collection('employee_notifications')
          .where('jobId', isEqualTo: jobId)
          .get();
      final empNotifSnap2 = await _db
          .collection('employee_notifications')
          .where('metadata.jobId', isEqualTo: jobId)
          .get();

      final docsToDelete = [...empNotifSnap1.docs, ...empNotifSnap2.docs];
      for (final doc in docsToDelete) {
        try {
          await doc.reference.delete();
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('Could not delete employee_notifications for job $jobId: $e');
    }

    // 3. Flat notifications docs with top-level jobId (best-effort)
    try {
      final notifSnap1 = await _db
          .collection('notifications')
          .where('jobId', isEqualTo: jobId)
          .get();
      final notifSnap2 = await _db
          .collection('notifications')
          .where('metadata.jobId', isEqualTo: jobId)
          .get();

      final docsToDelete = [...notifSnap1.docs, ...notifSnap2.docs];
      for (final doc in docsToDelete) {
        try {
          await doc.reference.delete();
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('Could not delete flat notifications for job $jobId: $e');
    }

    // 4. Tenant notification centre embedded array
    await _pruneTenantNotificationsForJob(tenantId, jobId);

    // 5. jobDrafts — by doc id and by jobId field
    //    Do NOT delete by jobReference (can collide across drafts/jobs).
    try {
      await _db.collection('jobDrafts').doc(jobId).delete();
    } catch (_) {}
    try {
      final draftSnap = await _db
          .collection('jobDrafts')
          .where('jobId', isEqualTo: jobId)
          .get();
      for (final doc in draftSnap.docs) {
        try {
          await doc.reference.delete();
        } catch (_) {}
      }
    } catch (e) {
      debugPrint('Could not delete jobDrafts for job $jobId: $e');
    }
  }

  Future<void> _cleanupJobMediaSubcollections(String jobId) async {
    const subcollections = [
      'beforePhotos',
      'afterPhotos',
      'generalPhotos',
      'receipts',
      'documents',
    ];
    for (final sub in subcollections) {
      try {
        final snap = await _db
            .collection('jobs')
            .doc(jobId)
            .collection(sub)
            .get();
        for (final mediaDoc in snap.docs) {
          final data = mediaDoc.data();
          final pathOrUrl = (data['storagePath'] ?? data['url'] ?? '')
              .toString();
          if (pathOrUrl.isNotEmpty) {
            try {
              if (pathOrUrl.startsWith('gs://') ||
                  pathOrUrl.startsWith('https://')) {
                await _storage.refFromURL(pathOrUrl).delete();
              } else {
                await _storage.ref(pathOrUrl).delete();
              }
            } catch (_) {}
          }
          try {
            await mediaDoc.reference.delete();
          } catch (_) {}
        }
      } catch (e) {
        debugPrint('Could not clean $sub for job $jobId: $e');
      }
    }
  }

  Future<void> _pruneTenantNotificationsForJob(
    String tenantId,
    String jobId,
  ) async {
    if (tenantId.isEmpty || jobId.isEmpty) return;
    try {
      final ref = _db.collection('notifications').doc(tenantId);
      final snap = await ref.get();
      if (!snap.exists) return;

      final existing = List<dynamic>.from(snap.data()?['notifications'] ?? []);
      final filtered = existing
          .where(
            (n) =>
                n is Map &&
                n['metadata']?['jobId'] != jobId &&
                n['jobId'] != jobId,
          )
          .toList();

      // Skip the write if nothing changed
      if (filtered.length == existing.length) return;

      await ref.update({
        'notifications': filtered,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Could not prune tenant notifications for job $jobId: $e');
    }
  }

  // Future<void> deleteJob(BuildContext context) async {
  //   final job = jobData.value;
  //   if (job == null) return;

  //   final isRecurringJob = job.isRecurring || job.seriesId.isNotEmpty;

  //   showModalBottomSheet(
  //     context: context,
  //     isScrollControlled: true,
  //     backgroundColor: Colors.transparent,
  //     builder: (context) => DeleteJobBottomSheet(
  //       jobName: job.title,
  //       isRecurring: isRecurringJob,
  //       onConfirm: () => _performDeletion(jobId: job.id, deleteSeries: false),
  //       onConfirmSeries: isRecurringJob
  //           ? () => _performDeletion(jobId: job.id, deleteSeries: true)
  //           : null,
  //     ),
  //   );
  // }

  // Future<void> _performDeletion({
  //   required String jobId,
  //   required bool deleteSeries,
  // }) async {
  //   final job = jobData.value;
  //   if (job == null) return;

  //   isLoading.value = true;
  //   try {
  //     final batch = _db.batch();

  //     if (deleteSeries && job.seriesId.isNotEmpty) {
  //       // 1. Delete all jobs in the series
  //       final seriesSnap = await _db
  //           .collection('jobs')
  //           .where('seriesId', isEqualTo: job.seriesId)
  //           .get();

  //       int jobsDeleted = 0;
  //       for (final doc in seriesSnap.docs) {
  //         final id = doc.id;
  //         final refStr = (doc.data()['jobReference'] ?? '').toString();
  //         // Delete tasks for each job
  //         final taskSnap = await _db
  //             .collection('tasks')
  //             .where('jobId', isEqualTo: id)
  //             .get();
  //         for (final td in taskSnap.docs) {
  //           batch.delete(td.reference);
  //         }
  //         // Delete jobDrafts
  //         batch.delete(_db.collection('jobDrafts').doc(id));
  //         if (refStr.isNotEmpty) {
  //           final draftSnapByRef = await _db
  //               .collection('jobDrafts')
  //               .where('jobReference', isEqualTo: refStr)
  //               .get();
  //           for (final d in draftSnapByRef.docs) {
  //             batch.delete(d.reference);
  //           }
  //         }
  //         batch.delete(doc.reference);
  //         jobsDeleted++;
  //       }

  //       // 2. Delete the recurring definition
  //       batch.delete(
  //         _db.collection('recurringJobDefinitions').doc(job.seriesId),
  //       );

  //       // 3. Update metrics
  //       if (job.customerId.isNotEmpty) {
  //         batch.update(_db.collection('customers').doc(job.customerId), {
  //           'activeJobs': FieldValue.increment(-jobsDeleted),
  //         });
  //       }
  //       batch.update(_db.collection('tenants').doc(job.tenantId), {
  //         'jobCount': FieldValue.increment(-jobsDeleted),
  //       });
  //     } else {
  //       // Single job deletion
  //       final taskSnap = await _db
  //           .collection('tasks')
  //           .where('jobId', isEqualTo: jobId)
  //           .get();
  //       for (final d in taskSnap.docs) {
  //         batch.delete(d.reference);
  //       }
  //       batch.delete(_db.collection('jobs').doc(jobId));

  //       // Also delete from jobDrafts collection
  //       batch.delete(_db.collection('jobDrafts').doc(jobId));
  //       final draftSnapById = await _db
  //           .collection('jobDrafts')
  //           .where('jobId', isEqualTo: jobId)
  //           .get();
  //       for (final d in draftSnapById.docs) {
  //         batch.delete(d.reference);
  //       }
  //       if (job.jobReference.isNotEmpty) {
  //         final draftSnapByRef = await _db
  //             .collection('jobDrafts')
  //             .where('jobReference', isEqualTo: job.jobReference)
  //             .get();
  //         for (final d in draftSnapByRef.docs) {
  //           batch.delete(d.reference);
  //         }
  //       }

  //       if (job.customerId.isNotEmpty) {
  //         batch.update(_db.collection('customers').doc(job.customerId), {
  //           'activeJobs': FieldValue.increment(-1),
  //         });
  //       }
  //       batch.update(_db.collection('tenants').doc(job.tenantId), {
  //         'jobCount': FieldValue.increment(-1),
  //       });
  //     }

  //     await batch.commit();

  //     AppSnackbar().show(
  //       title: 'Deleted',
  //       message: deleteSeries
  //           ? 'Recurring series deleted successfully'
  //           : 'Job deleted successfully',
  //       type: SnackType.success,
  //     );

  //     // Reset state and move to Jobs tab
  //     jobData.value = null;

  //     // Close the screen

  //     if (Get.context != null) {
  //       Navigator.of(Get.context!).pop();
  //     }
  //     // Ensure we switch to Jobs tab after navigation completes
  //     WidgetsBinding.instance.addPostFrameCallback((_) {
  //       if (Get.isRegistered<MainNavController>()) {
  //         Get.find<MainNavController>().changeIndex(1);
  //       }
  //     });
  //   } catch (e) {
  //     AppSnackbar().show(
  //       title: 'Error',
  //       message: 'Failed to delete: $e',
  //       type: SnackType.error,
  //     );
  //   } finally {
  //     isLoading.value = false;
  //   }
  // }

  final RxInt completionStep = 0.obs;
  final RxBool isCompletionDone = false.obs;
  bool get hasStatusChangeToCompleted =>
      _unsavedFields['status']?.toString().toLowerCase() == 'completed';

  Future<void> markJobComplete() async {
    await completeJobWithProgress();
  }

  Future<void> completeJobWithProgress({BuildContext? context}) async {
    final job = jobData.value;
    if (job == null) return;

    if (isJobFullyPaidAndCompleted) {
      AppSnackbar().show(
        title: "Error",
        message:
            "Changes have been disabled to maintain financial records integrity.",
        type: SnackType.error,
      );
      return;
    }

    if (job.status.toLowerCase() == 'completed') {
      AppSnackbar().show(
        title: 'Info',
        message: 'Job is already Completed',
        type: SnackType.info,
      );
      return;
    }

    final List<dynamic> todosList = (job.todos != null && job.todos!.isNotEmpty)
        ? job.todos!
        : (job.employeeTasks ?? [])
              .where(
                (e) =>
                    e is Map &&
                    (e.containsKey('name') || e.containsKey('title')),
              )
              .toList();

    final incompleteTasks = todosList.where((t) {
      if (t is Map) {
        final isCompleted =
            t['status'] == 'completed' ||
            t['completed'] == true ||
            t['completedAt'] != null;
        final isSkipped = t['status'] == 'skipped' || t['skipped'] == true;
        return !isCompleted && !isSkipped;
      }
      return false;
    }).toList();

    if (incompleteTasks.isNotEmpty) {
      // Show warning dialog
      final confirmed = await Get.dialog<bool>(
        Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Get.isDarkMode ? const Color(0xFF1A1A1A) : Colors.white,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.warning_rounded,
                    color: Colors.orange,
                    size: 32,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Incomplete Tasks',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Text(
                  'This job has ${incompleteTasks.length} incomplete task(s).\nAre you sure you want to mark it as complete?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Get.isDarkMode ? Colors.grey[400] : Colors.grey[600],
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 32),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Get.back(result: false),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(color: Colors.grey.shade300),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            color: Get.isDarkMode
                                ? Colors.white70
                                : Colors.black87,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Get.back(result: true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          'Complete',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      if (confirmed != true) return;
    }

    completionStep.value = 0;
    isCompletionDone.value = false;

    CompletingJobProgressDialog.show(
      currentStep: completionStep,
      isComplete: isCompletionDone,
      onDismiss: () {
        // Return to job page
      },
    );

    try {
      // ── Step 0: Marking job as complete ─────────────────────
      final step0Start = DateTime.now();
      final updates = <String, dynamic>{
        'status': 'completed',
        'completedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      final batch = _db.batch();
      final jobRef = _db.collection('jobs').doc(job.id);

      final jobSnap = await jobRef.get();
      final currentJobData = jobSnap.data() ?? {};

      if (currentJobData.containsKey('employeeTasks')) {
        final List tasksList = List.from(currentJobData['employeeTasks'] ?? []);
        for (var t in tasksList) {
          if (t is Map) {
            t['completed'] = true;
            t['updatedAt'] = Timestamp.now();
          }
        }
        updates['employeeTasks'] = tasksList;
      } else if (currentJobData.containsKey('tasks')) {
        final List tasksList = List.from(currentJobData['tasks'] ?? []);
        for (var t in tasksList) {
          if (t is Map) {
            t['completed'] = true;
            t['updatedAt'] = Timestamp.now();
          }
        }
        updates['tasks'] = tasksList;
      }

      final standaloneTasks = await _db
          .collection('tasks')
          .where('jobId', isEqualTo: job.id)
          .get();
      for (var taskDoc in standaloneTasks.docs) {
        batch.update(taskDoc.reference, {
          'completed': true,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      batch.update(jobRef, updates);
      await batch.commit();

      final elapsed0 = DateTime.now().difference(step0Start).inMilliseconds;
      if (elapsed0 < 550) {
        await Future.delayed(Duration(milliseconds: 550 - elapsed0));
      }

      // ── Step 1: Saving job information ──────────────────────
      completionStep.value = 1;
      final step1Start = DateTime.now();

      if (hasUnsavedChanges.value) {
        _unsavedFields.remove('status');
        await saveUnsavedChanges(skipConflictCheck: true, showSnackbar: false);
      }

      final elapsed1 = DateTime.now().difference(step1Start).inMilliseconds;
      if (elapsed1 < 550) {
        await Future.delayed(Duration(milliseconds: 550 - elapsed1));
      }

      // ── Step 2: Creating invoice ────────────────────────────
      completionStep.value = 2;
      final step2Start = DateTime.now();

      await _fetchTenant();
      if (customerData.isEmpty && job.customerId.isNotEmpty) {
        await _fetchCustomer(job.customerId);
      }

      final elapsed2 = DateTime.now().difference(step2Start).inMilliseconds;
      if (elapsed2 < 550) {
        await Future.delayed(Duration(milliseconds: 550 - elapsed2));
      }

      // ── Step 3: Sending invoice to customer ─────────────────
      completionStep.value = 3;
      final step3Start = DateTime.now();

      final autoSet = tenantData['automationSettings'] as Map?;
      final bool sendInvoiceEnabled =
          autoSet?['sendInvoiceOnComplete'] != false;

      if (sendInvoiceEnabled) {
        try {
          await sendInvoiceCloudFn(isAutoSend: true, showSnackbar: false);
        } catch (e) {
          debugPrint("Auto send invoice error (non-fatal): $e");
        }
      }

      final elapsed3 = DateTime.now().difference(step3Start).inMilliseconds;
      if (elapsed3 < 600) {
        await Future.delayed(Duration(milliseconds: 600 - elapsed3));
      }

      // ── Step 4: Updating payment status ─────────────────────
      completionStep.value = 4;
      final step4Start = DateTime.now();

      final List<String> targetIds = List<String>.from(
        job.assignedEmployees ?? [],
      );
      final currentUid = AppPreferences.getUserId();
      if (currentUid != null) {
        targetIds.removeWhere((id) => id == currentUid);
      }
      if (targetIds.isNotEmpty) {
        try {
          await NotificationService.sendPushNotification(
            employeeIds: targetIds,
            title: 'Job Status Updated',
            body: 'Job "${job.title}" is now Completed',
            jobId: job.id,
            type: 'status_updated',
            tenantId: tenantId,
            businessName: tenantData['businessName'],
          );
        } catch (_) {}
      }

      await fetchJobDetails(job.id);

      final elapsed4 = DateTime.now().difference(step4Start).inMilliseconds;
      if (elapsed4 < 550) {
        await Future.delayed(Duration(milliseconds: 550 - elapsed4));
      }

      // ── Step 5: All complete ────────────────────────────────
      completionStep.value = 5;
      isCompletionDone.value = true;

      await Future.delayed(const Duration(milliseconds: 1800));
      CompletingJobProgressDialog.hide();
    } catch (e) {
      debugPrint("completeJobWithProgress error: $e");
      CompletingJobProgressDialog.hide();
      AppSnackbar().show(
        title: "Error",
        message: "Failed to complete job: $e",
        type: SnackType.error,
      );
    }
  }

  Future<void> generateReport() async {
    final job = jobData.value;
    final customer = customerData;
    final tenant = tenantData;
    if (job == null) return;

    // 1. Confirm missing photos
    final missingBefore = beforePhotos.isEmpty;
    final missingAfter = afterPhotos.isEmpty;

    if (missingBefore || missingAfter) {
      String msg;
      if (missingBefore && missingAfter) {
        msg =
            'No before or after photos found. Do you still want to generate the report?';
      } else if (missingBefore) {
        msg =
            'No before photos found. Do you still want to generate the report?';
      } else {
        msg =
            'No after photos found. Do you still want to generate the report?';
      }

      final isDark = Get.theme.brightness == Brightness.dark;
      final bgColor = isDark ? const Color(0xFF1E293B) : Colors.white;
      final textColor = isDark ? Colors.white : const Color(0xFF111827);
      final subtitleColor = isDark
          ? const Color(0xFF94A3B8)
          : const Color(0xFF4B5563);
      final borderColor = isDark
          ? const Color(0xFF334155)
          : const Color(0xFFE5E7EB);
      final blueColor = const Color(0xFF1D4ED8); // Web primary blue
      final blueBg = isDark
          ? blueColor.withValues(alpha: 0.15)
          : const Color(0xFFEFF6FF);

      final confirmed = await Get.dialog<bool>(
        Dialog(
          backgroundColor: bgColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(10.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: blueBg,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.warning_amber_rounded,
                            color: blueColor,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'No Photos Found',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: subtitleColor, size: 20),
                      onPressed: () => Get.back(result: false),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  msg,
                  style: TextStyle(
                    fontSize: 14,
                    color: subtitleColor,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Get.back(result: false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: textColor,
                          side: BorderSide(color: borderColor),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Get.back(result: true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: blueColor,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: const Text(
                          'Generate Anyway',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      if (confirmed != true) return;
    }

    try {
      isGeneratingReport.value = true;
      AppSnackbar().show(
        title: 'Generating Report',
        message: 'Preparing your professional job report...',
        type: SnackType.success,
      );

      final pdfTheme = await _getPdfTheme();
      final pdf = pw.Document(theme: pdfTheme);
      final logo = await _getImage(tenant['logoUrl']);

      pw.MemoryImage? dayDoneLogo;
      try {
        final logoBytes = await rootBundle.load('assets/images/Logo.png');
        dayDoneLogo = pw.MemoryImage(logoBytes.buffer.asUint8List());
      } catch (e) {
        debugPrint("Failed to load DayDone logo: $e");
      }

      String tenantStreet = '';
      String tenantCity = '';
      String tenantState = '';
      String tenantZip = '';
      String tenantCountry = '';

      final dynamic rawAddress = tenant['address'];
      if (rawAddress is Map) {
        tenantStreet = rawAddress['street']?.toString() ?? '';
        tenantCity = rawAddress['city']?.toString() ?? '';
        tenantState = rawAddress['state']?.toString() ?? '';
        tenantZip = rawAddress['zipCode']?.toString() ?? '';
        tenantCountry = rawAddress['country']?.toString() ?? '';
      } else if (rawAddress is String) {
        tenantStreet = rawAddress;
      }
      final tenantPhone = tenant['phoneNumber'] ?? '';
      final tenantEmail = tenant['email'] ?? '';

      pdf.addPage(
        pw.MultiPage(
          theme: pdfTheme,
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          header: (context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Row(
                mainAxisSize: pw.MainAxisSize.min,
                crossAxisAlignment: pw.CrossAxisAlignment.center,
                children: [
                  if (dayDoneLogo != null)
                    pw.Container(
                      width: 14,
                      height: 14,
                      margin: const pw.EdgeInsets.only(right: 4),
                      child: pw.Image(dayDoneLogo),
                    ),
                  pw.Text(
                    "Powered by DayDone",
                    style: pw.TextStyle(
                      fontSize: 8,
                      color: PdfColors.grey500,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 8),
            ],
          ),
          footer: (context) => pw.Column(
            children: [
              pw.Divider(thickness: 0.5, color: PdfColors.grey300),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    "Page ${context.pageNumber} of ${context.pagesCount}",
                    style: const pw.TextStyle(
                      fontSize: 8,
                      color: PdfColors.grey500,
                    ),
                  ),
                  pw.Row(
                    mainAxisSize: pw.MainAxisSize.min,
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      if (dayDoneLogo != null)
                        pw.Container(
                          width: 12,
                          height: 12,
                          margin: const pw.EdgeInsets.only(right: 4),
                          child: pw.Image(dayDoneLogo),
                        ),
                      pw.Text(
                        "Generated by DayDone",
                        style: pw.TextStyle(
                          fontSize: 8,
                          color: PdfColors.grey500,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          build: (pw.Context context) {
            final dateStr = job.scheduledAt != null
                ? DateFormat('EEEE, d MMMM yyyy').format(job.scheduledAt!)
                : 'No date';
            final timeStr = job.scheduledAt != null
                ? DateFormat('HH:mm').format(job.scheduledAt!)
                : '';

            return [
              pw.SizedBox(height: 10),

              // ─── Header Box ───
              pw.Container(
                padding: const pw.EdgeInsets.all(16),
                decoration: pw.BoxDecoration(
                  color: PdfColors.white,
                  borderRadius: const pw.BorderRadius.all(
                    pw.Radius.circular(12),
                  ),
                  border: pw.Border.all(color: PdfColors.grey200, width: 1),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    if (logo != null)
                      pw.Container(
                        width: 60,
                        height: 60,
                        child: pw.Image(logo, fit: pw.BoxFit.contain),
                      )
                    else
                      pw.SizedBox(width: 60, height: 60),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          'Job Report',
                          style: pw.TextStyle(
                            fontSize: 20,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColor.fromInt(0xFF1D4ED8),
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Job ID: #${job.id.substring(0, 8).toUpperCase()}',
                          style: pw.TextStyle(
                            fontSize: 10,
                            color: PdfColors.grey600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),

              // ─── Service Provider & Client details side-by-side ───
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Service Provider Card
                  pw.Expanded(
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(12),
                      margin: const pw.EdgeInsets.only(right: 8),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.grey50,
                        borderRadius: const pw.BorderRadius.all(
                          pw.Radius.circular(8),
                        ),
                        border: pw.Border.all(
                          color: PdfColors.grey200,
                          width: 1,
                        ),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'Service Provider',
                            style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                              fontSize: 10,
                              color: PdfColors.grey500,
                            ),
                          ),
                          pw.SizedBox(height: 6),
                          pw.Text(
                            tenant['businessName'] ?? 'Business',
                            style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                              fontSize: 11,
                              color: PdfColors.grey900,
                            ),
                          ),
                          if (tenantStreet.isNotEmpty)
                            pw.Text(
                              tenantStreet,
                              style: const pw.TextStyle(
                                fontSize: 9,
                                color: PdfColors.grey700,
                              ),
                            ),
                          if (tenantCity.isNotEmpty || tenantState.isNotEmpty)
                            pw.Text(
                              '$tenantCity $tenantState',
                              style: const pw.TextStyle(
                                fontSize: 9,
                                color: PdfColors.grey700,
                              ),
                            ),
                          if (tenantZip.isNotEmpty)
                            pw.Text(
                              tenantZip,
                              style: const pw.TextStyle(
                                fontSize: 9,
                                color: PdfColors.grey700,
                              ),
                            ),
                          if (tenantPhone.isNotEmpty)
                            pw.Text(
                              tenantPhone,
                              style: const pw.TextStyle(
                                fontSize: 9,
                                color: PdfColors.grey700,
                              ),
                            ),
                          if (tenantEmail.isNotEmpty)
                            pw.Text(
                              tenantEmail,
                              style: const pw.TextStyle(
                                fontSize: 9,
                                color: PdfColors.grey700,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  // Client Details Card
                  pw.Expanded(
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(12),
                      margin: const pw.EdgeInsets.only(left: 8),
                      decoration: pw.BoxDecoration(
                        color: PdfColors.grey50,
                        borderRadius: const pw.BorderRadius.all(
                          pw.Radius.circular(8),
                        ),
                        border: pw.Border.all(
                          color: PdfColors.grey200,
                          width: 1,
                        ),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'Report For',
                            style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                              fontSize: 10,
                              color: PdfColors.grey500,
                            ),
                          ),
                          pw.SizedBox(height: 6),
                          pw.Text(
                            customer['fullName'] ??
                                job.customerName ??
                                'Walk-in Customer',
                            style: pw.TextStyle(
                              fontWeight: pw.FontWeight.bold,
                              fontSize: 11,
                              color: PdfColors.grey900,
                            ),
                          ),
                          if (job.customerAddress.isNotEmpty)
                            pw.Text(
                              job.customerAddress,
                              style: const pw.TextStyle(
                                fontSize: 9,
                                color: PdfColors.grey700,
                              ),
                            ),
                          if (customer['phone'] != null &&
                              customer['phone'].toString().isNotEmpty)
                            pw.Text(
                              customer['phone'],
                              style: const pw.TextStyle(
                                fontSize: 9,
                                color: PdfColors.grey700,
                              ),
                            ),
                          if (customer['email'] != null &&
                              customer['email'].toString().isNotEmpty)
                            pw.Text(
                              customer['email'],
                              style: const pw.TextStyle(
                                fontSize: 9,
                                color: PdfColors.grey700,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              pw.SizedBox(height: 16),

              // ─── Proposed Date Box ───
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
                decoration: pw.BoxDecoration(
                  color: PdfColors.white,
                  borderRadius: const pw.BorderRadius.all(
                    pw.Radius.circular(8),
                  ),
                  border: pw.Border.all(color: PdfColors.grey200, width: 1),
                ),
                child: pw.Row(
                  children: [
                    pw.Text(
                      'Scheduled Date:',
                      style: pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.grey600,
                      ),
                    ),
                    pw.Spacer(),
                    pw.Text(
                      '$dateStr${timeStr.isNotEmpty ? " at $timeStr" : ""}',
                      style: pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.grey900,
                      ),
                    ),
                  ],
                ),
              ),
              pw.SizedBox(height: 24),

              // ─── Job Details / Description ───
              pw.Text(
                'JOB TITLE',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 10,
                  color: PdfColor.fromInt(0xFF1D4ED8),
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                job.title,
                style: pw.TextStyle(
                  fontSize: 14,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 12),

              if (job.description.isNotEmpty) ...[
                pw.Text(
                  'DESCRIPTION',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 10,
                    color: PdfColor.fromInt(0xFF1D4ED8),
                  ),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  job.description,
                  style: const pw.TextStyle(
                    fontSize: 10,
                    color: PdfColors.grey800,
                  ),
                ),
                pw.SizedBox(height: 20),
              ],

              // ─── Services & Tasks Table ───
              if (jobTasks.isNotEmpty) ...[
                pw.Text(
                  'SERVICES & TASKS',
                  style: pw.TextStyle(
                    fontWeight: pw.FontWeight.bold,
                    fontSize: 10,
                    color: PdfColor.fromInt(0xFF1D4ED8),
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Table(
                  border: pw.TableBorder.symmetric(
                    inside: const pw.BorderSide(
                      color: PdfColors.grey200,
                      width: 0.5,
                    ),
                  ),
                  columnWidths: const {
                    0: pw.FlexColumnWidth(4),
                    1: pw.FlexColumnWidth(1),
                  },
                  children: [
                    // Table Header
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(
                        color: PdfColors.blue700,
                      ),
                      children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Text(
                            'Description',
                            style: pw.TextStyle(
                              color: PdfColors.white,
                              fontWeight: pw.FontWeight.bold,
                              fontSize: 9,
                            ),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.all(8),
                          child: pw.Text(
                            'Qty',
                            style: pw.TextStyle(
                              color: PdfColors.white,
                              fontWeight: pw.FontWeight.bold,
                              fontSize: 9,
                            ),
                            textAlign: pw.TextAlign.right,
                          ),
                        ),
                      ],
                    ),
                    // Table Rows
                    ...jobTasks.map(
                      (task) => pw.TableRow(
                        children: [
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text(
                              task['name']?.toString() ?? '',
                              style: const pw.TextStyle(fontSize: 9),
                            ),
                          ),
                          pw.Padding(
                            padding: const pw.EdgeInsets.all(8),
                            child: pw.Text(
                              (task['quantity'] as num? ?? 0).toStringAsFixed(
                                0,
                              ),
                              style: const pw.TextStyle(fontSize: 9),
                              textAlign: pw.TextAlign.right,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ];
          },
        ),
      );

      // ─── PAGE 2: BEFORE PHOTOS ───
      if (beforePhotos.isNotEmpty) {
        final List<pw.MemoryImage> images = [];
        for (var p in beforePhotos) {
          final img = await _getImage(p['url']);
          if (img != null) images.add(img);
        }

        if (images.isNotEmpty) {
          pdf.addPage(
            pw.MultiPage(
              pageFormat: PdfPageFormat.a4,
              header: (ctx) => pw.Column(
                children: [
                  pw.Text(
                    'BEFORE PHOTOS',
                    style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Divider(),
                ],
              ),
              build: (pw.Context context) {
                return [
                  pw.SizedBox(height: 20),
                  pw.GridView(
                    crossAxisCount: 2,
                    childAspectRatio: 1,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    children: images.map((img) => pw.Image(img)).toList(),
                  ),
                ];
              },
            ),
          );
        }
      }

      // ─── PAGE 3: AFTER PHOTOS ───
      if (afterPhotos.isNotEmpty) {
        final List<pw.MemoryImage> images = [];
        for (var p in afterPhotos) {
          final img = await _getImage(p['url']);
          if (img != null) images.add(img);
        }

        if (images.isNotEmpty) {
          pdf.addPage(
            pw.MultiPage(
              pageFormat: PdfPageFormat.a4,
              header: (ctx) => pw.Column(
                children: [
                  pw.Text(
                    'AFTER PHOTOS',
                    style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Divider(),
                ],
              ),
              build: (pw.Context context) {
                return [
                  pw.SizedBox(height: 20),
                  pw.GridView(
                    crossAxisCount: 2,
                    childAspectRatio: 1,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    children: images.map((img) => pw.Image(img)).toList(),
                  ),
                ];
              },
            ),
          );
        }
      }

      // 4. Save and share
      final output = await getTemporaryDirectory();
      final name =
          "Job-Report-${job.title.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_')}.pdf";

      // Direct download using FilePicker
      await FilePicker.platform.saveFile(
        fileName: name,
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        bytes: await pdf.save(),
      );

      AppSnackbar().show(
        title: 'Success',
        message: 'Report generated successfully!',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to generate report: $e',
        type: SnackType.error,
      );
    } finally {
      isGeneratingReport.value = false;
    }
  }

  Future<void> recordManualPayment({
    required double amount,
    required String method,
    required DateTime paymentDate,
    String referenceNumber = '',
    String notes = '',
  }) async {
    final job = jobData.value;
    if (job == null) return;
    try {
      String invoiceType = 'full';
      if (job.paymentTerms.startsWith('deposit_')) {
        invoiceType = amountPaid == 0 ? 'deposit' : 'final';
      }

      final effectiveTenantId =
          tenantId.isNotEmpty ? tenantId : job.tenantId;
      final invoiceMatch = await PaymentIdentityService.selectPaymentInvoice(
        jobId: job.id,
        tenantId: effectiveTenantId,
        invoiceType: invoiceType,
      );
      final invoiceDocId = invoiceMatch?['invoiceDocumentId'] as String?;
      final invoiceAllocation = PaymentIdentityService.buildInvoiceAllocation(
        invoiceDocumentId: invoiceDocId,
        invoiceType: invoiceType,
        reason: invoiceDocId == null ? 'unresolved_invoice' : null,
      );

      final record = PaymentRecord(
        paymentRecordId: PaymentIdentityService.createPaymentRecordId('manual'),
        amount: amount,
        currency: 'GBP',
        paymentMethod: method,
        status: 'succeeded',
        type: 'manual',
        createdAt: paymentDate,
        recordedAt: DateTime.now(),
        recordedBy:
            AppPreferences.getEmail() ?? AppPreferences.getUserId() ?? '',
        invoiceType: invoiceType,
        invoiceDocumentId: invoiceDocId,
        invoiceAllocation: invoiceAllocation,
        providerMetadata:
            PaymentIdentityService.buildProviderMetadata(provider: 'daydone'),
        notes: notes.isNotEmpty ? notes : null,
        referenceNumber: referenceNumber.isNotEmpty ? referenceNumber : null,
      ).toMap();

      final currentRecords = List<dynamic>.from(job.paymentRecords ?? []);
      currentRecords.add(record);

      final newPaid = currentRecords
          .where((r) => r['status'] == 'verified' || r['status'] == 'succeeded')
          .fold(0.0, (s, r) => s + (r['amount'] as num? ?? 0).toDouble());

      final newRemaining = (totalAmount - newPaid).clamp(0, double.infinity);
      String newStatus = 'pending';
      if (newPaid >= totalAmount) {
        newStatus = 'paid';
      } else if (newPaid > 0)
        newStatus = 'partial';

      await _db.collection('jobs').doc(job.id).update({
        'paymentRecords': currentRecords,
        'paymentStatus': newStatus,
        'remainingAmount': newRemaining,
        'amountPaid': newPaid, // Sync denormalized field
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Optimistic local update to ensure immediate UI feedback
      jobData.value = job.copyWith(
        paymentRecords: currentRecords,
        paymentStatus: newStatus,
        remainingAmount: newRemaining.toDouble(),
        amountPaid: newPaid,
      );
      jobData.refresh();

      AppSnackbar().show(
        title: 'Success',
        message: 'Payment recorded successfully!',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to record payment: $e',
        type: SnackType.error,
      );
    }
  }

  Future<void> verifyPayment(
    Map<String, dynamic> paymentRecord,
    bool approve,
  ) async {
    final job = jobData.value;
    if (job == null) return;
    try {
      final records = List<dynamic>.from(job.paymentRecords ?? []);
      // Find the matching record by paymentRecordId or status + amount
      for (int i = 0; i < records.length; i++) {
        final r = records[i];
        final bool idMatches = paymentRecord['paymentRecordId'] != null &&
            r['paymentRecordId'] != null &&
            r['paymentRecordId'].toString().isNotEmpty &&
            r['paymentRecordId'] == paymentRecord['paymentRecordId'];
        final bool statusAndAmountMatch = (r['status'] == 'pending_verification' &&
            r['amount'] == paymentRecord['amount']);

        if (idMatches || statusAndAmountMatch) {
          final recordMap = Map<String, dynamic>.from(r);
          if (recordMap['paymentRecordId'] == null ||
              recordMap['paymentRecordId'].toString().isEmpty) {
            recordMap['paymentRecordId'] =
                PaymentIdentityService.createPaymentRecordId('pay');
          }
          final currentUid = AppPreferences.getUserId() ??
              FirebaseAuth.instance.currentUser?.uid ??
              '';
          records[i] = {
            ...recordMap,
            'status': approve ? 'verified' : 'rejected',
            approve ? 'verifiedAt' : 'rejectedAt': Timestamp.now(),
            approve ? 'verifiedBy' : 'rejectedBy': currentUid,
          };
          break;
        }
      }

      final newPaid = records
          .where((r) => r['status'] == 'verified' || r['status'] == 'succeeded')
          .fold(0.0, (s, r) => s + (r['amount'] as num? ?? 0).toDouble());

      final newRemaining = (totalAmount - newPaid).clamp(0, double.infinity);
      String newStatus = 'pending';
      if (newPaid >= totalAmount) {
        newStatus = 'paid';
      } else if (newPaid > 0)
        newStatus = 'partial';

      await _db.collection('jobs').doc(job.id).update({
        'paymentRecords': records,
        'paymentStatus': approve ? newStatus : job.paymentStatus,
        'remainingAmount': newRemaining,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      AppSnackbar().show(
        title: approve ? 'Payment Verified' : 'Payment Rejected',
        message: approve
            ? 'Payment has been verified successfully!'
            : 'Payment has been rejected.',
        type: approve ? SnackType.success : SnackType.warning,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to process verification: $e',
        type: SnackType.error,
      );
    }
  }

  // ══════════════════════════════════════════════════
  // PHOTO ACTIONS
  // ══════════════════════════════════════════════════

  Future<void> uploadPhoto(String photoType, {bool useCamera = false}) async {
    final job = jobData.value;
    if (job == null) return;

    if (isJobFullyPaidAndCompleted) {
      AppSnackbar().show(
        title: "Error",
        message:
            "Changes have been disabled to maintain financial records integrity.",
        type: SnackType.error,
      );
      return;
    }

    List<XFile> pickedFiles = [];
    if (useCamera) {
      final picked = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 80,
      );
      if (picked != null) pickedFiles.add(picked);
    } else {
      pickedFiles = await _picker.pickMultiImage(imageQuality: 80);
    }

    if (pickedFiles.isEmpty) return;

    if (pickedFiles.isEmpty) return;

    isOperationInProgress.value = true;
    operationMessage.value = 'Uploading photos...';
    uploadingPhoto.value = true;
    try {
      for (final xfile in pickedFiles) {
        final file = File(xfile.path);
        final fileName = xfile.name;
        final ts = DateTime.now().millisecondsSinceEpoch;
        final storePath = 'jobs/${job.id}/${photoType}Photos/${ts}_$fileName';

        final ref = _storage.ref(storePath);
        await ref.putFile(file);
        final url = await ref.getDownloadURL();

        await _db
            .collection('jobs')
            .doc(job.id)
            .collection('${photoType}Photos')
            .add({
              'url': url,
              'fileName': fileName,
              'fileSize': await file.length(),
              'photoType': photoType,
              'uploadedAt': FieldValue.serverTimestamp(),
              'uploadedByName': AppPreferences.getDisplayName() ?? 'Unknown',
            });
      }
      AppSnackbar().show(
        title: 'Uploaded',
        message: '${photoType.capitalize} photos uploaded!',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Upload failed: $e',
        type: SnackType.error,
      );
    } finally {
      uploadingPhoto.value = false;
      isOperationInProgress.value = false;
    }
  }

  Future<void> deletePhoto(Map<String, dynamic> photo, String photoType) async {
    final job = jobData.value;
    if (job == null) return;

    if (isJobFullyPaidAndCompleted) {
      AppSnackbar().show(
        title: "Error",
        message:
            "Changes have been disabled to maintain financial records integrity.",
        type: SnackType.error,
      );
      return;
    }

    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete Photo'),
        content: const Text('Are you sure you want to delete this photo?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Get.back(result: true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      // Optimistic UI update
      if (photoType == 'general') {
        generalPhotos.removeWhere((p) => p['id'] == photo['id']);
        generalPhotos.refresh();
      } else if (photoType == 'before') {
        beforePhotos.removeWhere((p) => p['id'] == photo['id']);
        beforePhotos.refresh();
      } else {
        afterPhotos.removeWhere((p) => p['id'] == photo['id']);
        afterPhotos.refresh();
      }

      // Delete from storage
      try {
        await _storage.refFromURL(photo['url']).delete();
      } catch (_) {}

      // Delete doc from Firestore
      await _db
          .collection('jobs')
          .doc(job.id)
          .collection('${photoType}Photos')
          .doc(photo['id'])
          .delete();

      AppSnackbar().show(
        title: 'Deleted',
        message: 'Photo deleted.',
        type: SnackType.success,
      );
    } catch (e) {
      // Rollback or silent fail (listener will restore if sync works)
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to delete photo.',
        type: SnackType.error,
      );
    }
  }

  // ══════════════════════════════════════════════════
  // DOCUMENT ACTIONS
  // ══════════════════════════════════════════════════

  Future<void> uploadDocument() async {
    final job = jobData.value;
    if (job == null) return;

    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.custom,
        allowedExtensions: [
          'pdf',
          'doc',
          'docx',
          'xls',
          'xlsx',
          'csv',
          'txt',
          'jpg',
          'jpeg',
          'png',
          'webp',
        ],
      );

      if (result == null || result.files.isEmpty) return;

      isOperationInProgress.value = true;
      operationMessage.value = 'Uploading documents...';
      uploadingDocument.value = true;

      for (var fileData in result.files) {
        if (fileData.path == null) continue;

        final file = File(fileData.path!);
        final fileName = fileData.name;
        // MimeType/extension detection could be basic
        final extension = fileName.split('.').last.toLowerCase();

        String mimeType = 'application/octet-stream';
        if (['pdf'].contains(extension)) mimeType = 'application/pdf';
        if (['doc', 'docx'].contains(extension))
          mimeType = 'application/msword';
        if (['xls', 'xlsx'].contains(extension))
          mimeType = 'application/vnd.ms-excel';
        if (['csv'].contains(extension)) mimeType = 'text/csv';
        if (['txt'].contains(extension)) mimeType = 'text/plain';
        if (['jpg', 'jpeg', 'png', 'webp'].contains(extension))
          mimeType = 'image/$extension';

        final ts = DateTime.now().millisecondsSinceEpoch;
        final storePath = 'jobs/${job.id}/documents/${ts}_$fileName';

        final ref = _storage.ref(storePath);
        await ref.putFile(file, SettableMetadata(contentType: mimeType));
        final url = await ref.getDownloadURL();

        await _db.collection('jobs').doc(job.id).collection('documents').add({
          'url': url,
          'fileName': fileName,
          'fileSize': await file.length(),
          'fileType': mimeType,
          'uploadedAt': FieldValue.serverTimestamp(),
          'uploadedByName': AppPreferences.getDisplayName() ?? 'Unknown',
        });
      }

      AppSnackbar().show(
        title: 'Uploaded',
        message: 'Documents uploaded successfully!',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Upload failed: $e',
        type: SnackType.error,
      );
    } finally {
      uploadingDocument.value = false;
      isOperationInProgress.value = false;
    }
  }

  Future<void> deleteDocument(Map<String, dynamic> document) async {
    final job = jobData.value;
    if (job == null) return;

    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete Document'),
        content: const Text('Are you sure you want to delete this document?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Get.back(result: true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      // Optimistic UI update
      documents.removeWhere((p) => p['id'] == document['id']);
      documents.refresh();

      // Delete from storage
      try {
        await _storage.refFromURL(document['url']).delete();
      } catch (_) {}

      // Delete doc from Firestore
      await _db
          .collection('jobs')
          .doc(job.id)
          .collection('documents')
          .doc(document['id'])
          .delete();

      AppSnackbar().show(
        title: 'Deleted',
        message: 'Document deleted.',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to delete document.',
        type: SnackType.error,
      );
    }
  }

  // ══════════════════════════════════════════════════
  // JOB DELETION
  // ══════════════════════════════════════════════════

  Future<void> deleteJobLegacy() async {
    final job = jobData.value;
    if (job == null) return;

    try {
      isLoading.value = true;

      // Delete all known sub-collections
      final subCollections = [
        'beforePhotos',
        'afterPhotos',
        'generalPhotos',
        'documents',
        'expenses',
        'receipts',
        'notes',
        'payments',
        'reports',
      ];

      for (final col in subCollections) {
        final snap = await _db
            .collection('jobs')
            .doc(job.id)
            .collection(col)
            .get();
        for (final doc in snap.docs) {
          // Try to delete from storage if it has a url
          try {
            final url = doc.data()['url'] as String?;
            if (url != null && url.isNotEmpty) {
              await _storage.refFromURL(url).delete();
            }
          } catch (_) {}
          await doc.reference.delete();
        }
      }

      // Delete the main job document
      await _db.collection('jobs').doc(job.id).delete();

      AppSnackbar().show(
        title: 'Deleted',
        message: 'Job card has been permanently deleted.',
        type: SnackType.success,
      );

      Get.back();
    } catch (e) {
      debugPrint('Failed to delete job: $e');
    } finally {
      isLoading.value = false;
    }
  }

  // ══════════════════════════════════════════════════
  // EXPENSE ACTIONS
  // ══════════════════════════════════════════════════

  Future<void> addExpense({
    required String description,
    required double amount,
    required String category,
    DateTime? date,
    String? supplier,
    String? notes,
    List<String>? receipts,
  }) async {
    final job = jobData.value;
    if (job == null) return;

    try {
      final newRef = _db
          .collection('jobs')
          .doc(job.id)
          .collection('expenses')
          .doc();
      final data = {
        'description': description,
        'amount': amount,
        'category': category,
        'date': date != null
            ? Timestamp.fromDate(date)
            : FieldValue.serverTimestamp(),
        'supplier': supplier ?? '',
        'notes': notes ?? '',
        'receipts': receipts ?? [],
        'createdAt': FieldValue.serverTimestamp(),
        'addedByName': AppPreferences.getDisplayName() ?? 'Unknown',
      };

      await newRef.set(data);

      if (tenantId.isNotEmpty) {
        final expenseRef = 'EXP-${newRef.id.substring(0, 6).toUpperCase()}';
        await _db.collection('expenses').doc(newRef.id).set({
          'tenantId': tenantId,
          'expenseReference': expenseRef,
          'type': 'job',
          'jobId': job.id,
          'jobReference': job.jobReference.isNotEmpty
              ? job.jobReference
              : job.title,
          'customerName': job.customerName ?? '',
          'categoryId': '',
          'categoryName': category,
          'description': description,
          'supplier': supplier ?? '',
          'notes': notes ?? '',
          'amount': amount,
          'incurredAt': date != null
              ? Timestamp.fromDate(date)
              : FieldValue.serverTimestamp(),
          'status': 'active',
          'createdBy': AppPreferences.getUserId(),
          'createdByName': AppPreferences.getDisplayName(),
          'receipts': receipts ?? [],
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      AppSnackbar().show(
        title: 'Expense Added',
        message: 'Expense has been recorded.',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to add expense: $e',
        type: SnackType.error,
      );
    }
  }

  Future<String?> uploadExpenseReceipt(PlatformFile platformFile) async {
    final job = jobData.value;
    if (job == null) return null;

    try {
      isOperationInProgress.value = true;
      operationMessage.value = 'Uploading receipt...';

      final file = File(platformFile.path!);
      final fileName = platformFile.name;
      final ts = DateTime.now().millisecondsSinceEpoch;
      final storePath = 'jobs/${job.id}/expenses_receipts/${ts}_$fileName';

      final ref = _storage.ref(storePath);
      await ref.putFile(file);
      final url = await ref.getDownloadURL();
      return url;
    } catch (e) {
      AppSnackbar().show(
        title: 'Upload Error',
        message: 'Failed to upload receipt: $e',
        type: SnackType.error,
      );
      return null;
    } finally {
      isOperationInProgress.value = false;
    }
  }

  Future<void> updateExpense(
    String expenseId, {
    required String description,
    required double amount,
    required String category,
    DateTime? date,
    String? supplier,
    String? notes,
    List<String>? receipts,
  }) async {
    final job = jobData.value;
    if (job == null) return;

    try {
      final updates = {
        'description': description,
        'amount': amount,
        'category': category,
        if (date != null) 'date': Timestamp.fromDate(date),
        'supplier': supplier ?? '',
        'notes': notes ?? '',
        'receipts': receipts ?? [],
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await _db
          .collection('jobs')
          .doc(job.id)
          .collection('expenses')
          .doc(expenseId)
          .update(updates);

      if (tenantId.isNotEmpty) {
        final globalUpdates = {
          'categoryName': category,
          'description': description,
          'supplier': supplier ?? '',
          'notes': notes ?? '',
          'amount': amount,
          if (date != null) 'incurredAt': Timestamp.fromDate(date),
          'receipts': receipts ?? [],
          'updatedAt': FieldValue.serverTimestamp(),
        };
        try {
          await _db.collection('expenses').doc(expenseId).update(globalUpdates);
        } catch (_) {
          // ignore if not in global collection
        }
      }

      AppSnackbar().show(
        title: 'Expense Updated',
        message: 'Expense has been updated successfully.',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to update expense: $e',
        type: SnackType.error,
      );
    }
  }

  Future<void> deleteExpense(Map<String, dynamic> expense) async {
    final job = jobData.value;
    if (job == null) return;

    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete Expense'),
        content: const Text('Are you sure you want to delete this expense?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Get.back(result: true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      expenses.removeWhere((e) => e['id'] == expense['id']);
      expenses.refresh();

      await _db
          .collection('jobs')
          .doc(job.id)
          .collection('expenses')
          .doc(expense['id'])
          .delete();

      try {
        await _db.collection('expenses').doc(expense['id']).delete();
      } catch (_) {
        // ignore if not in global collection
      }

      AppSnackbar().show(
        title: 'Deleted',
        message: 'Expense deleted.',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to delete expense.',
        type: SnackType.error,
      );
    }
  }

  Future<void> downloadFile(String url, String fileName) async {
    isOperationInProgress.value = true;
    operationMessage.value = 'Downloading file...';
    try {
      final response = await http.get(Uri.parse(url));
      final bytes = response.bodyBytes;

      // Direct download using FilePicker
      await FilePicker.platform.saveFile(
        fileName: fileName,
        type: fileName.toLowerCase().endsWith('.pdf')
            ? FileType.custom
            : FileType.image,
        allowedExtensions: fileName.toLowerCase().endsWith('.pdf')
            ? ['pdf']
            : null,
        bytes: bytes,
      );

      isOperationInProgress.value = false;

      AppSnackbar().show(
        title: 'Success',
        message: 'File ready to save or share!',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Download failed: $e',
        type: SnackType.error,
      );
      isOperationInProgress.value = false;
    }
  }

  // ══════════════════════════════════════════════════
  // RECEIPT ACTIONS
  // ══════════════════════════════════════════════════

  Future<void> uploadReceipt({bool useCamera = false}) async {
    final job = jobData.value;
    if (job == null) return;

    if (isJobFullyPaidAndCompleted) {
      AppSnackbar().show(
        title: "Error",
        message:
            "Changes have been disabled to maintain financial records integrity.",
        type: SnackType.error,
      );
      return;
    }

    try {
      if (useCamera) {
        final picked = await _picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 80,
        );
        if (picked == null) return;

        uploadingReceipt.value = true;
        final file = File(picked.path);
        final fileName = picked.name;
        final ts = DateTime.now().millisecondsSinceEpoch;
        final storePath = 'jobs/${job.id}/receipts/${ts}_$fileName';

        final ref = _storage.ref(storePath);
        await ref.putFile(file);
        final url = await ref.getDownloadURL();

        await _db.collection('jobs').doc(job.id).collection('receipts').add({
          'url': url,
          'fileName': fileName,
          'fileSize': await file.length(),
          'fileType': 'image/jpeg',
          'uploadedAt': FieldValue.serverTimestamp(),
          'uploadedByName': AppPreferences.getDisplayName() ?? 'Unknown',
        });
      } else {
        final result = await FilePicker.platform.pickFiles(
          type: FileType.custom,
          allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
          allowMultiple: true,
        );

        if (result == null || result.files.isEmpty) return;

        uploadingReceipt.value = true;
        for (final platformFile in result.files) {
          if (platformFile.path == null) continue;

          final file = File(platformFile.path!);
          final fileName = platformFile.name;
          final extension = platformFile.extension?.toLowerCase() ?? '';
          final fileType = extension == 'pdf'
              ? 'application/pdf'
              : 'image/jpeg';

          final ts = DateTime.now().millisecondsSinceEpoch;
          final storePath = 'jobs/${job.id}/receipts/${ts}_$fileName';

          final ref = _storage.ref(storePath);
          await ref.putFile(file);
          final url = await ref.getDownloadURL();

          await _db.collection('jobs').doc(job.id).collection('receipts').add({
            'url': url,
            'fileName': fileName,
            'fileSize': platformFile.size,
            'fileType': fileType,
            'uploadedAt': FieldValue.serverTimestamp(),
            'uploadedByName': AppPreferences.getDisplayName() ?? 'Unknown',
          });
        }
      }

      AppSnackbar().show(
        title: 'Uploaded',
        message: 'Receipts uploaded successfully!',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Upload failed: $e',
        type: SnackType.error,
      );
    } finally {
      uploadingReceipt.value = false;
    }
  }

  // ══════════════════════════════════════════════════
  // CLOUD FUNCTIONS (COMMUNICATION)
  // ══════════════════════════════════════════════════

  Future<void> bulkDownloadPhotos() async {
    final job = jobData.value;
    if (job == null) return;

    if (beforePhotos.isEmpty && afterPhotos.isEmpty && generalPhotos.isEmpty) {
      AppSnackbar().show(
        title: 'No Photos',
        message: 'There are no photos to download.',
        type: SnackType.warning,
      );
      return;
    }

    isOperationInProgress.value = true;
    operationMessage.value = 'Preparing ZIP archive...';
    try {
      AppSnackbar().show(
        title: 'Preparing ZIP',
        message: 'Packaging before/after photos into a ZIP...',
        type: SnackType.success,
      );

      final archive = Archive();

      // Download and add General Photos
      for (var photo in generalPhotos) {
        final url = photo['url'] as String? ?? '';
        final name =
            photo['fileName'] as String? ??
            'general_${DateTime.now().millisecondsSinceEpoch}.jpg';
        try {
          final resp = await http.get(Uri.parse(url));
          if (resp.statusCode == 200) {
            final file = ArchiveFile(
              'General_Photos/$name',
              resp.bodyBytes.length,
              resp.bodyBytes,
            );
            archive.addFile(file);
          }
        } catch (_) {}
      }

      // Download and add Before Photos
      for (var photo in beforePhotos) {
        final url = photo['url'] as String? ?? '';
        final name =
            photo['fileName'] as String? ??
            'before_${DateTime.now().millisecondsSinceEpoch}.jpg';
        try {
          final resp = await http.get(Uri.parse(url));
          if (resp.statusCode == 200) {
            final file = ArchiveFile(
              'Before_Photos/$name',
              resp.bodyBytes.length,
              resp.bodyBytes,
            );
            archive.addFile(file);
          }
        } catch (_) {}
      }

      // Download and add After Photos
      for (var photo in afterPhotos) {
        final url = photo['url'] as String? ?? '';
        final name =
            photo['fileName'] as String? ??
            'after_${DateTime.now().millisecondsSinceEpoch}.jpg';
        try {
          final resp = await http.get(Uri.parse(url));
          if (resp.statusCode == 200) {
            final file = ArchiveFile(
              'After_Photos/$name',
              resp.bodyBytes.length,
              resp.bodyBytes,
            );
            archive.addFile(file);
          }
        } catch (_) {}
      }

      final zipEncoder = ZipEncoder();
      final zipData = zipEncoder.encode(archive);
      if (zipData == null) return;

      final jobTitle = job.title.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_');
      // Direct download using FilePicker
      await FilePicker.platform.saveFile(
        fileName: 'Job_${job.id.substring(0, 5)}_$jobTitle.zip',
        type: FileType.custom,
        allowedExtensions: ['zip'],
        bytes: Uint8List.fromList(zipData),
      );

      isOperationInProgress.value = false;

      AppSnackbar().show(
        title: 'Success',
        message: 'ZIP file generated successfully!',
        type: SnackType.success,
      );
    } catch (e) {
      isOperationInProgress.value = false;
      rethrow;
    }
  }

  /// Recursively sanitizes data for Cloud Functions, converting DateTime and Timestamp to ISO strings.
  dynamic _sanitizeData(dynamic value) {
    if (value is DateTime) {
      return value.toIso8601String();
    } else if (value is Timestamp) {
      return value.toDate().toIso8601String();
    } else if (value is Map) {
      final sanitizedMap = <String, dynamic>{};
      value.forEach((k, v) {
        sanitizedMap[k.toString()] = _sanitizeData(v);
      });
      return sanitizedMap;
    } else if (value is List) {
      return value.map((e) => _sanitizeData(e)).toList();
    }
    return value;
  }

  /// Resend the quotation from the Pricing tab (works in Waiting / Declined /
  /// Accepted states). Saves any pending edits first so the customer gets
  /// the latest line items, then sends via the quotation cloud functions.
  Future<void> resendQuotation() async {
    await sendQuotation();
  }

  Future<void> sendQuotation() async {
    final job = jobData.value;
    if (job == null || isSendingQuote.value) return;

    if (activeQuoteTasks.isEmpty) {
      AppSnackbar().show(
        title: "Warning",
        message: "Please add line items before sending the quote",
        type: SnackType.warning,
      );
      return;
    }

    if (isJobFullyPaidAndCompleted) {
      AppSnackbar().show(
        title: "Error",
        message: "Quotations cannot be sent for completed jobs.",
        type: SnackType.error,
      );
      return;
    }

    if (isRecurringInstance) {
      AppSnackbar().show(
        title: "Error",
        message: "Cannot send quotation for recurring job instances.",
        type: SnackType.error,
      );
      return;
    }

    SendingQuoteProgressDialog.show(
      title: 'Sending Quote',
      message:
          'Please wait, sending quotation to customer. This may take a few moments...',
    );

    isSendingQuote.value = true;
    try {
      if (hasUnsavedChanges.value) {
        // Do not write the legacy 'sendQuote' flag, we send directly below
        _unsavedFields.remove('sendQuote');
        final saved = await saveUnsavedChanges(showSnackbar: false);
        if (!saved) {
          return;
        }
      }

      final currentJob = jobData.value ?? job;
      final custId = currentJob.customerId.trim();
      if (custId.isEmpty) {
        throw 'Customer ID is required to send the quotation.';
      }

      // Always fetch fresh customer document from Firestore (matches Web app)
      final customerDoc = await _db.collection('customers').doc(custId).get();
      if (!customerDoc.exists || customerDoc.data() == null) {
        throw 'Customer not found in the database.';
      }
      final Map<String, dynamic> resolvedCustomer = {
        'id': customerDoc.id,
        ...customerDoc.data()!,
      };
      customerData.value = resolvedCustomer;

      // Always resolve fresh tenant data (matches Web app)
      final tid = (tenantId.isNotEmpty ? tenantId : currentJob.tenantId).trim();
      Map<String, dynamic> resolvedTenant = Map<String, dynamic>.from(
        tenantData,
      );
      if (resolvedTenant.isEmpty && tid.isNotEmpty) {
        final tDoc = await _db.collection('tenants').doc(tid).get();
        if (tDoc.exists && tDoc.data() != null) {
          resolvedTenant = {'id': tDoc.id, ...tDoc.data()!};
          tenantData.value = resolvedTenant;
        }
      }
      if (resolvedTenant.isNotEmpty &&
          (resolvedTenant['id'] == null ||
              resolvedTenant['id'].toString().isEmpty)) {
        resolvedTenant['id'] = tid;
      }

      final int validityDays =
          int.tryParse(
            resolvedTenant['quoteValidityDays']?.toString() ?? '30',
          ) ??
          30;
      final validUntil = DateTime.now().add(Duration(days: validityDays));

      // Handle Communication Preferences matching web logic
      bool shouldSendEmail = true;
      bool shouldSendSMS = false;

      final prefs = resolvedTenant['communicationPreferences'];
      if (prefs is Map && prefs['quote'] is Map) {
        final quotePrefs = prefs['quote'];
        shouldSendEmail = quotePrefs['email'] ?? true;
        shouldSendSMS = quotePrefs['sms'] ?? false;
      }

      if (!shouldSendEmail && !shouldSendSMS) {
        throw 'No communication method enabled for quotes. Check Profile settings.';
      }

      final customerPhone =
          (resolvedCustomer['phone'] ?? resolvedCustomer['phoneNumber'] ?? '')
              .toString()
              .trim();
      final credits =
          int.tryParse(resolvedTenant['credits']?.toString() ?? '0') ?? 0;

      // Normalize UK phone number to E.164 (+44...) required by Cloud Function
      String formatUkPhoneForSMS(String phone) {
        String cleaned = phone.trim().replaceAll(RegExp(r'[\s\-()]'), '');
        if (cleaned.startsWith('07') && cleaned.length == 11) {
          cleaned = '+44${cleaned.substring(1)}';
        } else if (cleaned.startsWith('447') && cleaned.length == 12) {
          cleaned = '+$cleaned';
        } else if (cleaned.startsWith('7') && cleaned.length == 10) {
          cleaned = '+44$cleaned';
        }
        return cleaned;
      }

      final normalizedCustomerPhone = formatUkPhoneForSMS(customerPhone);

      if (shouldSendSMS && customerPhone.isEmpty) {
        shouldSendSMS = false;
        AppSnackbar().show(
          title: "Warning",
          message: "Customer phone missing. Sending via email only.",
          type: SnackType.warning,
        );
      }
      if (shouldSendSMS && credits < 1) {
        shouldSendSMS = false;
        AppSnackbar().show(
          title: "Warning",
          message: "Insufficient SMS credits. Sending via email only.",
          type: SnackType.warning,
        );
      }

      final customerEmail = (resolvedCustomer['email'] ?? '').toString().trim();
      if (shouldSendEmail && customerEmail.isEmpty) {
        throw 'Customer email is required to send the quotation via email.';
      }

      if (!shouldSendEmail && !shouldSendSMS) {
        throw 'Unable to send quotation. Check customer contact info and SMS credits.';
      }

      final jobMap = currentJob.toMap();
      jobMap['id'] = currentJob.id;
      jobMap['jobid'] = currentJob.id;

      final String baseUrl = ApiConfig.webUrl.endsWith('/')
          ? ApiConfig.webUrl
          : '${ApiConfig.webUrl}/';

      final tasksToSend = activeQuoteTasks;
      jobMap['tasks'] = tasksToSend;
      jobMap['employeeTasks'] = tasksToSend;
      jobMap['totalAmount'] = totalAmount;

      // Ensure customerData contains both phoneNumber and phone formatted in E.164 (+44...)
      final Map<String, dynamic> customerDataForFunctions =
          Map<String, dynamic>.from(resolvedCustomer);
      customerDataForFunctions['phoneNumber'] = normalizedCustomerPhone;
      customerDataForFunctions['phone'] = normalizedCustomerPhone;
      if (customerDataForFunctions['fullName'] == null ||
          customerDataForFunctions['fullName'].toString().trim().isEmpty) {
        customerDataForFunctions['fullName'] =
            resolvedCustomer['name'] ?? currentJob.customerName;
      }

      final payload = _sanitizeData({
        'job': jobMap,
        'tasks': tasksToSend,
        'tenant': resolvedTenant,
        'tenantData': resolvedTenant,
        'customerData': customerDataForFunctions,
        'acceptLink': '${baseUrl}accept-quotation/${currentJob.id}',
        'rejectLink': '${baseUrl}reject-quotation/${currentJob.id}',
        'validUntil': validUntil.toIso8601String(),
        'notes': currentJob.customerNotes,
        'communicationMethod': {'email': shouldSendEmail, 'sms': shouldSendSMS},
      });

      final List<String> successfulMethods = [];
      String? sendErrorMessage;

      if (shouldSendEmail) {
        try {
          final res = await FirebaseFunctions.instance
              .httpsCallable('sendQuotationEmail')
              .call(payload);
          final data = res.data;
          if (data is Map &&
              (data['success'] == false ||
                  (data['error'] != null &&
                      data['error'].toString().isNotEmpty))) {
            sendErrorMessage =
                data['message']?.toString() ?? data['error']?.toString();
            debugPrint('sendQuotation Email failure response: $data');
          } else {
            successfulMethods.add('Email');
          }
        } on FirebaseFunctionsException catch (ffe) {
          debugPrint(
            'sendQuotation Email exception: code=${ffe.code}, message=${ffe.message}',
          );
          sendErrorMessage = ffe.message ?? 'Failed to send Email quotation';
        } catch (err) {
          debugPrint('sendQuotation Email error: $err');
          sendErrorMessage = err.toString();
        }
      }

      if (shouldSendSMS) {
        try {
          final res = await FirebaseFunctions.instance
              .httpsCallable('sendQuotationSMS')
              .call(payload);
          final data = res.data;
          if (data is Map &&
              (data['success'] == false ||
                  (data['error'] != null &&
                      data['error'].toString().isNotEmpty))) {
            final errMsg =
                data['message']?.toString() ?? data['error']?.toString();
            debugPrint('sendQuotation SMS failure response: $data');
            if (successfulMethods.isEmpty) {
              sendErrorMessage = errMsg;
            }
          } else {
            successfulMethods.add('SMS');
          }
        } on FirebaseFunctionsException catch (ffe) {
          debugPrint(
            'sendQuotation SMS exception: code=${ffe.code}, message=${ffe.message}',
          );
          if (successfulMethods.isEmpty) {
            sendErrorMessage =
                (ffe.message == 'INTERNAL' || ffe.code == 'internal')
                ? 'SMS service is currently unavailable. Please verify customer phone or send via Email.'
                : (ffe.message ?? 'Failed to send SMS quotation');
          }
        } catch (err) {
          debugPrint('sendQuotation SMS error: $err');
          if (successfulMethods.isEmpty) {
            sendErrorMessage = err.toString();
          }
        }
      }

      if (successfulMethods.isNotEmpty) {
        quotationSent.value = true;

        // Automatically update job status to 'waiting' when quote is sent (matches Web)
        try {
          await _db.collection('jobs').doc(currentJob.id).update({
            'status': 'waiting',
            'hasQuote': true,
            'quoteMode': 'send',
            'rejectionReason': '',
            'acceptedByClient': false,
            'sendQuote': FieldValue.delete(),
            'updatedAt': FieldValue.serverTimestamp(),
          });
          final updated = currentJob.copyWith(
            status: 'waiting',
            hasQuote: true,
            quoteMode: 'send',
            rejectionReason: '',
            acceptedByClient: false,
            sendQuote: false,
          );
          jobData.value = updated;
          jobData.refresh();
        } catch (_) {}

        AppSnackbar().show(
          title: 'Success',
          message: 'Quotation sent via ${successfulMethods.join(' & ')}!',
          type: SnackType.success,
        );
      } else {
        AppSnackbar().show(
          title: 'Error',
          message: sendErrorMessage != null && sendErrorMessage.isNotEmpty
              ? sendErrorMessage
              : 'Failed to send quotation.',
          type: SnackType.error,
        );
      }
    } catch (e) {
      debugPrint('sendQuotation error: $e');
      final msg = e.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
      AppSnackbar().show(
        title: 'Error',
        message: msg.isNotEmpty
            ? msg
            : 'Failed to send quotation. Please try again.',
        type: SnackType.error,
      );
    } finally {
      isSendingQuote.value = false;
      SendingQuoteProgressDialog.hide();
    }
  }

  /// True if completed job is awaiting invoice issuance before Xero sync (F10)
  bool get shouldShowAwaitingIssuanceNotice {
    final job = jobData.value;
    if (job == null || job.status.toLowerCase() != 'completed') return false;
    final accounting = tenantData['accountingIntegration'] as Map?;
    final bool isXeroConnected = accounting?['connected'] == true;
    final bool autoSync = accounting?['autoSync'] == true;
    final autoSet = tenantData['automationSettings'] as Map?;
    final bool autoSendEnabled = autoSet?['sendInvoiceOnComplete'] != false;
    return isXeroConnected && autoSync && !autoSendEnabled;
  }

  /// Called right after a job is marked as completed.
  /// Re-fetches tenant settings (they may have changed since the screen
  /// was opened) and triggers the `sendInvoiceEmail` cloud function when
  /// "Send invoice on job completion" is enabled.
  ///
  Future<void> _autoSendInvoiceOnComplete() async {
    try {
      await _fetchTenant();
      final autoSet = tenantData['automationSettings'] as Map?;
      // Missing value is treated as enabled (matches Profile settings default)
      final bool enabled = autoSet?['sendInvoiceOnComplete'] != false;
      if (!enabled) {
        final accounting = tenantData['accountingIntegration'] as Map?;
        final bool isXeroConnected = accounting?['connected'] == true;
        final bool autoSync = accounting?['autoSync'] == true;
        if (isXeroConnected && autoSync) {
          AppSnackbar().show(
            title: 'Awaiting Invoice Issuance',
            message:
                'Job completed. Issue or send the invoice to trigger Xero sync.',
            type: SnackType.info,
          );
        }
        return;
      }
      await sendInvoiceCloudFn(isAutoSend: true);
    } catch (e) {
      debugPrint('Auto-send invoice on complete failed: $e');
    }
  }

  String _friendlyInvoiceError(Object e) {
    if (e is FirebaseFunctionsException) {
      final msg = (e.message ?? '').trim();
      if (msg.isNotEmpty &&
          msg.toUpperCase() != 'INTERNAL' &&
          msg.length < 120) {
        return msg;
      }
      switch (e.code) {
        case 'unavailable':
        case 'deadline-exceeded':
          return 'Network issue. Please check your connection and try again.';
        case 'permission-denied':
        case 'unauthenticated':
          return 'You do not have permission to send this invoice.';
        default:
          return 'Could not send the invoice. Please try again.';
      }
    }
    final raw = e.toString().replaceFirst('Exception: ', '').trim();
    if (raw.length < 120 && !raw.contains('#0')) return raw;
    return 'Could not send the invoice. Please try again.';
  }

  Future<void> sendInvoiceCloudFn({
    bool isAutoSend = false,
    bool showSnackbar = true,
  }) async {
    final job = jobData.value;
    if (job == null || isSendingInvoice.value) return;

    isSendingInvoice.value = true;
    try {
      // Ensure tenant data is loaded
      if (tenantData.isEmpty) {
        await _fetchTenant();
      }

      // 1. Ensure customer data is loaded with ID
      if (customerData.isEmpty && job.customerId.isNotEmpty) {
        await _fetchCustomer(job.customerId);
      }

      final Map<String, dynamic> resolvedCustomer = customerData.isNotEmpty
          ? Map<String, dynamic>.from(customerData)
          : {};

      // Ensure ID is present for Cloud Functions
      if (!resolvedCustomer.containsKey('id') && job.customerId.isNotEmpty) {
        resolvedCustomer['id'] = job.customerId;
      }

      final String custName =
          resolvedCustomer['fullName'] ??
          resolvedCustomer['name'] ??
          job.customerName;

      if (custName.isNotEmpty) {
        resolvedCustomer['fullName'] = custName;
        resolvedCustomer['name'] = custName;
      } else {
        resolvedCustomer['fullName'] = 'Customer';
        resolvedCustomer['name'] = 'Customer';
      }

      resolvedCustomer['email'] = resolvedCustomer['email'] ?? '';
      resolvedCustomer['phone'] =
          resolvedCustomer['phone'] ?? resolvedCustomer['phoneNumber'] ?? '';
      resolvedCustomer['address'] =
          resolvedCustomer['address'] ?? job.customerAddress;

      // 2. Calculate invoice amounts and type
      double amountForPaymentLink = remainingAmount;
      String invoiceType = 'full';

      if (job.paymentTerms.startsWith("deposit_")) {
        if (amountPaid == 0) {
          invoiceType = 'deposit';
          final depositPercentage = job.paymentTerms == "deposit_10"
              ? 0.10
              : 0.50;
          amountForPaymentLink = totalAmount * depositPercentage;
        } else {
          invoiceType = 'final';
          amountForPaymentLink = remainingAmount;
        }
      }

      // 3. Handle Communication Preferences
      // Default to email only if preferences are missing
      bool sendEmail = true;
      bool sendSMS = false;

      final prefs = tenantData['communicationPreferences'];
      if (prefs != null) {
        final invPrefs = prefs['invoice'];
        if (invPrefs != null) {
          sendEmail = invPrefs['email'] ?? true;
          sendSMS = invPrefs['sms'] ?? false;
        }
      }

      // Validate prerequisites
      if (sendSMS) {
        final phone = resolvedCustomer['phone'] as String?;
        final credits =
            int.tryParse(tenantData['credits']?.toString() ?? '0') ?? 0;
        if (phone == null || phone.isEmpty || credits < 1) {
          sendSMS = false;
        }
      }

      if (sendEmail && (resolvedCustomer['email'] as String).isEmpty) {
        sendEmail = false;
      }

      if (!sendEmail && !sendSMS) {
        throw Exception(
          isAutoSend
              ? "Job completed, but the invoice was not sent: customer has no email or phone."
              : "No valid communication method (email/sms) available for this customer.",
        );
      }

      // 4. Create Payment Link if applicable
      String? paymentLinkUrl;
      final allowedMethods = job.allowedPaymentMethods ?? [];
      final bool isOnlinePaymentAllowed =
          allowedMethods.contains('bank_transfer') ||
          allowedMethods.contains('online_payment') ||
          allowedMethods.contains('card_payment');
      final stripe = tenantData['stripe'] as Map<String, dynamic>?;
      final bool isStripeConnected =
          (stripe != null &&
              (stripe['payoutsEnabled'] == true ||
                  stripe['chargesEnabled'] == true ||
                  (stripe['accountId'] != null &&
                      stripe['accountId'].toString().isNotEmpty))) ||
          tenantData['isStripeConnected'] == true;

      final String effectiveTenantId =
          (job.tenantId.isNotEmpty
                  ? job.tenantId
                  : (tenantData['id']?.toString().isNotEmpty == true
                        ? tenantData['id'].toString()
                        : tenantId))
              .trim();
      final double cleanAmount = double.parse(
        amountForPaymentLink.clamp(0.0, 9999999.0).toStringAsFixed(2),
      );
      final String recordId = job.id.trim();
      final String jobTitle = job.title.trim();
      final String description = jobTitle.isNotEmpty
          ? 'Payment for Job: $jobTitle'
          : (job.jobReference.isNotEmpty
                ? 'Payment for Job ${job.jobReference}'
                : 'Payment for Job: $recordId');

      if (isOnlinePaymentAllowed &&
          isStripeConnected &&
          effectiveTenantId.isNotEmpty &&
          recordId.isNotEmpty &&
          cleanAmount >= 0.50) {
        final Map<String, dynamic> paymentLinkPayload = {
          'tenantId': effectiveTenantId,
          'amount': cleanAmount,
          'description': description,
          'recordId': recordId,
          'recordType': 'job',
        };

        // 1. Try Firebase callable first (native SDK handles auth and active project)
        try {
          debugPrint(
            "Invoking createConnectPaymentLink callable with payload: $paymentLinkPayload",
          );
          final callable = FirebaseFunctions.instance.httpsCallable(
            'createConnectPaymentLink',
          );
          final res = await callable.call(paymentLinkPayload);
          debugPrint("createConnectPaymentLink callable response: ${res.data}");
          if (res.data != null) {
            if (res.data is Map) {
              final map = res.data as Map;
              paymentLinkUrl =
                  (map['url'] ??
                          map['paymentLink'] ??
                          map['data']?['url'] ??
                          map['result']?['url'])
                      ?.toString();
            } else if (res.data is String &&
                res.data.toString().startsWith('http')) {
              paymentLinkUrl = res.data.toString();
            }
          }
        } catch (e) {
          debugPrint("Payment link callable error: $e");
        }

        // 2. Fallback to HTTP POST
        if (paymentLinkUrl == null || paymentLinkUrl.isEmpty) {
          try {
            final user = FirebaseAuth.instance.currentUser;
            final token = await user?.getIdToken();
            final headers = <String, String>{
              'Content-Type': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            };
            final linkResp = await http.post(
              Uri.parse(ApiConfig.createConnectPaymentLinkUrl),
              headers: headers,
              body: jsonEncode({'data': paymentLinkPayload}),
            );

            debugPrint(
              "Payment link HTTP fallback status: ${linkResp.statusCode}, body: ${linkResp.body}",
            );

            if (linkResp.statusCode == 200) {
              final linkData = jsonDecode(linkResp.body);
              if (linkData is Map) {
                final resultObj =
                    linkData['result'] ?? linkData['data'] ?? linkData;
                if (resultObj is Map) {
                  paymentLinkUrl =
                      (resultObj['url'] ??
                              resultObj['paymentLink'] ??
                              resultObj['data']?['url'])
                          ?.toString();
                } else if (resultObj is String &&
                    resultObj.startsWith('http')) {
                  paymentLinkUrl = resultObj;
                }
              }
            }
          } catch (e) {
            debugPrint("Payment link HTTP fallback error: $e");
          }
        }
      }

      // 5. Prepare Payload
      final Map<String, dynamic> jobMap = Map<String, dynamic>.from(
        job.toMap(),
      );
      jobMap['id'] = job.id;
      if (paymentLinkUrl != null && paymentLinkUrl.isNotEmpty) {
        jobMap['paymentLink'] = paymentLinkUrl;
      }
      if (isAutoSend) {
        // Local job may not yet reflect the new status from Firestore
        jobMap['status'] = 'completed';
        jobMap['completedAt'] ??= DateTime.now();
      }

      final invoiceData = _sanitizeData({
        'job': jobMap,
        'tasks': jobTasks,
        'tenantData': {...tenantData, 'id': effectiveTenantId},
        'invoiceType': invoiceType,
        'customerData': resolvedCustomer,
        'paymentLink': paymentLinkUrl,
        'frontendUrl': ApiConfig.webUrl,
        'communicationMethod': {'email': sendEmail, 'sms': sendSMS},
      });

      // 6. Send via Cloud Functions
      final List<Future<void>> sendPromises = [];

      if (sendEmail) {
        sendPromises.add(
          FirebaseFunctions.instance
              .httpsCallable('sendInvoiceEmail')
              .call(invoiceData),
        );
      }

      if (sendSMS) {
        sendPromises.add(
          FirebaseFunctions.instance
              .httpsCallable('sendInvoiceSMS')
              .call(invoiceData),
        );
      }

      await Future.wait(sendPromises);

      // 7. Update Job Status
      invoiceSent.value = true;
      final updateData = <String, dynamic>{
        'invoiceSent': true,
        'invoiceSentAt': FieldValue.serverTimestamp(),
      };
      if (paymentLinkUrl != null && paymentLinkUrl.isNotEmpty) {
        updateData['paymentLink'] = paymentLinkUrl;
      }
      await _db.collection('jobs').doc(job.id).update(updateData);

      if (showSnackbar) {
        AppSnackbar().show(
          title: 'Invoice Sent',
          message: isAutoSend
              ? 'Invoice sent to the customer automatically.'
              : 'Invoice sent successfully!',
          type: SnackType.success,
        );
      }
    } catch (e) {
      debugPrint('sendInvoiceCloudFn error: $e');
      if (showSnackbar) {
        AppSnackbar().show(
          title: 'Invoice Not Sent',
          message: _friendlyInvoiceError(e),
          type: isAutoSend ? SnackType.warning : SnackType.error,
        );
      }
    } finally {
      isSendingInvoice.value = false;
    }
  }

  Future<void> resendReceiptEmail(String receiptNumber) async {
    final job = jobData.value;
    if (job == null) return;

    resendingReceiptId.value = receiptNumber;
    isResendingReceipt.value = true;
    try {
      final result = await FirebaseFunctions.instance
          .httpsCallable('resendReceipt')
          .call({'jobId': job.id, 'receiptNumber': receiptNumber});

      if (result.data['success'] == true) {
        AppSnackbar().show(
          title: 'Sent',
          message: 'Receipt resent successfully!',
          type: SnackType.success,
        );
      }
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to resend receipt: $e',
        type: SnackType.error,
      );
    } finally {
      isResendingReceipt.value = false;
      resendingReceiptId.value = '';
    }
  }

  Future<void> sendPaymentReminderSMS() async {
    final job = jobData.value;
    if (job == null) return;

    try {
      await FirebaseFunctions.instance
          .httpsCallable('sendPaymentReminderSMS')
          .call({'jobId': job.id, 'tenantId': tenantId});

      AppSnackbar().show(
        title: 'Sent',
        message: 'Payment reminder SMS sent!',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to send reminder: $e',
        type: SnackType.error,
      );
    }
  }

  Future<void> deleteReceipt(Map<String, dynamic> receipt) async {
    final job = jobData.value;
    if (job == null) return;

    if (isJobFullyPaidAndCompleted) {
      AppSnackbar().show(
        title: "Error",
        message:
            "Changes have been disabled to maintain financial records integrity.",
        type: SnackType.error,
      );
      return;
    }

    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Delete Receipt'),
        content: const Text('Are you sure you want to delete this receipt?'),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Get.back(result: true),
            child: const Text('Delete', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      try {
        await _storage.refFromURL(receipt['url']).delete();
      } catch (_) {}
      await _db
          .collection('jobs')
          .doc(job.id)
          .collection('receipts')
          .doc(receipt['id'])
          .delete();
      AppSnackbar().show(
        title: 'Deleted',
        message: 'Receipt deleted.',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to delete receipt.',
        type: SnackType.error,
      );
    }
  }

  Future<void> generateQuotePDF() async {
    final job = jobData.value;
    if (job == null) return;

    // Auto-confirm if currently waiting
    if (job.status.toLowerCase() == 'waiting') {
      await updateStatus('confirmed');
    }

    isDownloadingQuote.value = true;
    try {
      final customer = customerData;
      final tenant = tenantData;

      final customerName = _cleanPdfText(
        (customer['fullName'] ??
                customer['name'] ??
                job.customerName ??
                "Customer")
            .toString(),
      );
      final customerAddress = _cleanPdfText(
        (job.propertyAddress.isNotEmpty
                ? job.propertyAddress
                : (customer['address'] ?? job.customerAddress ?? ""))
            .toString(),
      );
      final customerPhone = _cleanPdfText(
        (customer['phoneNumber'] ?? customer['phone'] ?? "").toString(),
      );
      final customerEmail = _cleanPdfText((customer['email'] ?? "").toString());

      final businessName = _cleanPdfText(
        (tenant['businessName'] ?? "Business").toString(),
      );
      String businessAddress = "";
      final rawAddress = tenant['address'];
      if (rawAddress is Map) {
        final parts =
            [
                  rawAddress['street'],
                  rawAddress['city'],
                  rawAddress['state'],
                  rawAddress['zipCode'],
                  rawAddress['country'],
                ]
                .where((p) => p != null && p.toString().trim().isNotEmpty)
                .map((p) => _cleanPdfText(p.toString().trim()))
                .toList();
        businessAddress = parts.join(', ');
      } else if (rawAddress is String) {
        businessAddress = _cleanPdfText(rawAddress);
      }
      final businessPhone = _cleanPdfText(
        (tenant['phoneNumber'] ?? tenant['phone'] ?? "").toString(),
      );
      final businessEmail = _cleanPdfText((tenant['email'] ?? "").toString());

      final vatMeta = getJobVatMeta();
      final bool isCustomerVatExempt =
          customer['vatExempt'] == true ||
          rawJobData['customerVatExempt'] == true ||
          job.customerVatExempt == true;
      final bool vatEnabled =
          (vatMeta['vatEnabled'] == true) && !isCustomerVatExempt;
      final vatSnapshotNumber =
          (vatMeta['vatNumber'] ?? tenant['vatSettings']?['vatNumber'] ?? "")
              .toString()
              .trim();

      // Tasks
      final activeTasks = activeQuoteTasks;

      // Grouping
      final rawLineItemGroups = job.lineItemGroups;
      final groupMap = <String, String>{};
      if (rawLineItemGroups.isNotEmpty) {
        for (var g in rawLineItemGroups) {
          if (g is Map) {
            final gid = (g['id'] ?? '').toString().trim();
            final gname = (g['name'] ?? '').toString().trim();
            if (gid.isNotEmpty && gname.isNotEmpty) {
              groupMap[gid] = gname;
            }
          }
        }
      }

      final List<Map<String, dynamic>> displayTasks = [];
      if (groupMap.isNotEmpty) {
        final Set<int> addedIndices = {};
        for (var group in rawLineItemGroups) {
          if (group is! Map) continue;
          final gid = (group['id'] ?? '').toString().trim();
          final gname = (group['name'] ?? '').toString().trim();
          for (int i = 0; i < activeTasks.length; i++) {
            if (addedIndices.contains(i)) continue;
            final t = activeTasks[i];
            final tGid = (t['groupId'] ?? '').toString().trim();
            final tCat = (t['category'] ?? '').toString().trim();
            if ((gid.isNotEmpty && tGid == gid) ||
                (gname.isNotEmpty &&
                    (tGid.toLowerCase() == gname.toLowerCase() ||
                        tCat.toLowerCase() == gname.toLowerCase()))) {
              displayTasks.add({...t, '_resolvedGroupName': gname});
              addedIndices.add(i);
            }
          }
        }
        for (int i = 0; i < activeTasks.length; i++) {
          if (!addedIndices.contains(i)) {
            displayTasks.add({...activeTasks[i], '_resolvedGroupName': ''});
          }
        }
      } else {
        for (var t in activeTasks) {
          displayTasks.add({...t, '_resolvedGroupName': ''});
        }
      }

      // Financials
      final vatData = calculateJobVATBreakdown(tasks: activeTasks);
      final bool hasVat =
          vatEnabled &&
          vatData != null &&
          ((vatData['vat'] as num?)?.toDouble() ?? 0.0) > 0;

      double subtotalNet = 0.0;
      double discountAmount = 0.0;
      double vatAmount = 0.0;
      double totalValue = 0.0;
      final double discountValue = job.discountValue ?? 0.0;
      final String discountType = job.discountType == 'fixed'
          ? 'fixed'
          : 'percent';

      if (hasVat) {
        subtotalNet = (vatData['rawNet'] as num).toDouble();
        discountAmount = (vatData['discountAmount'] as num).toDouble();
        vatAmount = (vatData['vat'] as num).toDouble();
        totalValue = (vatData['gross'] as num).toDouble();
      } else {
        final tasksSum = activeTasks.fold<double>(0.0, (acc, item) {
          final price = item['price'] is String
              ? (double.tryParse(item['price']) ?? 0.0)
              : (item['price'] as num? ?? 0).toDouble();
          final qty = _asDouble(item['quantity'], fallback: 1.0);
          return acc + (price * qty);
        });
        subtotalNet = activeTasks.isNotEmpty
            ? tasksSum
            : (job.totalAmount > 0 ? job.totalAmount : tasksSum);

        if (discountValue > 0) {
          if (discountType == 'percent' || discountType == 'percentage') {
            discountAmount = subtotalNet * (discountValue / 100);
          } else {
            discountAmount = discountValue;
          }
        }
        totalValue = (subtotalNet - discountAmount).clamp(0.0, double.infinity);
        vatAmount = 0.0;
      }
      totalValue = calculateQuoteTotal(activeTasks);

      int depositPct = 0;
      if (job.paymentTerms.startsWith('deposit_')) {
        final pctStr = job.paymentTerms.replaceAll('deposit_', '');
        depositPct = int.tryParse(pctStr) ?? 0;
      }
      final double depositAmount = totalValue * (depositPct / 100.0);
      final double remainingAmount = totalValue - depositAmount;

      final pdfTheme = await _getPdfTheme();
      final pdf = pw.Document(theme: pdfTheme);
      final logo = await _getImage(tenant['logoUrl']);

      final primaryBlue = PdfColor.fromInt(0xFF2563EB);
      final lightBlueBg = PdfColor.fromInt(0xFFEFF6FF);
      final strokeBlue = PdfColor.fromInt(0xFFDBEAFE);
      final textDark = PdfColor.fromInt(0xFF0F172A);
      final textGrey = PdfColor.fromInt(0xFF64748B);
      final borderGrey = PdfColor.fromInt(0xFFE2E8F0);
      final purpleBg = PdfColor.fromInt(0xFFF3E8FF);
      final purpleText = PdfColor.fromInt(0xFF7E22CE);

      final rawTerms =
          (rawJobData['quoteTerms'] ?? job.termsVersionId)?.toString() ?? '';
      final termsText = _cleanPdfText(
        rawTerms.isNotEmpty
            ? rawTerms
            : ((tenant['termsAndConditions'] != null &&
                      tenant['termsAndConditions'].toString().isNotEmpty)
                  ? tenant['termsAndConditions'].toString()
                  : ((tenant['quoteTerms'] != null &&
                            tenant['quoteTerms'].toString().isNotEmpty)
                        ? tenant['quoteTerms'].toString()
                        : "A standard Terms and Conditions agreement includes the following core content: Acceptable Use & User Guidelines: Defines permitted and prohibited behaviors, setting out exactly what a user can and cannot do on your platform. Intellectual Property: Protects your copyrights, trademarks, and trade secrets, clarifying that all platform content belongs to you. Limitation of Liability & Warranty Disclaimers: Disclaims responsibility for specific damages and limits the financial or legal responsibility of the business if something goes wrong. Account Termination: Explains the conditions under which the business can suspend or terminate user accounts for violating the guidelines. Governing Law: States which region's or country's laws will apply if a legal dispute arises. Payment & Refund Terms: Applicable if the website or app involves subscriptions, sales, or digital products. Changes to Terms: Reserves the business's right to update or modify th")),
      );

      pdf.addPage(
        pw.MultiPage(
          theme: pdfTheme,
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          header: (context) {
            return pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Row(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        if (logo != null)
                          pw.Container(
                            width: 44,
                            height: 44,
                            margin: const pw.EdgeInsets.only(right: 12),
                            child: pw.ClipRRect(
                              horizontalRadius: 6,
                              verticalRadius: 6,
                              child: pw.Image(logo, fit: pw.BoxFit.cover),
                            ),
                          ),
                        pw.Column(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              businessName,
                              style: pw.TextStyle(
                                fontSize: 15,
                                fontWeight: pw.FontWeight.bold,
                                color: textDark,
                              ),
                            ),
                            if (businessAddress.isNotEmpty) ...[
                              pw.SizedBox(height: 2),
                              pw.Text(
                                businessAddress,
                                style: pw.TextStyle(
                                  fontSize: 8,
                                  color: textGrey,
                                ),
                              ),
                            ],
                            if (businessPhone.isNotEmpty) ...[
                              pw.SizedBox(height: 1),
                              pw.Text(
                                "Phone: $businessPhone",
                                style: pw.TextStyle(
                                  fontSize: 8,
                                  color: textGrey,
                                ),
                              ),
                            ],
                            if (businessEmail.isNotEmpty) ...[
                              pw.SizedBox(height: 1),
                              pw.Text(
                                "Email: $businessEmail",
                                style: pw.TextStyle(
                                  fontSize: 8,
                                  color: textGrey,
                                ),
                              ),
                            ],
                            if (hasVat && vatSnapshotNumber.isNotEmpty) ...[
                              pw.SizedBox(height: 1),
                              pw.Text(
                                "VAT Reg No: $vatSnapshotNumber",
                                style: pw.TextStyle(
                                  fontSize: 8,
                                  color: textGrey,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          "QUOTATION",
                          style: pw.TextStyle(
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
                            color: primaryBlue,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        _pdfInfoRow(
                          "Quote #:",
                          job.jobReference.isNotEmpty
                              ? job.jobReference
                              : job.id.substring(0, 8).toUpperCase(),
                        ),
                        _pdfInfoRow(
                          "Date:",
                          DateFormat(
                            'dd/MM/yyyy',
                          ).format(job.createdAt ?? DateTime.now()),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: pw.BoxDecoration(
                            color: lightBlueBg,
                            borderRadius: const pw.BorderRadius.all(
                              pw.Radius.circular(12),
                            ),
                            border: pw.Border.all(color: strokeBlue),
                          ),
                          child: pw.Row(
                            mainAxisSize: pw.MainAxisSize.min,
                            children: [
                              pw.Container(
                                width: 5,
                                height: 5,
                                decoration: pw.BoxDecoration(
                                  color: primaryBlue,
                                  shape: pw.BoxShape.circle,
                                ),
                              ),
                              pw.SizedBox(width: 4),
                              pw.Text(
                                "Valid quotation",
                                style: pw.TextStyle(
                                  fontSize: 8,
                                  fontWeight: pw.FontWeight.bold,
                                  color: primaryBlue,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                pw.SizedBox(height: 14),
              ],
            );
          },
          footer: (context) {
            final footerName = businessName.isNotEmpty
                ? businessName
                : (customerName.isNotEmpty ? customerName : "DayDone");
            return pw.Column(
              children: [
                pw.Divider(thickness: 0.5, color: PdfColors.grey300),
                pw.SizedBox(height: 4),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      footerName,
                      style: const pw.TextStyle(
                        fontSize: 8,
                        color: PdfColors.grey500,
                      ),
                    ),
                    pw.Text(
                      "Page ${context.pageNumber} of ${context.pagesCount}",
                      style: const pw.TextStyle(
                        fontSize: 8,
                        color: PdfColors.grey500,
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
          build: (context) {
            final List<pw.TableRow> tableRows = [];

            // Table Header
            tableRows.add(
              pw.TableRow(
                decoration: pw.BoxDecoration(color: primaryBlue),
                children: [
                  _buildTableCell("Description", isHeader: true),
                  _buildTableCell(
                    "Qty",
                    isHeader: true,
                    textAlign: pw.TextAlign.center,
                  ),
                  _buildTableCell(
                    "Unit Price",
                    isHeader: true,
                    textAlign: pw.TextAlign.right,
                  ),
                  if (hasVat)
                    _buildTableCell(
                      "VAT Rate",
                      isHeader: true,
                      textAlign: pw.TextAlign.right,
                    ),
                  _buildTableCell(
                    "Line Total",
                    isHeader: true,
                    textAlign: pw.TextAlign.right,
                    isLast: true,
                  ),
                ],
              ),
            );

            String? lastGroupName;
            for (var task in displayTasks) {
              final groupName = (task['_resolvedGroupName'] ?? '')
                  .toString()
                  .trim();
              final isNewGroup = groupName != lastGroupName;
              if (isNewGroup && (groupMap.isNotEmpty || groupName.isNotEmpty)) {
                lastGroupName = groupName;
                final groupItemsCount = displayTasks
                    .where(
                      (t) =>
                          (t['_resolvedGroupName'] ?? '').toString().trim() ==
                          groupName,
                    )
                    .length;
                final displayName = groupName.isNotEmpty
                    ? groupName
                    : "Other Items";
                tableRows.add(
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(
                      color: PdfColor.fromInt(0xFFF1F5F9),
                    ),
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        child: pw.Text(
                          displayName,
                          style: pw.TextStyle(
                            fontSize: 9,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColor.fromInt(0xFF334155),
                          ),
                        ),
                      ),
                      pw.Text(""),
                      pw.Text(""),
                      if (hasVat) pw.Text(""),
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        child: pw.Align(
                          alignment: pw.Alignment.centerRight,
                          child: pw.Text(
                            "$groupItemsCount line item${groupItemsCount == 1 ? '' : 's'}",
                            style: const pw.TextStyle(
                              fontSize: 8,
                              color: PdfColors.grey600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }

              final qty = _asDouble(
                task['quantity'] ?? task['qty'],
                fallback: 1.0,
              );
              final price = _asDouble(task['price']);
              final lineTotal = qty * price;
              final taskRate = _asDouble(task['vatRate']);
              final name = (task['name'] ?? task['title'] ?? 'Item').toString();
              final category = (task['category'] ?? '').toString().trim();
              final description = (task['description'] ?? '').toString().trim();

              tableRows.add(
                pw.TableRow(
                  decoration: const pw.BoxDecoration(
                    border: pw.Border(
                      bottom: pw.BorderSide(
                        color: PdfColors.grey200,
                        width: 0.5,
                      ),
                    ),
                  ),
                  children: [
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            name,
                            style: pw.TextStyle(
                              fontSize: 9.5,
                              fontWeight: pw.FontWeight.bold,
                              color: textDark,
                            ),
                          ),
                          if (category.isNotEmpty) ...[
                            pw.SizedBox(height: 3),
                            pw.Container(
                              padding: const pw.EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: pw.BoxDecoration(
                                color: purpleBg,
                                borderRadius: const pw.BorderRadius.all(
                                  pw.Radius.circular(4),
                                ),
                                border: pw.Border.all(
                                  color: PdfColor.fromInt(0xFFE9D5FF),
                                  width: 0.5,
                                ),
                              ),
                              child: pw.Text(
                                category,
                                style: pw.TextStyle(
                                  fontSize: 7.5,
                                  fontWeight: pw.FontWeight.bold,
                                  color: purpleText,
                                ),
                              ),
                            ),
                          ],
                          if (description.isNotEmpty) ...[
                            pw.SizedBox(height: 3),
                            pw.Text(
                              description,
                              style: const pw.TextStyle(
                                fontSize: 8,
                                color: PdfColors.grey600,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 8,
                      ),
                      child: pw.Align(
                        alignment: pw.Alignment.center,
                        child: pw.Text(
                          qty % 1 == 0
                              ? qty.toInt().toString()
                              : qty.toString(),
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      ),
                    ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 8,
                      ),
                      child: pw.Align(
                        alignment: pw.Alignment.centerRight,
                        child: pw.Text(
                          "£${price.toStringAsFixed(2)}",
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      ),
                    ),
                    if (hasVat)
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 8,
                        ),
                        child: pw.Align(
                          alignment: pw.Alignment.centerRight,
                          child: pw.Text(
                            "${taskRate.toStringAsFixed(0)}%",
                            style: const pw.TextStyle(fontSize: 9),
                          ),
                        ),
                      ),
                    pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 8,
                      ),
                      child: pw.Align(
                        alignment: pw.Alignment.centerRight,
                        child: pw.Text(
                          "£${lineTotal.toStringAsFixed(2)}",
                          style: pw.TextStyle(
                            fontSize: 9.5,
                            fontWeight: pw.FontWeight.bold,
                            color: textDark,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }

            return [
              // Quote For Container
              pw.Container(
                width: double.infinity,
                padding: const pw.EdgeInsets.all(12),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey50,
                  borderRadius: const pw.BorderRadius.all(
                    pw.Radius.circular(8),
                  ),
                  border: pw.Border.all(color: borderGrey, width: 0.5),
                ),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            "Quote For:",
                            style: pw.TextStyle(
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                              color: textGrey,
                            ),
                          ),
                          pw.SizedBox(height: 4),
                          pw.Text(
                            customerName,
                            style: pw.TextStyle(
                              fontSize: 11,
                              fontWeight: pw.FontWeight.bold,
                              color: textDark,
                            ),
                          ),
                          if (customerAddress.isNotEmpty) ...[
                            pw.SizedBox(height: 2),
                            pw.Text(
                              customerAddress,
                              style: pw.TextStyle(
                                fontSize: 8.5,
                                color: textGrey,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (customerPhone.isNotEmpty ||
                        customerEmail.isNotEmpty ||
                        isCustomerVatExempt)
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          if (customerPhone.isNotEmpty)
                            pw.Text(
                              "Tel: $customerPhone",
                              style: pw.TextStyle(
                                fontSize: 8.5,
                                color: textGrey,
                              ),
                            ),
                          if (customerEmail.isNotEmpty)
                            pw.Text(
                              customerEmail,
                              style: pw.TextStyle(
                                fontSize: 8.5,
                                color: textGrey,
                              ),
                            ),
                          if (isCustomerVatExempt) ...[
                            pw.SizedBox(height: 4),
                            pw.Container(
                              padding: const pw.EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: const pw.BoxDecoration(
                                color: PdfColors.green50,
                                borderRadius: pw.BorderRadius.all(
                                  pw.Radius.circular(4),
                                ),
                              ),
                              child: pw.Text(
                                "VAT Exempt Customer",
                                style: pw.TextStyle(
                                  fontSize: 7.5,
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColors.green800,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                  ],
                ),
              ),

              if (job.scheduledAt != null && !job.noDateRequired) ...[
                pw.SizedBox(height: 12),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.white,
                    borderRadius: const pw.BorderRadius.all(
                      pw.Radius.circular(8),
                    ),
                    border: pw.Border.all(color: borderGrey, width: 0.5),
                  ),
                  child: pw.Row(
                    children: [
                      pw.Text(
                        "Proposed Date: ",
                        style: pw.TextStyle(fontSize: 9, color: textGrey),
                      ),
                      pw.Text(
                        DateFormat(
                          'EEEE, d MMMM yyyy',
                        ).format(job.scheduledAt!),
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                          color: textDark,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              pw.SizedBox(height: 16),

              // Table
              pw.Table(
                columnWidths: hasVat
                    ? const {
                        0: pw.FlexColumnWidth(5),
                        1: pw.FlexColumnWidth(1.2),
                        2: pw.FlexColumnWidth(2),
                        3: pw.FlexColumnWidth(1.8),
                        4: pw.FlexColumnWidth(2),
                      }
                    : const {
                        0: pw.FlexColumnWidth(6),
                        1: pw.FlexColumnWidth(1.5),
                        2: pw.FlexColumnWidth(2.5),
                        3: pw.FlexColumnWidth(2.5),
                      },
                children: tableRows,
              ),

              pw.SizedBox(height: 16),

              // Totals Box
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Container(
                    width: 250,
                    padding: const pw.EdgeInsets.all(12),
                    decoration: pw.BoxDecoration(
                      color: PdfColors.white,
                      borderRadius: const pw.BorderRadius.all(
                        pw.Radius.circular(8),
                      ),
                      border: pw.Border.all(color: borderGrey, width: 0.5),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                      children: [
                        _pdfSummaryRow(
                          hasVat ? "Subtotal (ex VAT):" : "Subtotal:",
                          "£${subtotalNet.toStringAsFixed(2)}",
                        ),
                        if (discountAmount > 0) ...[
                          pw.SizedBox(height: 4),
                          _pdfSummaryRow(
                            "Overall Discount:",
                            "-£${discountAmount.toStringAsFixed(2)}",
                            isDiscount: true,
                          ),
                        ],
                        if (hasVat) ...[
                          pw.SizedBox(height: 4),
                          _pdfSummaryRow(
                            "VAT (${vatData['rateLabel'] ?? '20%'}):",
                            "£${vatAmount.toStringAsFixed(2)}",
                          ),
                        ],
                        pw.Divider(color: PdfColors.grey200, height: 12),
                        _pdfSummaryRow(
                          hasVat ? "Total (inc VAT):" : "Total:",
                          "£${totalValue.toStringAsFixed(2)}",
                          isTotal: true,
                        ),
                        if (depositAmount > 0) ...[
                          pw.Divider(color: PdfColors.grey200, height: 12),
                          _pdfSummaryRow(
                            "Deposit Required ($depositPct%):",
                            "£${depositAmount.toStringAsFixed(2)}",
                          ),
                          pw.SizedBox(height: 4),
                          _pdfSummaryRow(
                            "Remaining Balance:",
                            "£${remainingAmount.toStringAsFixed(2)}",
                          ),
                        ],
                        if (hasVat && vatSnapshotNumber.isNotEmpty) ...[
                          pw.SizedBox(height: 8),
                          pw.Text(
                            "VAT Registration No: $vatSnapshotNumber",
                            style: const pw.TextStyle(
                              fontSize: 8,
                              color: PdfColors.grey600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),

              // Terms & Conditions
              pw.SizedBox(height: 20),
              pw.Divider(thickness: 0.5, color: PdfColors.grey300),
              pw.SizedBox(height: 8),
              pw.Text(
                "Terms & Conditions",
                style: pw.TextStyle(
                  fontSize: 10,
                  fontWeight: pw.FontWeight.bold,
                  color: textDark,
                ),
              ),
              pw.SizedBox(height: 6),
              pw.Text(
                termsText,
                style: const pw.TextStyle(
                  fontSize: 7.5,
                  color: PdfColors.grey700,
                  lineSpacing: 1.4,
                ),
              ),
            ];
          },
        ),
      );

      final bytes = await pdf.save();

      final customerNameSafe = customerName
          .replaceAll(RegExp(r'[^a-zA-Z0-9\-\s]'), '')
          .trim()
          .replaceAll(RegExp(r'\s+'), '_');

      final fileName =
          "quote_${customerNameSafe.isEmpty ? 'customer' : customerNameSafe}.pdf";

      final output = await getTemporaryDirectory();
      final file = File("${output.path}/$fileName");
      await file.writeAsBytes(bytes, flush: true);

      isDownloadingQuote.value = false;

      bool saved = false;
      try {
        final resultPath = await FilePicker.platform.saveFile(
          fileName: fileName,
          type: FileType.custom,
          allowedExtensions: ['pdf'],
          bytes: bytes,
        );
        if (resultPath != null) {
          saved = true;
        }
      } catch (e) {
        debugPrint("FilePicker saveFile fallback to Share: $e");
      }

      if (!saved) {
        await Share.shareXFiles([
          XFile(file.path, mimeType: 'application/pdf'),
        ], text: 'Quotation: ${job.title}');
      }

      AppSnackbar().show(
        title: 'Success',
        message: 'Quote PDF generated successfully',
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint("Quote PDF error: $e");
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to generate quote PDF: $e',
        type: SnackType.error,
      );
    } finally {
      isDownloadingQuote.value = false;
    }
  }

  // ══════════════════════════════════════════════════
  // PDF HELPERS & UNICODE FONT LOADER
  // ══════════════════════════════════════════════════

  static pw.ThemeData? _cachedPdfTheme;

  static String _cleanPdfText(dynamic text) {
    if (text == null) return '';
    return text
        .toString()
        .replaceAll('\u2019', "'")
        .replaceAll('\u2018', "'")
        .replaceAll('\u201C', '"')
        .replaceAll('\u201D', '"')
        .replaceAll('\u2013', '-')
        .replaceAll('\u2014', '-')
        .replaceAll('\u2026', '...')
        .replaceAll('\u2022', '-')
        .replaceAll('\u00A0', ' ')
        .replaceAll('‘', "'")
        .replaceAll('’', "'")
        .replaceAll('“', '"')
        .replaceAll('”', '"')
        .replaceAll('–', '-')
        .replaceAll('—', '-')
        .replaceAll('…', '...')
        .replaceAll('•', '-');
  }

  Future<pw.ThemeData> _getPdfTheme() async {
    if (_cachedPdfTheme != null) return _cachedPdfTheme!;
    try {
      final regData = await rootBundle.load('assets/fonts/Outfit-Regular.ttf');
      final boldData = await rootBundle.load('assets/fonts/Outfit-Bold.ttf');
      final ttfRegular = pw.Font.ttf(regData);
      final ttfBold = pw.Font.ttf(boldData);
      _cachedPdfTheme = pw.ThemeData.withFont(base: ttfRegular, bold: ttfBold);
      return _cachedPdfTheme!;
    } catch (e) {
      debugPrint("Error loading Outfit font for PDF: $e");
      return pw.ThemeData();
    }
  }

  Future<pw.MemoryImage?> _getImage(String? url) async {
    if (url == null || url.isEmpty) return null;
    try {
      final response = await http.get(Uri.parse(url));
      if (response.statusCode == 200) {
        return pw.MemoryImage(response.bodyBytes);
      }
    } catch (_) {}
    return null;
  }

  pw.Widget _pdfInfoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1),
      child: pw.Row(
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          pw.Text(
            _cleanPdfText(label),
            style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
          ),
          pw.SizedBox(width: 6),
          pw.Text(
            _cleanPdfText(value),
            style: pw.TextStyle(fontSize: 8.5, fontWeight: pw.FontWeight.bold),
          ),
        ],
      ),
    );
  }

  pw.Widget _pdfSummaryRow(
    String label,
    String value, {
    bool isTotal = false,
    bool isDiscount = false,
  }) {
    return pw.Padding(
      padding: pw.EdgeInsets.symmetric(vertical: isTotal ? 4 : 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            _cleanPdfText(label),
            style: pw.TextStyle(
              fontSize: isTotal ? 11 : 9,
              fontWeight: isTotal ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: isDiscount ? PdfColors.red700 : PdfColors.grey700,
            ),
          ),
          pw.Text(
            _cleanPdfText(value),
            style: pw.TextStyle(
              fontSize: isTotal ? 13 : 9,
              fontWeight: pw.FontWeight.bold,
              color: isDiscount
                  ? PdfColors.red700
                  : isTotal
                  ? PdfColor.fromInt(0xFF2563EB)
                  : PdfColor.fromInt(0xFF0F172A),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildTableCell(
    String text, {
    bool isHeader = false,
    bool isBold = false,
    bool isLast = false,
    pw.TextAlign textAlign = pw.TextAlign.left,
    PdfColor? textColor,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      child: pw.Text(
        _cleanPdfText(text),
        textAlign: isLast ? pw.TextAlign.right : textAlign,
        style: pw.TextStyle(
          fontSize: isHeader ? 9 : 9.5,
          fontWeight: (isHeader || isBold)
              ? pw.FontWeight.bold
              : pw.FontWeight.normal,
          color:
              textColor ??
              (isHeader ? PdfColors.white : PdfColor.fromInt(0xFF0F172A)),
        ),
      ),
    );
  }

  // --- Schedule Job Logic ---
  Future<void> onScheduleJobTapped(BuildContext context) async {
    final job = jobData.value;
    if (job == null) return;

    try {
      // Step 1: Validation
      final bool missingDate = (!job.noDateRequired && job.scheduledAt == null);
      final bool missingEmployee =
          (job.assignedEmployees == null || job.assignedEmployees!.isEmpty);
      final bool missingTime =
          (!job.noDateRequired &&
          !job.noTimeRequired &&
          (job.scheduledTime == null ||
              job.scheduledTime!.isEmpty ||
              job.scheduledTime == 'N/A:--' ||
              job.scheduledTime == 'N/A'));

      if (missingDate || missingEmployee || missingTime) {
        List<String> missingFields = [];
        if (missingEmployee) missingFields.add("Assigned Employee");
        if (missingDate) missingFields.add("Scheduled Date");
        if (missingTime) missingFields.add("Scheduled Time");

        final theme = ThemeConfig(context);
        await showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: theme.McardBackground,
            title: Text(
              "Scheduling Details Required",
              style: TextStyle(color: theme.MprimaryText),
            ),
            content: Text(
              "Please assign: ${missingFields.join(', ')} before scheduling this job.",
              style: TextStyle(color: theme.MsecondaryText),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text("OK"),
              ),
            ],
          ),
        );
        return;
      }

      // Step 2: Past-Dated Job Check & Duplicate Booking Confirmation Prevention
      final dynamic rawSched = _unsavedFields['scheduledAt'] ?? job.scheduledAt;
      final DateTime? targetScheduledAt = rawSched is DateTime
          ? rawSched
          : (rawSched != null ? DateTime.tryParse(rawSched.toString()) : null);
      final bool noDate = _unsavedFields.containsKey('noDateRequired')
          ? _unsavedFields['noDateRequired'] == true
          : job.noDateRequired;

      bool skipConfirmation = false;
      final bool alreadySent =
          job.bookingConfirmationSent || job.bookingConfirmationSentAt != null;

      if (!noDate &&
          targetScheduledAt != null &&
          isPastScheduledDate(targetScheduledAt) &&
          hasEligibleBookingConfirmation()) {
        final theme = ThemeConfig(context);
        final bool? shouldSkip = await showDialog<bool>(
          context: context,
          barrierDismissible: true,
          builder: (ctx) => PastDatedJobDialog(isDarkMode: theme.isDarkMode),
        );
        if (shouldSkip == null) {
          // User clicked 'x' or dismissed dialog - cancel scheduling
          return;
        }
        skipConfirmation = shouldSkip;
      } else if (alreadySent) {
        // Prevent duplicate sends when re-scheduling an already confirmed job
        skipConfirmation = true;
      } else {
        skipConfirmation = false;
      }

      // Step 3: Recurring Confirm
      if (job.isRecurring && !job.noDateRequired) {
        if (!context.mounted) return;
        bool? confirm = await _showRecurringConfirmDialog(
          context,
          job.scheduledAt,
        );
        if (!context.mounted || confirm != true) return;
      }

      // Step 4: Schedule Quote Confirm
      if (job.status.toLowerCase() == 'created' && job.quoteMode == 'send') {
        if (!context.mounted) return;
        bool? confirm = await _showQuoteWarningDialog(context);
        if (!context.mounted || confirm != true) return;
      }

      // Step 5: Save Unsaved Changes Directly
      if (hasUnsavedChanges.value) {
        _unsavedFields['skipConfirmation'] = skipConfirmation;
        bool success = await saveUnsavedChanges(skipConflictCheck: true);
        if (!success) return;
      }

      // Step 6: Conflict Check
      if (!job.noDateRequired &&
          job.scheduledAt != null &&
          job.assignedEmployees != null &&
          job.assignedEmployees!.isNotEmpty) {
        List<Map<String, String>> conflicts = await _checkConflictsForJob(job);
        if (conflicts.isNotEmpty) {
          if (!context.mounted) return;
          bool? scheduleAnyway = await _showSchedulingConflictsDialog(
            context,
            conflicts,
          );
          if (!context.mounted || scheduleAnyway != true) return;
        }
      }

      // Step 7: Final Update with skipConfirmation
      await updateStatus('scheduled', skipConfirmation: skipConfirmation);

      // Step 8: Create Recurring Series if newly scheduled
      final updatedJob = jobData.value;
      if (updatedJob != null &&
          updatedJob.isRecurring &&
          !updatedJob.noDateRequired &&
          updatedJob.scheduledAt != null &&
          updatedJob.seriesId.isEmpty) {
        await createRecurringSeriesForJob(updatedJob);
      }
    } on FirebaseException catch (fe, stack) {
      debugPrint(
        "FirebaseException in onScheduleJobTapped: ${fe.code} - ${fe.message}\n$stack",
      );
      AppSnackbar().show(
        title: "Scheduling Failed",
        message: fe.code == 'permission-denied'
            ? "You do not have permission to schedule this job."
            : fe.message ?? "Failed to schedule job due to a database error.",
        type: SnackType.error,
      );
    } catch (e, stack) {
      debugPrint("Error in onScheduleJobTapped: $e\n$stack");
      AppSnackbar().show(
        title: "Scheduling Error",
        message: "Failed to schedule job: $e",
        type: SnackType.error,
      );
    }
  }

  Future<void> createRecurringSeriesForJob(HomeJobModel job) async {
    try {
      String newSeriesId = _db.collection('jobs').doc().id;

      // Update current job with the new seriesId directly in Firestore
      await _db.collection('jobs').doc(job.id).update({
        'seriesId': newSeriesId,
        'recurringJobId': newSeriesId,
      });

      // Update local job model seriesId to prevent re-triggering
      jobData.value = jobData.value?.copyWith(seriesId: newSeriesId);
      jobData.refresh();

      // Clean local unsaved state so that Save Changes button does not reappear
      _unsavedFields.remove('seriesId');
      hasUnsavedChanges.value = _unsavedFields.isNotEmpty || _hasUnsavedTasks;

      // Prepare occurrences and start date logic
      // Because the current job acts as occurrence #1, we tell the backend to generate the remaining
      int targetOccurrences =
          365; // A safe default limit for date-based recurring
      if (job.recurringEndCondition.toLowerCase().contains('times') ||
          job.recurringEndCondition.toLowerCase().contains('after')) {
        targetOccurrences = job.recurringOccurrences > 1
            ? job.recurringOccurrences - 1
            : 1;
      }

      // To prevent duplicating Occurrence #1 on the same date, we ideally start from the *next* date.
      final DateTime scheduledAtSafe = job.scheduledAt ?? DateTime.now();
      DateTime nextStartDate = scheduledAtSafe.add(const Duration(days: 1));

      // Helper mapping for frequency
      String freq = 'weekly';
      final rawFreq = job.recurringFrequency.toLowerCase();
      if (rawFreq == 'days' || rawFreq == 'daily') {
        freq = 'daily';
      } else if (rawFreq == 'weeks' || rawFreq == 'weekly') {
        freq = 'weekly';
      } else if (rawFreq == 'biweekly') {
        freq = 'biweekly';
      } else if (rawFreq == 'months' || rawFreq == 'monthly') {
        freq = 'monthly';
      } else if (rawFreq == 'years' || rawFreq == 'yearly') {
        freq = 'yearly';
      } else if (rawFreq == 'quarterly') {
        freq = 'quarterly';
      }

      // Helper mapping for interval
      int interval = 1;
      if (job.recurringInterval != null) {
        interval = int.tryParse(job.recurringInterval.toString()) ?? 1;
      }

      // Helper mapping for days
      List<int> days = [];
      if (job.recurringDays != null) {
        for (var d in job.recurringDays!) {
          final str = d.toString().trim().toLowerCase();
          if (str == '1' || str == 'monday' || str == 'mon') {
            days.add(1);
          } else if (str == '2' || str == 'tuesday' || str == 'tue') {
            days.add(2);
          } else if (str == '3' || str == 'wednesday' || str == 'wed') {
            days.add(3);
          } else if (str == '4' || str == 'thursday' || str == 'thu') {
            days.add(4);
          } else if (str == '5' || str == 'friday' || str == 'fri') {
            days.add(5);
          } else if (str == '6' || str == 'saturday' || str == 'sat') {
            days.add(6);
          } else if (str == '7' ||
              str == 'sunday' ||
              str == 'sun' ||
              str == '0') {
            days.add(7);
          }
        }
      }
      if ((freq == 'weekly' || freq == 'biweekly') && days.isEmpty) {
        days = [scheduledAtSafe.weekday]; // 1 (Mon) ... 7 (Sun)
      }

      // Helper mapping for endCondition
      String endCondition = 'never';
      final rawCond = job.recurringEndCondition.toString().toLowerCase();
      if (rawCond.contains('date') || rawCond.contains('specific')) {
        endCondition = 'date';
      } else if (rawCond.contains('times') || rawCond.contains('after')) {
        endCondition = 'times';
      } else {
        endCondition = 'never';
      }

      // ──────────────────────────────────────────────
      // GENERATE JOBS SEQUENTIALLY ON THE FRONTEND
      // ──────────────────────────────────────────────
      List<DateTime> nextDates = [];
      DateTime current = DateTime(
        scheduledAtSafe.year,
        scheduledAtSafe.month,
        scheduledAtSafe.day,
      );
      DateTime? limitDate = job.recurringEndDate != null
          ? DateTime(
              job.recurringEndDate!.year,
              job.recurringEndDate!.month,
              job.recurringEndDate!.day,
            )
          : null;
      int count = 0;

      // Step to next valid date first
      if (freq == 'daily') {
        current = current.add(Duration(days: interval));
      } else if (freq == 'weekly' || freq == 'biweekly') {
        current = current.add(const Duration(days: 1));
      } else if (freq == 'monthly') {
        current = DateTime(current.year, current.month + interval, current.day);
      } else if (freq == 'yearly') {
        current = DateTime(current.year + interval, current.month, current.day);
      } else if (freq == 'quarterly') {
        current = DateTime(
          current.year,
          current.month + (3 * interval),
          current.day,
        );
      }

      while (count < targetOccurrences) {
        if (endCondition == 'times' && count >= targetOccurrences) break;
        if (endCondition == 'date' &&
            limitDate != null &&
            current.isAfter(limitDate))
          break;
        if (endCondition == 'never' && count >= 52) break;

        if (freq == 'daily') {
          nextDates.add(current);
          current = current.add(Duration(days: interval));
          count++;
        } else if (freq == 'weekly' || freq == 'biweekly') {
          if (days.contains(current.weekday)) {
            nextDates.add(current);
            count++;
          }
          current = current.add(const Duration(days: 1));
          if (current.weekday == 1) {
            if (freq == 'biweekly') {
              current = current.add(const Duration(days: 7));
            } else if (freq == 'weekly' && interval > 1) {
              current = current.add(Duration(days: 7 * (interval - 1)));
            }
          }
        } else if (freq == 'monthly') {
          nextDates.add(current);
          current = DateTime(
            current.year,
            current.month + interval,
            current.day,
          );
          count++;
        } else if (freq == 'yearly') {
          nextDates.add(current);
          current = DateTime(
            current.year + interval,
            current.month,
            current.day,
          );
          count++;
        } else if (freq == 'quarterly') {
          nextDates.add(current);
          current = DateTime(
            current.year,
            current.month + (3 * interval),
            current.day,
          );
          count++;
        } else {
          break;
        }
      }

      // Generate Job References sequentially
      final String? tenantId = AppPreferences.getTenantId();
      final String? referenceTenantId =
          tenantId ?? (job.tenantId.isNotEmpty ? job.tenantId : null);
      if (referenceTenantId == null || referenceTenantId.isEmpty) {
        throw StateError('Tenant ID is required to generate recurring jobs.');
      }
      Map<String, dynamic>? currentTenant;
      try {
        final doc = await _db
            .collection('tenants')
            .doc(referenceTenantId)
            .get();
        if (doc.exists) currentTenant = doc.data();
      } catch (_) {}

      bool isCustomMode =
          currentTenant != null &&
          currentTenant['jobReferenceMode'] == 'custom';
      String prefix = 'JOB';
      int nextNumber = 1;
      final parentReferenceMatch = RegExp(
        r'^(.+?)-?(\d+)$',
      ).firstMatch(job.jobReference.trim());
      final parentPrefix = parentReferenceMatch
          ?.group(1)
          ?.replaceFirst(RegExp(r'-+$'), '')
          .trim()
          .toUpperCase();
      final parentNumber = int.tryParse(parentReferenceMatch?.group(2) ?? '');
      final parentNumberWidth = parentReferenceMatch?.group(2)?.length ?? 3;

      if (isCustomMode) {
        final customRef =
            currentTenant['customJobReference'] as Map<String, dynamic>?;
        if (customRef != null) {
          prefix = (customRef['prefix']?.toString() ?? '')
              .trim()
              .toUpperCase()
              .replaceAll(RegExp(r'[^A-Z]'), '');
          if (prefix.length > 8) prefix = prefix.substring(0, 8);
          if (prefix.isNotEmpty) {
            final parsed =
                int.tryParse(customRef['nextNumber']?.toString() ?? '1') ?? 1;
            nextNumber = parsed > 0
                ? (parsed < 99999999 ? parsed : 99999999)
                : 1;
          } else {
            isCustomMode = false;
          }
        } else {
          isCustomMode = false;
        }

        if (parentPrefix == prefix && parentNumber != null) {
          nextNumber = parentNumber + 1 > nextNumber
              ? parentNumber + 1
              : nextNumber;
        }
      }

      if (!isCustomMode) {
        // Customer-based mode: prefer the customer allocation, falling back
        // to the parsed parent reference for legacy jobs.
        Map<String, dynamic>? customerDoc;
        if (job.customerId.isNotEmpty) {
          try {
            final cDoc = await _db
                .collection('customers')
                .doc(job.customerId)
                .get();
            if (cDoc.exists) customerDoc = cDoc.data();
          } catch (_) {}
        }

        if (customerDoc != null &&
            customerDoc['jobReferencePrefix'] != null &&
            customerDoc['jobReferencePrefix'].toString().trim().isNotEmpty) {
          prefix = customerDoc['jobReferencePrefix']
              .toString()
              .trim()
              .toUpperCase();
          final custNext = customerDoc['jobReferenceNextNumber'];
          if (custNext != null) {
            final parsed = int.tryParse(custNext.toString()) ?? 1;
            if (parsed > nextNumber) nextNumber = parsed;
          }
        } else if (parentPrefix != null && parentPrefix.isNotEmpty) {
          prefix = parentPrefix;
        }

        if (parentPrefix == prefix && parentNumber != null) {
          final afterParent = parentNumber + 1;
          if (afterParent > nextNumber) nextNumber = afterParent;
        }

        // Fall back to the customer surname only when no reference prefix exists.
        if (prefix.isEmpty || prefix == 'JOB') {
          String customerFullName = job.customerName;
          if (customerFullName.trim().isNotEmpty) {
            final nameParts = customerFullName.trim().split(RegExp(r'\s+'));
            final lastName = nameParts.last.replaceAll(
              RegExp(r'[^a-zA-Z]'),
              '',
            );
            if (lastName.isNotEmpty) {
              prefix = lastName
                  .substring(0, lastName.length >= 4 ? 4 : lastName.length)
                  .toUpperCase();
            }
          }
        }
      }

      if (prefix.isEmpty) {
        throw StateError('Unable to determine a job reference prefix.');
      }

      final referencePattern = RegExp(
        '^${RegExp.escape(prefix)}-?(\\d+)\$',
        caseSensitive: false,
      );
      final jobsSnapshot = await _db
          .collection('jobs')
          .where('tenantId', isEqualTo: referenceTenantId)
          .get();
      final draftsSnapshot = await _db
          .collection('jobDrafts')
          .where('tenantId', isEqualTo: referenceTenantId)
          .get();
      var highestUsedNumber = 0;
      for (final referenceDoc in [
        ...jobsSnapshot.docs,
        ...draftsSnapshot.docs,
      ]) {
        final reference = (referenceDoc.data()['jobReference'] ?? '')
            .toString()
            .trim();
        final match = referencePattern.firstMatch(reference);
        final usedNumber = int.tryParse(match?.group(1) ?? '');
        if (usedNumber != null && usedNumber > highestUsedNumber) {
          highestUsedNumber = usedNumber;
        }
      }
      if (highestUsedNumber >= nextNumber) {
        nextNumber = highestUsedNumber + 1;
      }

      final Map<String, dynamic> template = {
        ...job.toMap(),
        'seriesId': newSeriesId,
        'recurringJobId': newSeriesId,
        'parentJobId': job.id,
      };
      template.remove('id');

      WriteBatch batch = _db.batch();

      for (DateTime nextDate in nextDates) {
        final formattedNumber = isCustomMode
            ? nextNumber.toString()
            : nextNumber.toString().padLeft(
                parentNumberWidth < 3 ? 3 : parentNumberWidth,
                '0',
              );
        final nextRef = '$prefix-$formattedNumber';
        nextNumber++;

        DateTime newScheduledAt = DateTime(
          nextDate.year,
          nextDate.month,
          nextDate.day,
          scheduledAtSafe.hour,
          scheduledAtSafe.minute,
        );

        DocumentReference newDocRef = _db.collection('jobs').doc();

        final newJobData = {
          ...template,
          'jobid': newDocRef.id,
          'title': nextRef,
          'jobReference': nextRef,
          'jobReferenceAutoGenerated': true,
          'scheduledAt': Timestamp.fromDate(newScheduledAt),
          'status': 'scheduled',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        };

        batch.set(newDocRef, newJobData);
      }

      if (isCustomMode) {
        batch.update(_db.collection('tenants').doc(referenceTenantId), {
          'customJobReference.nextNumber': nextNumber,
          'customJobReference.updatedAt': FieldValue.serverTimestamp(),
        });
      }

      if (!isCustomMode) {
        if (job.customerId.isNotEmpty) {
          batch.update(_db.collection('customers').doc(job.customerId), {
            'jobReferencePrefix': prefix,
            'jobReferenceNextNumber': nextNumber,
            'jobReferenceUpdatedAt': FieldValue.serverTimestamp(),
          });
        }
        if (prefix.isNotEmpty) {
          batch.update(_db.collection('tenants').doc(referenceTenantId), {
            'customerJobRefPrefixOwners.$prefix': job.customerId,
          });
        }
      }

      await batch.commit();

      // Refresh local recurring series list
      await fetchRecurringSeries();

      final definition = {
        'tenantId': job.tenantId,
        'createdBy': AppPreferences.getUserId(),
        'status':
            'active', // 'active' prevents duplicate Cloud Function triggers
        'createdAt': DateTime.now(),
        'recurrenceRule': {
          'interval': interval,
          'frequency': freq,
          'days': days,
          'endCondition': endCondition,
          'endDate': job.recurringEndDate != null
              ? DateFormat('yyyy-MM-dd').format(job.recurringEndDate!)
              : "",
          'occurrences': targetOccurrences,
          'startDate': nextDates.isNotEmpty
              ? DateFormat('yyyy-MM-dd').format(nextDates.first)
              : DateFormat(
                  'yyyy-MM-dd',
                ).format(scheduledAtSafe.add(const Duration(days: 1))),
          'startTime':
              '${scheduledAtSafe.hour.toString().padLeft(2, '0')}:${scheduledAtSafe.minute.toString().padLeft(2, '0')}',
          'noTimeRequired': job.noTimeRequired,
          'status': 'active',
        },
        'jobTemplate': template,
      };

      await _db
          .collection('recurringJobDefinitions')
          .doc(newSeriesId)
          .set(definition);

      AppSnackbar().show(
        title: "Series Scheduled",
        message: "The recurring series has been successfully generated.",
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint("Error creating recurring series: $e");
    }
  }

  Future<bool?> _showRecurringConfirmDialog(
    BuildContext context,
    DateTime? date,
  ) {
    final theme = ThemeConfig(context);
    final dateStr = date != null
        ? DateFormat('EEEE, MMMM d, yyyy').format(date)
        : "the scheduled date";
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.McardBackground,
        title: Text(
          "Create Recurring Jobs?",
          style: TextStyle(color: theme.MprimaryText),
        ),
        content: Text(
          "Do you want to create the entire recurring series based on the rules starting from $dateStr?",
          style: TextStyle(color: theme.MsecondaryText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: primary),
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Confirm"),
          ),
        ],
      ),
    );
  }

  Future<bool?> _showQuoteWarningDialog(BuildContext context) {
    final theme = ThemeConfig(context);
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.McardBackground,
        title: Text(
          "Schedule Directly?",
          style: TextStyle(color: theme.MprimaryText),
        ),
        content: Text(
          "If you schedule directly, the quotation will not be sent to the client. Do you wish to continue?",
          style: TextStyle(color: theme.MsecondaryText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: primary),
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Schedule Anyway"),
          ),
        ],
      ),
    );
  }

  Future<bool?> _showUnsavedChangesDialog(BuildContext context) {
    final theme = ThemeConfig(context);
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.McardBackground,
        title: Text(
          "Unsaved Changes",
          style: TextStyle(color: theme.MprimaryText),
        ),
        content: Text(
          "You have unsaved changes. Save your changes and proceed with scheduling?",
          style: TextStyle(color: theme.MsecondaryText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: primary),
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Save & Schedule"),
          ),
        ],
      ),
    );
  }

  Future<List<Map<String, String>>> _checkConflictsForJob(
    HomeJobModel job,
  ) async {
    if (job.noDateRequired || job.scheduledAt == null) return [];
    final date = job.scheduledAt!;
    final dateStr = DateFormat('yyyy-MM-dd').format(date);
    final employeeIds =
        job.assignedEmployees?.map((e) => e.toString()).toList() ?? [];
    if (employeeIds.isEmpty) return [];

    final List<Map<String, String>> conflicts = [];

    // 1. Check holidays (both approved and pending)
    final holidaysSnapshot = await _db
        .collection('holidayRequests')
        .where('tenantId', isEqualTo: job.tenantId)
        .where('status', whereIn: ['approved', 'pending'])
        .get();

    final approvedHolidays = holidaysSnapshot.docs
        .map((d) => d.data())
        .toList();

    List<String> employeesOnHoliday = [];
    for (var holiday in approvedHolidays) {
      final holidayEmpId = holiday['employeeId']?.toString();
      if (holidayEmpId != null && employeeIds.contains(holidayEmpId)) {
        final start = (holiday['startDate'] as Timestamp?)?.toDate();
        final end = (holiday['endDate'] as Timestamp?)?.toDate();

        if (start != null && end != null) {
          final holidayStart = DateTime(start.year, start.month, start.day);
          final holidayEnd = DateTime(end.year, end.month, end.day, 23, 59, 59);
          final checkDate = DateTime(date.year, date.month, date.day);
          if (!checkDate.isBefore(holidayStart) &&
              !checkDate.isAfter(holidayEnd)) {
            final emp = employees.firstWhereOrNull(
              (e) => e['id'] == holidayEmpId,
            );
            final empName = emp?['fullName'] ?? emp?['name'] ?? 'Employee';
            employeesOnHoliday.add(empName.toString());
          }
        }
      }
    }

    if (employeesOnHoliday.isNotEmpty) {
      final dateFormatted = DateFormat('dd/MM/yyyy').format(date);
      for (var name in employeesOnHoliday.toSet()) {
        conflicts.add({
          'reference': 'Employee Holiday Conflicts',
          'date': "$name is on holiday ($dateFormatted)",
        });
      }
    }

    // 2. Check overlapping jobs (same date, same employee)
    final existingJobsSnap = await _db
        .collection('jobs')
        .where('scheduledDate', isEqualTo: dateStr)
        .where('status', whereIn: ['scheduled', 'completed', 'in_progress'])
        .get();

    for (var doc in existingJobsSnap.docs) {
      if (doc.id == job.id) continue;
      final data = doc.data();
      final assigned = data['assignedEmployees'] as List<dynamic>?;
      if (assigned != null && assigned.isNotEmpty) {
        bool hasOverlap = false;
        String overlappingEmployee = "Employee";
        for (var emp in assigned) {
          String? empId;
          if (emp is String) {
            empId = emp;
          } else if (emp is Map) {
            empId = emp['employeeId']?.toString() ?? emp['id']?.toString();
          }

          if (empId != null && employeeIds.contains(empId)) {
            hasOverlap = true;
            final empData = employees.firstWhereOrNull((e) => e['id'] == empId);
            overlappingEmployee =
                (empData?['fullName'] ?? empData?['name'] ?? 'Employee')
                    .toString();
            break;
          }
        }

        if (hasOverlap) {
          final ref =
              data['jobReference']?.toString() ??
              data['worksOrder']?.toString() ??
              'Job';
          final tStr = data['scheduledTime']?.toString() ?? 'Any time';
          conflicts.add({
            'reference': 'Conflict with $ref ($overlappingEmployee)',
            'date': '$dateStr at $tStr',
          });
        }
      }
    }

    return conflicts;
  }

  Future<bool?> _showSchedulingConflictsDialog(
    BuildContext context,
    List<Map<String, String>> conflicts,
  ) {
    final theme = ThemeConfig(context);
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: theme.McardBackground,
        title: Row(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              color: Colors.orange,
              size: 28,
            ),
            const SizedBox(width: 8),
            Text(
              'Scheduling Conflicts',
              style: TextStyle(color: theme.MprimaryText),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'The following conflicts were found for the assigned employees:',
                style: TextStyle(color: theme.MsecondaryText, fontSize: 14),
              ),
              const SizedBox(height: 16),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: conflicts.length,
                  itemBuilder: (context, index) {
                    final c = conflicts[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.orange.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: Colors.orange.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c['reference'] ?? '',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.orange,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            c['date'] ?? '',
                            style: TextStyle(
                              color: theme.MprimaryText,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Do you want to schedule this job anyway?',
                style: TextStyle(
                  color: theme.MprimaryText,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(
              'Cancel',
              style: TextStyle(color: theme.MsecondaryText),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Schedule Anyway'),
          ),
        ],
      ),
    );
  }

  // ─── Site Visit helpers ────────────────────────────
  Future<void> convertSiteVisitToJobCard({BuildContext? context}) async {
    final job = jobData.value;
    if (job == null) return;

    final theme = context != null ? ThemeConfig(context) : null;
    final confirmed = await showDialog<bool>(
      context: context ?? Get.context!,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme?.McardBackground ?? Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          "Convert to Job Card",
          style: TextStyle(
            color: theme?.MprimaryText ?? Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          "This will convert the site visit into an active job card, assign a standard job reference, and unlock sending quotes and invoices. Continue?",
          style: TextStyle(
            color: theme?.MsecondaryText ?? Colors.grey.shade700,
            fontSize: 14,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              "Cancel",
              style: TextStyle(color: theme?.MsecondaryText),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF8200DB),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Convert"),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    isLoading.value = true;
    try {
      final addJobCtrl = Get.isRegistered<AddJobController>()
          ? Get.find<AddJobController>()
          : Get.put(AddJobController());

      String newRef = '';
      try {
        newRef = await addJobCtrl.generateJobReference(
          job.customerName,
          customerId: job.customerId,
        );
      } catch (_) {
        newRef =
            'JOB-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
      }

      final currentTags = List<dynamic>.from(job.tags ?? []);
      currentTags.removeWhere(
        (t) =>
            t.toString().toLowerCase() == 'site visit' ||
            t.toString().toLowerCase() == 'site_visit',
      );

      final updates = <String, dynamic>{
        'isSiteVisit': false,
        'jobKind': 'job',
        'jobType': 'job',
        'type': 'job',
        'jobReference': newRef,
        'title': newRef,
        'status': 'Created',
        'tags': currentTags,
        'convertedFromSiteVisit': true,
        'convertedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await _db.collection('jobs').doc(job.id).update(updates);

      // Also update linked siteVisits record if it exists
      final linkedSvId =
          job.siteVisitId ?? job.origin?['siteVisitId']?.toString();
      if (linkedSvId != null && linkedSvId.isNotEmpty) {
        try {
          await _db.collection('siteVisits').doc(linkedSvId).update({
            'status': 'converted',
            'convertedToJobId': job.id,
            'linkedJobCardId': job.id,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } catch (_) {}
      }

      // Immediately update local jobData to prevent null flash or delayed reaction
      jobData.value = job.copyWith(
        isSiteVisit: false,
        jobKind: 'job',
        jobReference: newRef,
        title: newRef,
        status: 'Created',
      );

      // Advance customer sequence and reserve prefix
      if (job.customerId.isNotEmpty) {
        String prefix = '';
        int number = 0;
        final lastDash = newRef.lastIndexOf('-');
        if (lastDash != -1) {
          prefix = newRef.substring(0, lastDash).trim().toUpperCase();
          number = int.tryParse(newRef.substring(lastDash + 1).trim()) ?? 0;
        } else {
          final match = RegExp(r'^(.*?)(\d+)$').firstMatch(newRef);
          if (match != null) {
            prefix = match.group(1)!.trim().toUpperCase();
            number = int.tryParse(match.group(2)!) ?? 0;
          }
        }

        if (number > 0 && prefix.isNotEmpty) {
          try {
            await _db.collection('customers').doc(job.customerId).update({
              'jobReferencePrefix': prefix,
              'jobReferenceNextNumber': number + 1,
              'jobReferenceUpdatedAt': FieldValue.serverTimestamp(),
            });
            final tid = job.tenantId.isNotEmpty
                ? job.tenantId
                : (AppPreferences.getTenantId() ?? '');
            if (tid.isNotEmpty) {
              await _db.collection('tenants').doc(tid).update({
                'customerJobRefPrefixOwners.$prefix': job.customerId,
              });
            }
          } catch (e) {
            debugPrint("Error advancing customer job reference counter: $e");
          }
        }
      }

      // Also update siteVisits collection doc if linked
      try {
        final svId = job.siteVisitId ?? (job.origin?['siteVisitId'] as String?);
        if (svId != null && svId.isNotEmpty) {
          await _db.collection('siteVisits').doc(svId).update({
            'status': 'converted',
            'convertedJobId': job.id,
            'convertedToJobId': job.id,
            'jobCardId': job.id,
            'jobId': job.id,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        } else {
          final svSnap = await _db
              .collection('siteVisits')
              .where('tenantId', isEqualTo: job.tenantId)
              .where('customerId', isEqualTo: job.customerId)
              .get();
          for (var doc in svSnap.docs) {
            await doc.reference.update({
              'status': 'converted',
              'convertedJobId': job.id,
              'convertedToJobId': job.id,
              'jobCardId': job.id,
              'jobId': job.id,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
        }
      } catch (_) {}

      // Transition away from site-visit-specific tabs
      if (selectedTab.value == 'Quote Prep') {
        selectedTab.value = 'Pricing';
      } else if (selectedTab.value == 'Site Visit Notes') {
        selectedTab.value = 'Job Notes';
      }

      await fetchJobDetails(job.id);
      if (Get.isRegistered<JobsController>()) {
        Get.find<JobsController>().selectedFilter.value = 'All';
      }
      AppSnackbar().show(
        title: 'Success',
        message: 'Site visit converted to Job Card successfully!',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to convert site visit: $e',
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> deleteSiteVisit({BuildContext? context}) async {
    final job = jobData.value;
    if (job == null) return;

    final theme = context != null ? ThemeConfig(context) : null;
    final confirmed = await showDialog<bool>(
      context: context ?? Get.context!,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme?.McardBackground ?? Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          "Delete Site Visit",
          style: TextStyle(
            color: theme?.MprimaryText ?? Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: Text(
          "Are you sure you want to delete this site visit? This action cannot be undone.",
          style: TextStyle(
            color: theme?.MsecondaryText ?? Colors.grey.shade700,
            fontSize: 14,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              "Cancel",
              style: TextStyle(color: theme?.MsecondaryText),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _db.collection('jobs').doc(job.id).delete();
      // Also delete from siteVisits collection if exists
      try {
        final svId = job.siteVisitId ?? (job.origin?['siteVisitId'] as String?);
        if (svId != null && svId.isNotEmpty) {
          await _db.collection('siteVisits').doc(svId).delete();
        } else {
          final svSnap = await _db
              .collection('siteVisits')
              .where('tenantId', isEqualTo: job.tenantId)
              .where('customerId', isEqualTo: job.customerId)
              .get();
          for (var doc in svSnap.docs) {
            await doc.reference.delete();
          }
        }
      } catch (_) {}

      AppSnackbar().show(
        title: 'Success',
        message: 'Site visit deleted.',
        type: SnackType.success,
      );
      Get.back();
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to delete site visit: $e',
        type: SnackType.error,
      );
    }
  }

  Future<void> updateSiteVisitSchedule({
    DateTime? date,
    String? time,
    bool? noTimeRequired,
  }) async {
    final job = jobData.value;
    if (job == null) return;

    final updates = <String, dynamic>{
      'updatedAt': FieldValue.serverTimestamp(),
    };
    if (date != null) {
      DateTime schedAt;
      if (noTimeRequired == true ||
          (noTimeRequired == null && job.noTimeRequired)) {
        schedAt = DateTime(date.year, date.month, date.day);
      } else if (time != null && time.isNotEmpty) {
        final parts = time.split(':');
        final h = int.tryParse(parts[0]) ?? 0;
        final m = parts.length > 1 ? (int.tryParse(parts[1]) ?? 0) : 0;
        schedAt = DateTime(date.year, date.month, date.day, h, m);
      } else if (job.scheduledAt != null) {
        schedAt = DateTime(
          date.year,
          date.month,
          date.day,
          job.scheduledAt!.hour,
          job.scheduledAt!.minute,
        );
      } else {
        schedAt = DateTime(date.year, date.month, date.day);
      }
      updates['siteVisitDate'] = Timestamp.fromDate(schedAt);
      updates['scheduledAt'] = Timestamp.fromDate(schedAt);
    }
    if (time != null) {
      updates['scheduledTime'] = time;
    }
    if (noTimeRequired != null) {
      updates['noTimeRequired'] = noTimeRequired;
    }

    try {
      await _db.collection('jobs').doc(job.id).update(updates);

      // Update authoritative siteVisits collection document
      final svId = job.siteVisitId ?? (job.origin?['siteVisitId'] as String?);
      if (svId != null && svId.isNotEmpty) {
        final svUpdates = <String, dynamic>{
          'updatedAt': FieldValue.serverTimestamp(),
        };
        if (updates.containsKey('siteVisitDate')) {
          svUpdates['scheduledAt'] = updates['siteVisitDate'];
        }
        if (noTimeRequired != null) {
          svUpdates['noTimeRequired'] = noTimeRequired;
        }
        await _db.collection('siteVisits').doc(svId).update(svUpdates);
      }

      await fetchJobDetails(job.id);
      AppSnackbar().show(
        title: 'Success',
        message: 'Site visit schedule updated successfully.',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to update schedule: $e',
        type: SnackType.error,
      );
    }
  }

  Future<void> updateSiteVisitNotes(String notes) async {
    final job = jobData.value;
    if (job == null) return;

    try {
      await _db.collection('jobs').doc(job.id).update({
        'siteVisitNotes': notes,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Update siteVisits collection document WITHOUT modifying status
      final svId = job.siteVisitId ?? (job.origin?['siteVisitId'] as String?);
      if (svId != null && svId.isNotEmpty) {
        await _db.collection('siteVisits').doc(svId).update({
          'siteVisitNotes': notes,
          'notes': notes,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      await fetchJobDetails(job.id);
      AppSnackbar().show(
        title: 'Success',
        message: 'Site visit notes saved successfully.',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to save site visit notes: $e',
        type: SnackType.error,
      );
    }
  }
}
