import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/configure/custom_snackbar.dart';

class JobReportingCardWizardController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── Step State ───────────────────────────────────────────────────────────
  final RxInt currentStep = 1.obs; // 1: Job, 2: Engineers, 3: Review

  // ── Data: Jobs ───────────────────────────────────────────────────────────
  final RxList<HomeJobModel> allJobs = <HomeJobModel>[].obs;
  final RxList<HomeJobModel> filteredJobs = <HomeJobModel>[].obs;
  final Rxn<HomeJobModel> selectedJob = Rxn<HomeJobModel>();
  final RxBool isLoadingJobs = true.obs;
  final TextEditingController jobSearchCtrl = TextEditingController();

  // ── Data: Filters ────────────────────────────────────────────────────────
  final RxBool showFilters = false.obs;
  final Rxn<DateTime> filterStartDate = Rxn<DateTime>();
  final Rxn<DateTime> filterEndDate = Rxn<DateTime>();

  // ── Data: Engineers ──────────────────────────────────────────────────────
  final RxList<Map<String, dynamic>> allEngineers = <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> selectedEngineers = <Map<String, dynamic>>[].obs;
  final RxBool isLoadingEngineers = true.obs;

  StreamSubscription? _jobsSub;
  StreamSubscription? _engineersSub;

  @override
  void onInit() {
    super.onInit();
    _loadJobs();
    _loadEngineers();

    jobSearchCtrl.addListener(() {
      _filterJobs(jobSearchCtrl.text);
    });
  }

  @override
  void onClose() {
    _jobsSub?.cancel();
    _engineersSub?.cancel();
    jobSearchCtrl.dispose();
    super.onClose();
  }

  // ── Load Data ────────────────────────────────────────────────────────────

  void _loadJobs() {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) {
      isLoadingJobs.value = false;
      return;
    }

    _jobsSub = _db
        .collection('jobs')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen(
      (snap) {
        final jobs = snap.docs.map((doc) => HomeJobModel.fromFirestore(doc)).toList();
        // Sort by createdAt descending
        jobs.sort((a, b) {
          final dateA = a.createdAt ?? DateTime(2000);
          final dateB = b.createdAt ?? DateTime(2000);
          return dateB.compareTo(dateA);
        });
        
        allJobs.assignAll(jobs);
        _filterJobs(jobSearchCtrl.text);
        isLoadingJobs.value = false;
      },
      onError: (e) {
        debugPrint('Error loading jobs: $e');
        isLoadingJobs.value = false;
      },
    );
  }

  void _loadEngineers() {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) {
      isLoadingEngineers.value = false;
      return;
    }

    _engineersSub = _db
        .collection('users')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen(
      (snap) {
        allEngineers.assignAll(
          snap.docs.map((doc) => <String, dynamic>{'id': doc.id, ...doc.data()}),
        );
        isLoadingEngineers.value = false;
      },
      onError: (e) {
        debugPrint('Error loading engineers: $e');
        isLoadingEngineers.value = false;
      },
    );
  }

  // ── Step 1: Jobs ─────────────────────────────────────────────────────────

  void toggleFilters() {
    showFilters.value = !showFilters.value;
  }

  void setFilterStartDate(DateTime? date) {
    filterStartDate.value = date;
    _filterJobs(jobSearchCtrl.text);
  }

  void setFilterEndDate(DateTime? date) {
    filterEndDate.value = date;
    _filterJobs(jobSearchCtrl.text);
  }

  void _filterJobs(String query) {
    final q = query.toLowerCase();
    filteredJobs.assignAll(allJobs.where((job) {
      bool matchesSearch = true;
      if (q.isNotEmpty) {
        final ref = job.jobReference.toLowerCase();
        final title = job.title.toLowerCase();
        final cust = job.customerName.toLowerCase();
        matchesSearch = ref.contains(q) || title.contains(q) || cust.contains(q);
      }

      bool matchesDate = true;
      if (filterStartDate.value != null || filterEndDate.value != null) {
        final jobDate = job.createdAt;
        if (jobDate != null) {
          if (filterStartDate.value != null) {
            final start = DateTime(
                filterStartDate.value!.year,
                filterStartDate.value!.month,
                filterStartDate.value!.day);
            final jobD = DateTime(jobDate.year, jobDate.month, jobDate.day);
            if (jobD.isBefore(start)) {
              matchesDate = false;
            }
          }
          if (filterEndDate.value != null) {
            final end = DateTime(
                filterEndDate.value!.year,
                filterEndDate.value!.month,
                filterEndDate.value!.day);
            final jobD = DateTime(jobDate.year, jobDate.month, jobDate.day);
            if (jobD.isAfter(end)) {
              matchesDate = false;
            }
          }
        } else {
          // If the job has no date but we are filtering by date, exclude it?
          // For now, let's include it or exclude it based on requirement. Let's exclude it.
          matchesDate = false;
        }
      }

      return matchesSearch && matchesDate;
    }));
  }

  void selectJob(HomeJobModel job) {
    selectedJob.value = job;
    _preSelectEngineers(job);
  }

  void _preSelectEngineers(HomeJobModel job) {
    // Look at assignedEmployees first, then tasks/employeeTasks
    final assignedIds = <String>{};
    
    if (job.assignedEmployees != null) {
      assignedIds.addAll(job.assignedEmployees!.map((e) => e.toString()));
    } else if (job.effectiveTasks.isNotEmpty) {
      for (final t in job.effectiveTasks) {
        if (t is Map && t['employeeId'] != null) {
          assignedIds.add(t['employeeId'].toString());
        }
      }
    }

    selectedEngineers.assignAll(
      allEngineers.where((e) => assignedIds.contains(e['id'])),
    );
  }

  // ── Step 2: Engineers ────────────────────────────────────────────────────

  void toggleEngineer(Map<String, dynamic> emp) {
    final id = emp['id'] as String;
    if (selectedEngineers.any((e) => e['id'] == id)) {
      selectedEngineers.removeWhere((e) => e['id'] == id);
    } else {
      selectedEngineers.add(emp);
    }
  }

  bool isEngineerSelected(String id) =>
      selectedEngineers.any((e) => e['id'] == id);

  String get currentUserEmail => AppPreferences.getEmail() ?? '';

  // ── Navigation ───────────────────────────────────────────────────────────

  void nextStep() {
    if (currentStep.value == 1 && selectedJob.value == null) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Please select a job to continue.',
        type: SnackType.error,
      );
      return;
    }
    if (currentStep.value == 2 && selectedEngineers.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Please select at least one engineer.',
        type: SnackType.error,
      );
      return;
    }
    
    if (currentStep.value < 3) {
      currentStep.value++;
    } else {
      // Create job card (Navigate to the detailed form screen)
      final job = selectedJob.value!;
      final engineerIds = selectedEngineers.map((e) => e['id'] as String).toList();
      final engineerNames = selectedEngineers.map((e) {
        final name = e['displayName'] as String?;
        if (name != null && name.isNotEmpty) return name;
        
        String fallback = '${e['firstName'] ?? ''} ${e['lastName'] ?? ''}'.trim();
        if (fallback.isEmpty) {
          final email = e['email'] as String? ?? '';
          if (email.contains('@')) {
            fallback = email.split('@')[0];
          } else {
            fallback = 'Unknown';
          }
        }
        return fallback;
      }).toList();

      Get.offNamed(Routes.createJobReportingCard, arguments: {
        'initialJob': job,
        'engineerIds': engineerIds,
        'engineerNames': engineerNames,
      });
    }
  }

  void prevStep() {
    if (currentStep.value > 1) {
      currentStep.value--;
    } else {
      Get.back();
    }
  }
}
