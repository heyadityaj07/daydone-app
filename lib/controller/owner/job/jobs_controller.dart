import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/controller/owner/job/AddJobController.dart';
import 'package:day_done/model/customer_model.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/model/invoice_model.dart';
import 'package:day_done/model/job_sort.dart';
import 'package:day_done/model/xero_sync_state.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/services/job_reference_recycle_service.dart';
import 'package:day_done/services/site_visit_schedule_service.dart';
import 'package:day_done/services/xero_service.dart';
import 'package:day_done/views/job/bottom_sheet/DeleteJobBottomSheet.dart';
import 'package:day_done/views/job/widget/create_job_card_dialog.dart';
import 'package:day_done/views/job/widget/dialogs/deleting_progress_dialog.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class JobsController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  var allJobs = <HomeJobModel>[].obs;
  var tenantData = <String, dynamic>{}.obs;
  var syncingJobs = <String>{}.obs;
  var jobInvoices = <String, List<InvoiceDocumentModel>>{}.obs;
  StreamSubscription? _tenantSubscription;
  StreamSubscription? _invoicesSubscription;
  int _jobsSnapshotVersion = 0;

  bool get isAccountingConnected {
    final integration = tenantData['accountingIntegration'];
    if (integration is Map) {
      return integration['connected'] == true;
    }
    return false;
  }

  bool get isXeroAutoSync {
    final integration = tenantData['accountingIntegration'];
    if (integration is Map) {
      return integration['autoSync'] == true;
    }
    return false;
  }

  String get accountingProvider {
    final integration = tenantData['accountingIntegration'];
    if (integration is Map) {
      return integration['provider'] ?? "";
    }
    return "";
  }

  var drafts = <HomeJobModel>[].obs;
  var customers = <String>[].obs;
  var customerModels = <Customer>[].obs;
  var searchText = ''.obs;
  var selectedFilter =
      'All'.obs; // All, Waiting, Scheduled, Rejected, Completed, Drafts
  var selectedMonth = 'All'.obs;
  var filterStartDate = Rxn<DateTime>();
  var filterEndDate = Rxn<DateTime>();
  var selectedCustomer = 'All'.obs;
  var jobSort = 'az'.obs; // az, date
  var selectedAssignedEmployees = <String>[].obs;
  var isLoading = false.obs;
  var showManageTemplates = false.obs;
  var hideRecurring = false.obs;
  var isDeleting = false.obs;
  var deletingTitle = 'Deleting Recurring Series'.obs;
  var deletingMessage =
      'Please wait, deleting all jobs in this recurring series...'.obs;

  bool _autoOpenDialogTriggered = false;

  /// Kept in sync with [searchText] so the TextField always reflects state.
  final searchController = TextEditingController();

  StreamSubscription? _jobsSubscription;
  StreamSubscription? _draftsSubscription;
  StreamSubscription? _customersSubscription;

  @override
  void onInit() {
    super.onInit();
    _startJobsListener();
    _startDraftsListener();
    _startCustomersListener();
    _startTenantListener();
    _startInvoicesListener();
  }

  @override
  void onReady() {
    super.onReady();
    _checkArgumentsAndOpenDialog();
  }

  void _checkArgumentsAndOpenDialog() {
    if (_autoOpenDialogTriggered) return;
    final args = Get.arguments;
    if (args is Map) {
      if (args['filter'] is String && (args['filter'] as String).isNotEmpty) {
        selectedFilter.value = args['filter'];
      }
      if (args['createJob'] == true ||
          args['fromSiteVisit'] == true ||
          args['fromEnquiry'] == true) {
        _autoOpenDialogTriggered = true;

        // Setup AddJobController (clears and triggers prefill)
        Get.delete<AddJobController>();
        Get.put(AddJobController());

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (Get.isDialogOpen != true) {
            Get.dialog(CreateJobCardDialog(), barrierDismissible: false);
          }
        });
      }
    }
  }

  void _startJobsListener() {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    isLoading.value = true;
    _jobsSubscription = _db
        .collection('jobs')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen(
          (snapshot) async {
            final snapshotVersion = ++_jobsSnapshotVersion;
            final List<HomeJobModel> fetchedJobs = [];
            for (final doc in snapshot.docs) {
              try {
                fetchedJobs.add(HomeJobModel.fromFirestore(doc));
              } catch (e) {
                debugPrint('Error parsing job doc ${doc.id}: $e');
              }
            }

            final jobsWithSchedules = await Future.wait(
              fetchedJobs.map((job) async {
                try {
                  return await loadSiteVisitScheduleIfMissing(_db, job);
                } catch (e) {
                  debugPrint(
                    'Error loading site visit schedule for job ${job.id}: $e',
                  );
                  return job;
                }
              }),
            );
            if (snapshotVersion != _jobsSnapshotVersion) return;

            // Sort jobs mostly by creation date (descending), fallback to scheduled date
            jobsWithSchedules.sort((a, b) {
              DateTime dateA =
                  a.createdAt ?? a.effectiveScheduledDate ?? DateTime(2000);
              DateTime dateB =
                  b.createdAt ?? b.effectiveScheduledDate ?? DateTime(2000);
              return dateB.compareTo(dateA);
            });

            allJobs.value = jobsWithSchedules;
            _deduplicateRecurringJobReferences(jobsWithSchedules);

            // Extract unique customers and months for filters
            var uniqueCustomers = jobsWithSchedules
                .map((j) => j.customerName)
                .toSet()
                .toList();
            uniqueCustomers.sort();
            customers.value = uniqueCustomers;

            isLoading.value = false;
          },
          onError: (e) {
            debugPrint('Error listening to jobs: $e');
            isLoading.value = false;
          },
        );
  }

  void _startDraftsListener() {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    _draftsSubscription = _db
        .collection('jobDrafts')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen(
          (snapshot) {
            var fetchedDrafts = snapshot.docs
                .map((doc) => HomeJobModel.fromFirestore(doc))
                .toList();

            // Sort drafts by updatedAt DESC
            fetchedDrafts.sort((a, b) {
              DateTime dateA = a.updatedAt ?? a.createdAt ?? DateTime(2000);
              DateTime dateB = b.updatedAt ?? b.createdAt ?? DateTime(2000);
              return dateB.compareTo(dateA);
            });

            drafts.value = fetchedDrafts;
          },
          onError: (e) {
            debugPrint('Error listening to drafts: $e');
          },
        );
  }

  void _startCustomersListener() {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    _customersSubscription = _db
        .collection('customers')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen(
          (snapshot) {
            var fetchedCustomers = snapshot.docs
                .map((doc) => Customer.fromFirestore(doc))
                .toList();

            // Sort alphabetically by name
            fetchedCustomers.sort(
              (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
            );

            customerModels.value = fetchedCustomers;
          },
          onError: (e) {
            debugPrint('Error listening to customers: $e');
          },
        );
  }

  bool get hasDraftJobs {
    return drafts.isNotEmpty ||
        allJobs.any((job) => job.status.toLowerCase() == 'draft');
  }

  List<HomeJobModel> get filteredJobs {
    // If Drafts filter is selected, return drafts list filtered by search/customer
    if (selectedFilter.value == "Drafts") {
      final draftList = drafts.isNotEmpty
          ? drafts
          : allJobs
                .where((job) => job.status.toLowerCase() == 'draft')
                .toList();

      return draftList.where((draft) {
        final query = searchText.value.toLowerCase();
        final matchesSearch =
            query.isEmpty ||
            draft.jobReference.toLowerCase().contains(query) ||
            draft.title.toLowerCase().contains(query) ||
            draft.customerName.toLowerCase().contains(query) ||
            draft.jobid.toLowerCase().contains(query);
        final matchesCustomer =
            selectedCustomer.value == "All" ||
            draft.customerId == selectedCustomer.value;
        final matchesAssigned = _matchesAssignedFilter(draft);
        return matchesSearch && matchesCustomer && matchesAssigned;
      }).toList();
    }

    final results = allJobs.where((job) {
      // 1. Search Query
      final query = searchText.value.toLowerCase();
      final matchesSearch =
          query.isEmpty ||
          job.jobReference.toLowerCase().contains(query) ||
          job.title.toLowerCase().contains(query) ||
          job.customerName.toLowerCase().contains(query) ||
          job.jobid.toLowerCase().contains(query) ||
          (job.tags?.any((t) => t.toString().toLowerCase().contains(query)) ??
              false);

      // 2. Tab Filter — matches React web logic exactly
      bool matchesFilter = true;
      switch (selectedFilter.value) {
        case "Recently Added":
          // Show ALL statuses, sorted by createdAt DESC (already done in listener)
          matchesFilter = true;
          break;
        // case "Confirmed":
        //   matchesFilter = job.status.toLowerCase() == "confirmed";
        //   break;
        case "Waiting":
          matchesFilter = job.status.toLowerCase() == "waiting";
          break;
        case "Scheduled":
          matchesFilter = job.status.toLowerCase() == "scheduled";
          break;
        case "Completed":
          matchesFilter = job.status.toLowerCase() == "completed";
          break;
        case "Skipped":
          matchesFilter = job.status.toLowerCase() == "skipped";
          break;
        case "Unpaid":
          matchesFilter =
              !job.isSiteVisit &&
              job.isCollectible &&
              (job.paymentStatus.toLowerCase() == "unpaid" ||
                  job.paymentStatus.toLowerCase() == "pending" ||
                  job.paymentStatus.toLowerCase() == "overdue" ||
                  job.paymentStatus.toLowerCase() == "partial");
          break;
        case "Rejected":
          matchesFilter = job.status.toLowerCase() == "rejected";
          break;
        case "Site Visits":
          matchesFilter = job.isSiteVisit;
          break;
        default:
          matchesFilter = true; // "All"
      }

      // 3. Customer Dropdown
      final matchesCustomer =
          selectedCustomer.value == "All" ||
          job.customerId == selectedCustomer.value;

      // 4. Month Dropdown
      // Matches web: Recently Added ignores Month and Date range filters
      bool matchesMonth = true;
      if (selectedFilter.value != "Recently Added" &&
          selectedMonth.value != "All") {
        final jobDate = job.effectiveScheduledDate ?? job.createdAt;
        if (jobDate != null) {
          final jobMonth = _formatMonthKey(jobDate);
          matchesMonth = jobMonth == selectedMonth.value;
        } else {
          matchesMonth = false;
        }
      }

      // 4.5 Custom Date Range
      bool matchesDateRange = true;
      if (selectedFilter.value != "Recently Added" &&
          (filterStartDate.value != null || filterEndDate.value != null)) {
        final jobDate = job.effectiveScheduledDate ?? job.createdAt;
        if (jobDate != null) {
          final jobDateTime = DateTime(
            jobDate.year,
            jobDate.month,
            jobDate.day,
          );

          if (filterStartDate.value != null) {
            final start = filterStartDate.value!;
            final startDate = DateTime(start.year, start.month, start.day);
            if (jobDateTime.isBefore(startDate)) {
              matchesDateRange = false;
            }
          }

          if (filterEndDate.value != null) {
            final end = filterEndDate.value!;
            final endDate = DateTime(end.year, end.month, end.day);
            if (jobDateTime.isAfter(endDate)) {
              matchesDateRange = false;
            }
          }
        } else {
          matchesDateRange = false;
        }
      }

      // 5. Hide Recurring Toggle
      final matchesRecurring = !hideRecurring.value || job.isRecurring != true;
      final matchesAssigned = _matchesAssignedFilter(job);

      return matchesSearch &&
          matchesFilter &&
          matchesCustomer &&
          matchesMonth &&
          matchesDateRange &&
          matchesAssigned &&
          matchesRecurring;
    }).toList();

    // Deduplicate recurring jobs by seriesId so only ONE representative job per series is shown on the dashboard.
    final List<HomeJobModel> deduplicatedResults = [];
    final Map<String, HomeJobModel> seriesMap = {};
    final now = DateTime.now();

    for (final job in results) {
      if (job.isRecurring && job.seriesId.isNotEmpty) {
        if (!seriesMap.containsKey(job.seriesId)) {
          seriesMap[job.seriesId] = job;
        } else {
          final existing = seriesMap[job.seriesId]!;
          final existingDate =
              existing.scheduledAt ?? existing.createdAt ?? DateTime(2000);
          final newDate = job.scheduledAt ?? job.createdAt ?? DateTime(2000);

          final existingDiff = existingDate.difference(now).inSeconds;
          final newDiff = newDate.difference(now).inSeconds;

          if (existingDiff >= 0 && newDiff >= 0) {
            if (newDiff < existingDiff) seriesMap[job.seriesId] = job;
          } else if (existingDiff < 0 && newDiff < 0) {
            if (newDiff > existingDiff) seriesMap[job.seriesId] = job;
          } else if (newDiff >= 0 && existingDiff < 0) {
            seriesMap[job.seriesId] = job;
          }
        }
      } else {
        deduplicatedResults.add(job);
      }
    }

    deduplicatedResults.addAll(seriesMap.values);

    // Sort to match web behaviour per tab:
    //  • Scheduled / Completed / Skipped → scheduledAt ASC (earliest first).
    //    Web uses `(a.scheduledAt || 0)` so null scheduledAt becomes epoch
    //    (0 ms = Jan 1970) which is the smallest value → no-date jobs appear FIRST.
    //  • Recently Added → createdAt DESC (strictly creation date, epoch 0 if null, newest first).
    //  • Everything else (All, Waiting, Rejected, Unpaid) → createdAt DESC fallback to scheduledAt.
    final filter = selectedFilter.value;
    if (filter == "Scheduled" ||
        filter == "Completed" ||
        filter == "Skipped") {
      // Epoch sentinel → no-date jobs sort to the top (matches web `|| 0` behaviour)
      // With doc.id tie-breaker matching Firestore document ID ascending order
      final epoch = DateTime.fromMillisecondsSinceEpoch(0);
      deduplicatedResults.sort((a, b) {
        final dateA = a.scheduledAt ?? a.effectiveScheduledDate ?? epoch;
        final dateB = b.scheduledAt ?? b.effectiveScheduledDate ?? epoch;
        final cmp = dateA.compareTo(dateB); // ascending — no-date (epoch) first
        if (cmp != 0) return cmp;
        return a.id.compareTo(b.id); // Firestore default doc.id ASC order
      });
    } else if (filter == "Recently Added") {
      // Matches web: strictly createdAt DESC (newest created first, no scheduledAt fallback)
      final epoch = DateTime.fromMillisecondsSinceEpoch(0);
      deduplicatedResults.sort((a, b) {
        final dateA = a.createdAt ?? epoch;
        final dateB = b.createdAt ?? epoch;
        return dateB.compareTo(dateA); // descending — newest created first
      });
    } else {
      deduplicatedResults.sort((a, b) {
        DateTime dateA = a.createdAt ?? a.scheduledAt ?? DateTime(2000);
        DateTime dateB = b.createdAt ?? b.scheduledAt ?? DateTime(2000);
        return dateB.compareTo(dateA); // descending — newest first
      });
    }

    // Matches web: Recently Added stays newest-first. Its name is the order.
    if (jobSort.value == 'az' && filter != "Recently Added") {
      deduplicatedResults.sort(compareJobsAlphabetically);
    }

    return deduplicatedResults;
  }

  String _formatMonthKey(DateTime date) {
    return "${date.year}-${date.month.toString().padLeft(2, '0')}";
  }

  bool _matchesAssignedFilter(HomeJobModel job) {
    if (selectedAssignedEmployees.isEmpty) return true;

    final assignedIds = job.assignedEmployees ?? [];
    final wantsUnassigned = selectedAssignedEmployees.contains('unassigned');
    if (wantsUnassigned && assignedIds.isEmpty) return true;

    return selectedAssignedEmployees.any(
      (empId) => empId != 'unassigned' && assignedIds.contains(empId),
    );
  }

  List<String> get availableMonths {
    final months = allJobs
        .map((j) => j.scheduledAt ?? j.createdAt)
        .whereType<DateTime>()
        .map((d) => _formatMonthKey(d))
        .toSet()
        .toList();
    months.sort((a, b) => b.compareTo(a)); // Newest first
    return months;
  }

  // ══════════════════════════════════════════════════════════════
  // JOB DELETION
  // ══════════════════════════════════════════════════════════════

  /// Deletes all 5 job media subcollections (beforePhotos, afterPhotos,
  /// generalPhotos, receipts, documents) plus their Storage files.
  /// Best-effort per-doc — a single failure does not abort the rest.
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

  /// Prunes embedded notification objects from notifications/{tenantId} that
  /// reference this job. Best-effort — never blocks job deletion.
  /// Uses a plain get+update (no transaction) to avoid the FlutterFire
  /// EventChannel teardown issue that causes MissingPluginException.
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

  /// Orchestrates all best-effort cleanup of job-owned data before the core
  /// deletion batch. Matches Web cleanupJobOwnedData() behaviour exactly.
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

    // 3. Flat notifications docs with top-level or metadata jobId (best-effort)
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

  /// Entry point: shows confirmation sheet then delegates to _performDeletion.
  /// Only exposed to owners — employees must not see the delete control.
  Future<void> deleteJob(HomeJobModel job) async {
    // Owner-only guard
    // final role = AppPreferences.getRole();
    // if (role != 'owner') return;

    final hasGeneratedSeries = job.seriesId.isNotEmpty;

    showModalBottomSheet(
      context: Get.context!,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DeleteJobBottomSheet(
        jobName: job.title,
        isRecurring: hasGeneratedSeries,
        isSiteVisit: job.isSiteVisit,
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
    isDeleting.value = true;
    deletingTitle.value = deleteSeries
        ? 'Deleting Recurring Series'
        : 'Deleting Job';
    deletingMessage.value = deleteSeries
        ? 'Please wait, deleting all jobs in this recurring series. This may take a few moments...'
        : 'Please wait, deleting job...';

    // Show non-dismissible spinning progress modal
    DeletingProgressDialog.show(
      title: deletingTitle.value,
      message: deletingMessage.value,
    );

    try {
      final String? tenantId = AppPreferences.getTenantId();
      if (tenantId == null || tenantId.isEmpty) {
        throw Exception('Tenant ID not found. Cannot delete job.');
      }

      final cleanupFailures = <String>[];

      if (deleteSeries && job.seriesId.isNotEmpty) {
        final seriesSnap = await _db
            .collection('jobs')
            .where('recurringJobId', isEqualTo: job.seriesId)
            .where('tenantId', isEqualTo: tenantId)
            .get();

        // Step 1: concurrent cleanup for jobs in the series (batches of 6)
        final docs = seriesSnap.docs;
        const chunkSize = 6;
        for (var i = 0; i < docs.length; i += chunkSize) {
          final chunk = docs.sublist(
            i,
            i + chunkSize > docs.length ? docs.length : i + chunkSize,
          );
          await Future.wait(
            chunk.map((doc) => _cleanupJobOwnedData(doc.id, tenantId)),
          );
        }

        // Step 2: batch-delete tasks + job docs (split at 490 ops)
        // Counters are updated AFTER all batches succeed.
        const batchLimit = 490;
        WriteBatch currentBatch = _db.batch();
        int opCount = 0;
        final List<WriteBatch> batches = [];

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

        // Step 3: delete recurring definition (best-effort, after core deletes)
        try {
          await _db
              .collection('recurringJobDefinitions')
              .doc(job.seriesId)
              .delete();
        } catch (e) {
          debugPrint(
            'Could not delete recurringJobDefinitions/${job.seriesId}: $e',
          );
        }

        // Step 4: update counters AFTER successful deletes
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
          } catch (e) {
            debugPrint('Could not update customer ${entry.key} activeJobs: $e');
          }
        }
      } else {
        // ── Single job deletion ───────────────────────────────────────
        // Delete the job and linked site visit atomically so a permission
        // failure cannot leave only one of the two records behind.
        final svId = job.siteVisitId ?? (job.origin?['siteVisitId'] as String?);
        final coreBatch = _db.batch()
          ..delete(_db.collection('jobs').doc(job.id));
        if (svId != null && svId.isNotEmpty) {
          coreBatch.delete(_db.collection('siteVisits').doc(svId));
        }
        await coreBatch.commit();

        // Ancillary data is cleaned only after the core records are deleted.
        await _cleanupJobOwnedData(job.id, tenantId);

        try {
          final taskSnap = await _db
              .collection('tasks')
              .where('jobId', isEqualTo: job.id)
              .get();
          for (final task in taskSnap.docs) {
            try {
              await task.reference.delete();
            } catch (e) {
              cleanupFailures.add('task ${task.id}');
              debugPrint('Could not delete task ${task.id}: $e');
            }
          }
        } catch (e) {
          cleanupFailures.add('tasks for job ${job.id}');
          debugPrint('Could not load tasks for job ${job.id}: $e');
        }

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

        // Step 3: update counters AFTER successful deletes (only for normal jobs)
        if (!job.isSiteVisit) {
          try {
            await _db.collection('tenants').doc(tenantId).update({
              'jobCount': FieldValue.increment(-1),
            });
          } catch (e) {
            debugPrint('Could not update tenant jobCount: $e');
          }
          if (job.customerId.isNotEmpty) {
            try {
              await _db.collection('customers').doc(job.customerId).update({
                'activeJobs': FieldValue.increment(-1),
              });
            } catch (e) {
              debugPrint(
                'Could not update customer ${job.customerId} activeJobs: $e',
              );
            }
          }
        }
      }

      DeletingProgressDialog.hide();

      AppSnackbar().show(
        title: cleanupFailures.isEmpty ? 'Deleted' : 'Deleted with warnings',
        message: cleanupFailures.isEmpty
            ? (deleteSeries
                  ? 'Recurring series deleted successfully'
                  : 'Job deleted successfully')
            : 'Job deleted, but some linked records could not be removed. See logs for details.',
        type: cleanupFailures.isEmpty ? SnackType.success : SnackType.warning,
      );
    } on FirebaseException catch (e) {
      DeletingProgressDialog.hide();
      debugPrint('Failed to delete: $e');
      AppSnackbar().show(
        title: 'Error',
        message: e.code == 'permission-denied' && !deleteSeries
            ? 'Firestore rules denied this deletion. The job and linked site visit were kept; check owner delete permissions for jobs and siteVisits.'
            : 'Failed to delete: $e',
        type: SnackType.error,
      );
    } catch (e) {
      DeletingProgressDialog.hide();
      debugPrint('Failed to delete: $e');
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to delete: $e',
        type: SnackType.error,
      );
    } finally {
      isDeleting.value = false;
      DeletingProgressDialog.hide();
    }
  }

  // Job Reference counter is NOT decremented on deletion.
  // Web implementation is forward-only: deleting JOB-003 does not rewind the
  // next reference back to JOB-003. This matches current Web behaviour.

  /// Resets the filter sheet. Search, status tab and sort are left as they are.
  void clearFilters() {
    selectedCustomer.value = 'All';
    selectedMonth.value = 'All';
    filterStartDate.value = null;
    filterEndDate.value = null;
    selectedAssignedEmployees.clear();
    hideRecurring.value = false;
  }

  /// Clears the search field and reactive value together.
  void clearSearch() {
    searchController.clear();
    searchText.value = '';
  }

  Future<void> deleteDraft(HomeJobModel draft) async {
    final String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return;

    try {
      await _db.collection('jobDrafts').doc(draft.id).delete();
      AppSnackbar().show(
        title: 'Draft Deleted',
        message: 'Draft removed successfully',
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint('Failed to delete draft: $e');
    }
  }

  void _startTenantListener() {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    _tenantSubscription = _db
        .collection('tenants')
        .doc(tenantId)
        .snapshots()
        .listen(
          (doc) {
            if (doc.exists) {
              tenantData.value = doc.data() as Map<String, dynamic>;
            }
          },
          onError: (e) {
            debugPrint('Error listening to tenant: $e');
          },
        );
  }

  /// Toggles the per-job [syncToAccounting] flag and persists it to Firestore.
  Future<void> toggleSyncToAccounting(HomeJobModel job, bool newValue) async {
    try {
      await _db.collection('jobs').doc(job.id).update({
        'syncToAccounting': newValue,
      });
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to update sync setting: $e',
        type: SnackType.error,
      );
    }
  }

  Future<void> handleSyncToAccounting(HomeJobModel job) async {
    if (syncingJobs.contains(job.id)) return;
    if (!isAccountingConnected) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Please connect your accounting software in Profile settings',
        type: SnackType.error,
      );
      return;
    }
    if (job.syncToAccounting == false) {
      AppSnackbar().show(
        title: 'Warning',
        message: 'This job is excluded from accounting sync',
        type: SnackType.warning,
      );
      return;
    }
    if (!canManuallySync(job)) {
      AppSnackbar().show(
        title: 'Warning',
        message: 'Only completed jobs or jobs with a generated invoice can be synced',
        type: SnackType.warning,
      );
      return;
    }
    if (isJobSynced(job)) {
      AppSnackbar().show(
        title: 'Info',
        message: 'This job is already synced',
        type: SnackType.info,
      );
      return;
    }

    syncingJobs.add(job.id);
    try {
      final provider = accountingProvider;
      final providerName = provider == 'quickbooks' ? 'QuickBooks' : 'Xero';

      AppSnackbar().show(
        title: 'Syncing',
        message: 'Syncing to $providerName...',
        type: SnackType.info,
      );

      final tenantId = AppPreferences.getTenantId() ?? '';
      if (provider == 'quickbooks') {
        final callable =
            FirebaseFunctions.instance.httpsCallable('syncJobToQuickBooks');
        final result = await callable.call({
          'tenantId': tenantId,
          'jobId': job.id,
        });
        if (result.data != null && result.data['success'] == true) {
          AppSnackbar().show(
            title: 'Success',
            message: 'Job synced to QuickBooks!',
            type: SnackType.success,
          );
        } else {
          final errorMsg = result.data?['message'] ?? 'Failed to sync job';
          AppSnackbar().show(
            title: 'Error',
            message: errorMsg,
            type: SnackType.error,
          );
        }
      } else {
        _showXeroResult(await _syncJobToXero(tenantId, job.id));
      }
    } on XeroCallFailure catch (e) {
      final notGenerated = isXeroNotGeneratedError(e.message);
      AppSnackbar().show(
        title: notGenerated ? 'Info' : 'Error',
        message: xeroErrorMessage(e.message),
        type: notGenerated ? SnackType.info : SnackType.error,
      );
    } catch (error) {
      debugPrint('Sync error: $error');
      String errorMessage = 'Failed to sync job';
      final errStr = error.toString();
      if (errStr.contains('Token refresh failed')) {
        errorMessage =
            'Connection expired. Please reconnect your accounting software in Profile settings';
      } else if (errStr.contains('not connected')) {
        errorMessage =
            'Accounting software not connected. Please connect in Profile settings';
      } else {
        errorMessage = error.toString();
      }
      AppSnackbar().show(
        title: 'Error',
        message: errorMessage,
        type: SnackType.error,
      );
    } finally {
      syncingJobs.remove(job.id);
    }
  }

  /// A generated invoice (for example a deposit) can be synced to Xero before
  /// its job is completed.
  bool canManuallySync(HomeJobModel job) => accountingProvider == 'xero'
      ? canManuallySyncXeroJob(job.status, _invoicesFor(job.id))
      : job.status.toLowerCase() == 'completed';

  List<InvoiceDocumentModel> _invoicesFor(String jobId) =>
      jobInvoices[jobId] ?? const [];

  /// The invoice whose state to show for a job. Invoice documents only carry
  /// sync state for Xero; QuickBooks tracks it on the job.
  InvoiceDocumentModel? xeroInvoiceFor(String jobId) =>
      accountingProvider == 'xero'
      ? invoiceForSyncDisplay(_invoicesFor(jobId))
      : null;

  /// Job-level sync lets the backend pick the invoices (deposit first). Only a
  /// recovery names one, and only when the owner syncs that job: as on the web,
  /// a bulk run never forces a recovery.
  Future<XeroSyncResult> _syncJobToXero(
    String tenantId,
    String jobId, {
    bool allowRecovery = true,
  }) {
    final recovery = allowRecovery
        ? recoverableInvoice(_invoicesFor(jobId))
        : null;
    return recovery == null
        ? XeroService.syncJob(tenantId: tenantId, jobId: jobId)
        : XeroService.syncInvoice(
            tenantId: tenantId,
            jobId: jobId,
            invoiceId: recovery.id,
            recovery: true,
          );
  }

  void _showXeroResult(XeroSyncResult result) {
    AppSnackbar().show(
      title: result.success
          ? 'Success'
          : (result.isNotGenerated ? 'Info' : 'Xero Sync'),
      message: result.summary,
      type: result.success
          ? SnackType.success
          : (result.isNotGenerated ? SnackType.info : SnackType.warning),
    );
  }

  bool isJobSynced(HomeJobModel job) => accountingProvider == 'xero'
      ? isXeroJobSynced(_invoicesFor(job.id), job.accountingSync)
      : job.accountingSync?['synced'] == true;

  /// The jobs a bulk sync covers.
  List<HomeJobModel> get unsyncedCompletedJobs {
    return allJobs.where((job) {
      if (job.syncToAccounting == false) return false;
      return accountingProvider == 'xero'
          ? isXeroJobBulkSyncable(
              job.status,
              _invoicesFor(job.id),
              job.accountingSync,
            )
          : canManuallySync(job) && !isJobSynced(job);
    }).toList();
  }

  Future<void> handleBulkSync() async {
    if (!isAccountingConnected) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Connect accounting software in Profile settings first',
        type: SnackType.error,
      );
      return;
    }

    final completedUnsyncedJobs = unsyncedCompletedJobs;

    if (completedUnsyncedJobs.isEmpty) {
      AppSnackbar().show(
        title: 'Info',
        message: 'No invoices to sync',
        type: SnackType.info,
      );
      return;
    }

    final providerName = accountingProvider == 'quickbooks'
        ? 'QuickBooks'
        : 'Xero';

    // Show Confirmation Dialog
    Get.dialog(
      AlertDialog(
        title: const Text('Bulk Sync'),
        content: Text(
          'Sync ${completedUnsyncedJobs.length} job${completedUnsyncedJobs.length > 1 ? 's' : ''} to $providerName?',
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              Get.back();
              _performBulkSync(completedUnsyncedJobs);
            },
            child: const Text('Sync'),
          ),
        ],
      ),
    );
  }

  Future<void> _performBulkSync(
    List<HomeJobModel> completedUnsyncedJobs,
  ) async {
    final provider = accountingProvider;
    final providerName = provider == 'quickbooks' ? 'QuickBooks' : 'Xero';
    final functionName = provider == 'quickbooks'
        ? 'syncJobToQuickBooks'
        : 'syncJobToXero';

    // Show persistent loading dialog / progress
    final RxInt syncedCount = 0.obs;
    final total = completedUnsyncedJobs.length;

    Get.dialog(
      WillPopScope(
        onWillPop: () async => false,
        child: AlertDialog(
          content: Row(
            children: [
              const CircularProgressIndicator(color: primary),
              const SizedBox(width: 20),
              Expanded(
                child: Obx(
                  () => Text(
                    'Syncing... ${syncedCount.value}/$total jobs to $providerName',
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: false,
    );

    int synced = 0;
    int failed = 0;
    final report = XeroBulkSyncReport();

    for (final job in completedUnsyncedJobs) {
      final label = job.jobReference.isNotEmpty ? job.jobReference : job.id;
      try {
        final tenantId = AppPreferences.getTenantId() ?? '';
        if (provider == 'quickbooks') {
          final callable = FirebaseFunctions.instance.httpsCallable(functionName);
          final result = await callable.call({
            'tenantId': tenantId,
            'jobId': job.id,
          });
          if (result.data != null && result.data['success'] == true) {
            synced++;
          } else {
            failed++;
          }
        } else {
          report.addResult(
            label,
            await _syncJobToXero(tenantId, job.id, allowRecovery: false),
          );
        }
      } on XeroCallFailure catch (e) {
        report.addError(label, e.message);
      } catch (e) {
        debugPrint('Bulk sync job failure for job ${job.id}: $e');
        if (provider == 'quickbooks') {
          failed++;
        } else {
          report.addError(label, e.toString());
        }
      }
      syncedCount.value++;
    }

    // Close the loading progress dialog
    if (Get.isDialogOpen ?? false) {
      Get.back();
    }

    if (provider != 'quickbooks') {
      Get.dialog(
        AlertDialog(
          title: Text('Xero sync: ${report.headline}'),
          content: SingleChildScrollView(child: Text(report.lines.join('\n'))),
          actions: [
            TextButton(onPressed: () => Get.back(), child: const Text('Close')),
          ],
        ),
      );
    } else if (synced > 0) {
      AppSnackbar().show(
        title: 'Success',
        message:
            '✓ Synced $synced job${synced > 1 ? 's' : ''}${failed > 0 ? ', $failed failed' : ''}',
        type: SnackType.success,
      );
    } else if (failed > 0) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to sync $failed jobs',
        type: SnackType.error,
      );
    }
  }

  void _deduplicateRecurringJobReferences(
    List<HomeJobModel> fetchedJobs,
  ) async {
    // Group ALL jobs by jobReference (case-insensitive) to find any duplicates globally
    final Map<String, List<HomeJobModel>> refGroups = {};
    for (final job in fetchedJobs) {
      final ref = job.jobReference.trim().toUpperCase();
      if (ref.isNotEmpty) {
        refGroups.putIfAbsent(ref, () => []).add(job);
      }
    }

    final List<Future<void>> updates = [];
    final Map<String, int> localMaxNumbers = {};

    for (final entry in refGroups.entries) {
      final duplicateJobs = entry.value;
      if (duplicateJobs.length < 2) continue; // No duplicates

      // Sort by createdAt ascending (oldest keeps the reference, newer ones get incremented)
      duplicateJobs.sort((a, b) {
        final dateA = a.createdAt ?? a.scheduledAt ?? DateTime(2000);
        final dateB = b.createdAt ?? b.scheduledAt ?? DateTime(2000);
        return dateA.compareTo(dateB);
      });

      final firstJob = duplicateJobs.first;
      final firstRef = firstJob.jobReference.trim();

      // Parse prefix and number
      final match = RegExp(r'^(.*?)(\d+)$').firstMatch(firstRef);
      if (match == null) continue;
      final prefix = match.group(1)!;
      final originalPadding = match.group(2)!.length;

      for (int i = 1; i < duplicateJobs.length; i++) {
        final job = duplicateJobs[i];

        // Find max number for this prefix
        int maxNum = 0;
        if (localMaxNumbers.containsKey(prefix.toUpperCase())) {
          maxNum = localMaxNumbers[prefix.toUpperCase()]!;
        } else {
          final regexPattern = RegExp(
            '^${RegExp.escape(prefix)}(\\d+)\$',
            caseSensitive: false,
          );
          for (final j in fetchedJobs) {
            final ref = j.jobReference.trim();
            final m = regexPattern.firstMatch(ref);
            if (m != null) {
              final n = int.tryParse(m.group(1) ?? '0') ?? 0;
              if (n > maxNum) maxNum = n;
            }
          }
        }

        final nextNum = maxNum + 1;
        localMaxNumbers[prefix.toUpperCase()] = nextNum;

        final nextRef =
            '$prefix${nextNum.toString().padLeft(originalPadding, '0')}';

        // Add to batch update
        updates.add(
          _db
              .collection('jobs')
              .doc(job.id)
              .update({
                'jobReference': nextRef,
                'title': nextRef,
                'updatedAt': FieldValue.serverTimestamp(),
              })
              .catchError((e) {
                debugPrint("Error deduplicating job ${job.id}: $e");
              }),
        );
      }
    }

    if (updates.isNotEmpty) {
      await Future.wait(updates);
    }
  }

  void _startInvoicesListener() {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    _invoicesSubscription = _db
        .collection('invoices')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen((snap) {
      final byJob = <String, List<InvoiceDocumentModel>>{};
      for (var doc in snap.docs) {
        try {
          final inv = InvoiceDocumentModel.fromFirestore(doc);
          if (inv.jobId != null &&
              inv.jobId!.isNotEmpty &&
              !inv.isRevenueStub) {
            byJob.putIfAbsent(inv.jobId!, () => []).add(inv);
          }
        } catch (e) {
          debugPrint('Error parsing invoice ${doc.id}: $e');
        }
      }
      jobInvoices.value = byJob;
    }, onError: (err) {
      debugPrint('Error listening to invoices: $err');
    });
  }

  @override
  void onClose() {
    _jobsSnapshotVersion++;
    searchController.dispose();
    _jobsSubscription?.cancel();
    _draftsSubscription?.cancel();
    _tenantSubscription?.cancel();
    _customersSubscription?.cancel();
    _invoicesSubscription?.cancel();
    super.onClose();
  }
}
