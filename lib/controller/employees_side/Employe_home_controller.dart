import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/services/communication_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

class EmployeHomeController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  // ── Date Range state ────────────────────────────────────────────────────────
  var preset = 'day'.obs; // 'day', 'week', 'month', 'custom'
  var startDate = Rx<DateTime>(DateTime.now());
  var endDate = Rx<DateTime>(DateTime.now());
  var customStart = Rxn<DateTime>();
  var customEnd = Rxn<DateTime>();
  Rx<DateTime> get selectedDate => startDate;

  var selectedFilter = "Today's Jobs".obs;
  var showSiteVisitsOnly = false.obs;
  var greeting = ''.obs;
  var userName = 'User'.obs;
  var isLoading = false.obs;
  var certificatesEnabled = false.obs;
  var wasteManagementEnabled = false.obs;
  var wasteManagementPackEnabled = false.obs;

  // Search & Extra Filters
  var searchText = ''.obs;
  var selectedCustomer = 'All'.obs;
  var selectedMonth = 'All'.obs;
  var customers = <String>[].obs;

  // Job lists
  var allJobs = <HomeJobModel>[].obs;
  var allTasks = <String, Map<String, dynamic>>{}.obs; // taskId -> taskData
  final Map<String, StreamSubscription> _taskSubscriptions = {};

  // Task Management
  var isSelectionMode = false.obs;
  var selectedTasks =
      <String>{}.obs; // stores task identifiers (e.g., jobID_taskID)
  var expandedJobs = <String>{}.obs;

  // Stats
  var todayCompleted = 0.obs;
  var todayRemaining = 0.obs;
  var todayTotal = 0.obs;
  var inProgressCount = 0.obs;
  var upcomingCount = 0.obs;
  var completedCountTotal = 0.obs;
  var overdueCount = 0.obs;
  var todayCount = 0.obs;

  Timer? _greetingTimer;
  StreamSubscription? _jobsSubscription;
  StreamSubscription? _tenantSubscription;
  StreamSubscription?
  _authSubscription; // Waits for auth to be ready before starting listeners

  @override
  void onInit() {
    super.onInit();
    setPreset('day');
    updateGreeting();
    _greetingTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => updateGreeting(),
    );
    _startWhenReady();
  }

  /// Starts listeners when BOTH session preferences AND Firebase auth are ready.
  void _startWhenReady() {
    final String tenantId = AppPreferences.getTenantId() ?? '';
    final String userId = AppPreferences.getUserId() ?? '';

    if (tenantId.isEmpty || userId.isEmpty) {
      isLoading.value = true;
      _waitForAuthState();
      return;
    }

    // Preferences ready + Firebase auth confirmed → start immediately
    if (_auth.currentUser != null) {
      _listenToTenantFeatures();
      _listenToJobs();
      return;
    }

    // Preferences ready but Firebase auth not yet propagated → wait briefly
    isLoading.value = true;
    _waitForAuthState();
  }

  void _waitForAuthState() {
    _authSubscription = _auth.authStateChanges().listen((user) {
      if (user != null) {
        _authSubscription?.cancel();
        _authSubscription = null;
        _listenToTenantFeatures();
        _listenToJobs();
      }
    });
    Future.delayed(const Duration(seconds: 8), () {
      if (isLoading.value && _authSubscription != null) {
        _authSubscription?.cancel();
        _authSubscription = null;
        isLoading.value = false;
        debugPrint('EmployeHomeController: Timed out waiting for session.');
      }
    });
  }

  Future<void> refreshData() async {
    updateGreeting();
    _calculateStats();
  }

  @override
  void onClose() {
    _greetingTimer?.cancel();
    _jobsSubscription?.cancel();
    _tenantSubscription?.cancel();
    _authSubscription?.cancel();
    for (var sub in _taskSubscriptions.values) {
      sub.cancel();
    }
    super.onClose();
  }

  // ── Logic ────────────────────────────────────────────────────────────────────

  void updateGreeting() {
    final hour = DateTime.now().hour;
    if (hour >= 5 && hour < 12) {
      greeting.value = "Good morning,";
    } else if (hour >= 12 && hour < 17) {
      greeting.value = "Good afternoon,";
    } else if (hour >= 17 && hour < 21) {
      greeting.value = "Good evening,";
    } else {
      greeting.value = "Good night,";
    }
  }

  void _listenToTenantFeatures() {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return;

    _tenantSubscription = _firestore
        .collection('tenants')
        .doc(tenantId)
        .snapshots()
        .listen(
          (snap) {
            if (snap.exists) {
              final data = snap.data();
              certificatesEnabled.value =
                  data?['features']?['certificatesEnabled'] ?? false;
              wasteManagementEnabled.value =
                  data?['features']?['wasteManagementEnabled'] ?? false;
              wasteManagementPackEnabled.value =
                  data?['features']?['wasteManagementPackEnabled'] ?? false;
            }
          },
          onError: (e) {
            debugPrint(
              "EmployeHomeController: Error listening to tenant features: $e",
            );
            _handleFirestoreError(e);
          },
        );
  }

  void _listenToJobs() {
    // By the time this is called, auth is confirmed by _startWhenReady().
    // All preferences are guaranteed to be set by SignInController before navigation.
    final String tenantId = AppPreferences.getTenantId() ?? '';
    if (tenantId.isEmpty) {
      debugPrint(
        'EmployeHomeController: tenantId is empty, cannot listen to jobs.',
      );
      isLoading.value = false;
      return;
    }

    // Set userName immediately from preferences
    userName.value =
        AppPreferences.getDisplayName() ??
        _auth.currentUser?.displayName ??
        'User';

    isLoading.value = true;

    _jobsSubscription?.cancel();
    _jobsSubscription = _firestore
        .collection('jobs')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen(
          (snapshot) {
            // Robust document parsing with per-item try-catch
            var fetchedJobs = <HomeJobModel>[];
            for (var doc in snapshot.docs) {
              try {
                final job = HomeJobModel.fromFirestore(doc);
                final s = job.status.toLowerCase();
                // Match website: status IN ["scheduled", "completed", "created"]
                if (job.isSiteVisit ||
                    s == 'scheduled' ||
                    s == 'completed' ||
                    s == 'created') {
                  // We fetch all valid jobs to allow filtering into active vs completed tabs
                  fetchedJobs.add(job);
                }
              } catch (e) {
                debugPrint(
                  "EmployeHomeController: Error parsing job doc ${doc.id}: $e",
                );
              }
            }

            // Sort jobs mostly by creation date (descending), fallback to scheduled date
            fetchedJobs.sort((a, b) {
              DateTime dateA = a.createdAt ?? a.scheduledAt ?? DateTime(2000);
              DateTime dateB = b.createdAt ?? b.scheduledAt ?? DateTime(2000);
              return dateB.compareTo(dateA);
            });

            allJobs.value = fetchedJobs;
            _syncTasksForJobs(fetchedJobs);

            // Extract unique customers for dropdown
            var uniqueCustomers = fetchedJobs
                .map((j) => j.customerName)
                .toSet()
                .toList();
            uniqueCustomers.sort();
            customers.value = uniqueCustomers;

            _calculateStats();
            isLoading.value = false;
          },
          onError: (e) {
            debugPrint("EmployeHomeController: Firestore error: $e");
            isLoading.value = false;
            _handleFirestoreError(e);
          },
        );
  }

  void _handleFirestoreError(dynamic e) {
    final errorString = e.toString().toLowerCase();
    if (errorString.contains('permission-denied') ||
        errorString.contains('permission_denied')) {
      _forceLogout();
    }
  }

  void _forceLogout() async {
    await FirebaseAuth.instance.signOut();
    await AppPreferences.clearUserSession();
    Get.offAllNamed(Routes.signIn);
    AppSnackbar().show(
      title: "Session Expired",
      message: "Your session has expired. Please log in again.",
      type: SnackType.warning,
    );
  }

  void _syncTasksForJobs(List<HomeJobModel> jobs) {
    final currentJobIds = jobs.map((j) => j.id).toSet();

    // Remove subscriptions for jobs that are no longer in our list
    final removedIds = _taskSubscriptions.keys
        .where((id) => !currentJobIds.contains(id))
        .toList();
    for (var id in removedIds) {
      _taskSubscriptions[id]?.cancel();
      _taskSubscriptions.remove(id);
    }

    // Add new subscriptions for tasks
    for (var job in jobs) {
      if (!_taskSubscriptions.containsKey(job.id)) {
        _taskSubscriptions[job.id] = _firestore
            .collection('tasks')
            .where('jobId', isEqualTo: job.id)
            .snapshots()
            .listen((snap) {
              for (var change in snap.docChanges) {
                if (change.type == DocumentChangeType.removed) {
                  allTasks.remove(change.doc.id);
                } else {
                  final data = change.doc.data() as Map<String, dynamic>;
                  data['id'] = change.doc.id;
                  allTasks[change.doc.id] = data;
                }
              }
              allTasks.refresh();
              _calculateStats(); // Recalculate stats when tasks update
            });
      }
    }
  }

  List<Map<String, dynamic>> getJobTasks(HomeJobModel job) {
    // 1. ALWAYS prioritize 'todos' if they exist, as this is the modern web app standard.
    if (job.todos != null && job.todos!.isNotEmpty) {
      return job.todos!.map((t) {
        if (t is Map) {
          final map = Map<String, dynamic>.from(t);
          if (!map.containsKey('name') && map.containsKey('title')) {
            map['name'] = map['title'];
          }
          if (!map.containsKey('completed') && map.containsKey('completedAt')) {
            map['completed'] = map['completedAt'] != null;
          }
          return map;
        }
        return {'id': t.toString(), 'name': t.toString(), 'completed': false};
      }).toList();
    }

    // 2. Fallback to Legacy 'employeeTasks'
    if (job.employeeTasks != null &&
        job.employeeTasks?.isNotEmpty == true &&
        job.employeeTasks?[0] is Map) {
      final list = <Map<String, dynamic>>[];
      for (var e in job.employeeTasks!) {
        final map = Map<String, dynamic>.from(e as Map);
        // Skip quote service line items which typically only have 'description'/'price'
        if (map.containsKey('name') || map.containsKey('title')) {
          list.add(map);
        }
      }
      if (list.isNotEmpty) return list;
    }

    // 3. Fallback to Standalone Tasks
    // To prevent picking up Quote Line Items (which are also stored in the 'tasks' collection),
    // we strictly filter for items that actually look like to-do tasks.
    final synced = allTasks.values.where((t) => t['jobId'] == job.id).toList();
    if (synced.isNotEmpty) {
      final list = <Map<String, dynamic>>[];
      for (var e in synced) {
        final map = Map<String, dynamic>.from(e);
        if (map.containsKey('name') ||
            map.containsKey('title') ||
            map.containsKey('completed')) {
          if (!map.containsKey('name') && map.containsKey('title')) {
            map['name'] = map['title'];
          }
          list.add(map);
        }
      }
      return list;
    }

    return [];
  }

  List<Map<String, dynamic>> getJobTasksForUser(HomeJobModel job) {
    final uid = AppPreferences.getUserId() ?? _auth.currentUser?.uid ?? '';
    final allTasks = getJobTasks(job);

    return allTasks.where((task) {
      final dynamic rawAssigned =
          task['assignees'] ?? task['assignedTo'] ?? task['assignedEmployees'];
      if (rawAssigned is List) return rawAssigned.contains(uid);
      if (rawAssigned is String) return rawAssigned == uid;

      // Inherit assignment from the job if task doesn't have specific assignment
      return (job.assignedEmployees ?? []).contains(uid);
    }).toList();
  }

  /// Returns only the to-do items (job.todos) assigned to the current employee.
  /// This is what employees see on the home card — NOT the priced line-item tasks.
  List<Map<String, dynamic>> getTodosForUser(HomeJobModel job) {
    final uid = AppPreferences.getUserId() ?? _auth.currentUser?.uid ?? '';
    final todos = job.todos ?? [];

    return todos
        .where((t) {
          if (t is! Map) return false;
          final dynamic rawAssigned =
              t['assignees'] ?? t['assignedTo'] ?? t['assignedEmployees'];

          if (rawAssigned is List && rawAssigned.isNotEmpty) {
            return rawAssigned.any((e) {
              if (e is String) return e == uid;
              if (e is Map) return e['id'] == uid;
              return false;
            });
          }
          if (rawAssigned is String && rawAssigned.isNotEmpty) {
            return rawAssigned == uid;
          }
          // Only show/count if the current employee is assigned to this todo.
          // Do not fallback to job.assignedEmployees if the todo has no assignees.
          return false;
        })
        .map((t) => Map<String, dynamic>.from(t as Map))
        .toList();
  }

  bool isJobCompleted(HomeJobModel job) {
    final status = job.status.toLowerCase();
    return (status == 'completed' ||
        status == 'completed_payment' ||
        status == 'cancelled' ||
        status == 'skipped' ||
        status == 'declined');
  }

  void _calculateStats() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    int tComp = 0;
    int tRem = 0;
    int tTotal = 0;
    int upcom = 0;
    int compT = 0;
    int overd = 0;
    int todayJ = 0;

    for (var job in allJobs) {
      // The user requested: "todo hoy to j dekhavu joiye nakar nahi dekhashe"
      // So the employee should ONLY see/count the job if they have at least one valid todo.
      final validTodos = getTodosForUser(job);
      if (validTodos.isEmpty) {
        continue;
      }

      final status = (job.status).toLowerCase();
      final bool isCompleted = status == 'completed';
      final bool isScheduled = status == 'scheduled';

      final bool isToday =
          job.scheduledAt != null &&
          () {
            final start = DateTime(
              job.scheduledAt!.year,
              job.scheduledAt!.month,
              job.scheduledAt!.day,
            );
            final end = job.endDate != null
                ? DateTime(
                    job.endDate!.year,
                    job.endDate!.month,
                    job.endDate!.day,
                  )
                : start;
            return !today.isBefore(start) && !today.isAfter(end);
          }();

      final bool isDoneStatus =
          status == 'completed' ||
          status == 'completed_payment' ||
          status == 'cancelled' ||
          status == 'skipped' ||
          status == 'declined';

      final bool isOverdue =
          job.scheduledAt != null &&
          !isToday &&
          (job.endDate != null
              ? job.endDate!.isBefore(today)
              : job.scheduledAt!.isBefore(today)) &&
          !isDoneStatus;

      final bool isUpcoming = !isToday && !isOverdue && isScheduled;

      if (isCompleted) {
        compT++;
      }

      if (isToday) todayJ++;
      if (isOverdue) overd++;
      if (isUpcoming) upcom++;
    }

    // Task-based Stats for Summary Banner across displayJobs for active date range
    for (var job in displayJobs) {
      final progress = getJobProgress(job);
      tComp += (progress['completed'] as int? ?? 0);
      tRem += (progress['remaining'] as int? ?? 0);
      tTotal += (progress['total'] as int? ?? 0);
    }

    todayCompleted.value = tComp;
    todayRemaining.value = tRem;
    todayTotal.value = tTotal;
    upcomingCount.value = upcom;
    completedCountTotal.value = compT;
    overdueCount.value = overd;
    todayCount.value = todayJ;
  }

  List<HomeJobModel> get filteredJobs {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final uid = AppPreferences.getUserId() ?? _auth.currentUser?.uid ?? '';

    return allJobs.where((job) {
      // 0. Assignment Check
      bool isAssignedDirectly = (job.assignedEmployees ?? []).contains(uid);

      bool isAssignedViaTask = allTasks.values.any((t) {
        if (t['jobId'] != job.id) return false;
        final dynamic rawAssigned = t['assignedTo'] ?? t['assignedEmployees'];
        if (rawAssigned is List) return rawAssigned.contains(uid);
        if (rawAssigned is String) return rawAssigned == uid;
        return false;
      });

      bool isAssignedViaEmbeddedTask = (job.todos ?? []).any((t) {
        if (t is Map) {
          final dynamic rawAssigned =
              t['assignees'] ?? t['assignedTo'] ?? t['assignedEmployees'];
          if (rawAssigned is List) return rawAssigned.contains(uid);
          if (rawAssigned is String) return rawAssigned == uid;
        }
        return false;
      });

      if (!isAssignedDirectly &&
          !isAssignedViaTask &&
          !isAssignedViaEmbeddedTask)
        return false;

      // 1. Search Query
      final query = searchText.value.toLowerCase();
      final matchesSearch =
          query.isEmpty ||
          job.title.toLowerCase().contains(query) ||
          job.customerName.toLowerCase().contains(query) ||
          job.jobid.toLowerCase().contains(query) ||
          (job.jobReference.toLowerCase().contains(query));

      // 2. Extra Dropdown Filters
      final matchesCustomer =
          selectedCustomer.value == "All" ||
          job.customerName == selectedCustomer.value;

      bool matchesMonth = true;
      if (selectedMonth.value != "All" && job.scheduledAt != null) {
        final jobMonth = _formatMonthKey(job.scheduledAt!);
        matchesMonth = jobMonth == selectedMonth.value;
      }

      if (!matchesSearch || !matchesCustomer || !matchesMonth) return false;

      // 3. Main Tab Filter (Web Logic)
      final status = (job.status).toLowerCase();
      final isCompleted = status == 'completed';
      final bool isScheduled = status == 'scheduled';

      // isToday: check if the selected date falls within the job's date range
      final bool isToday =
          job.scheduledAt != null &&
          () {
            final selDay = DateTime(
              selectedDate.value.year,
              selectedDate.value.month,
              selectedDate.value.day,
            );
            final start = DateTime(
              job.scheduledAt!.year,
              job.scheduledAt!.month,
              job.scheduledAt!.day,
            );
            final end = job.endDate != null
                ? DateTime(
                    job.endDate!.year,
                    job.endDate!.month,
                    job.endDate!.day,
                  )
                : start;
            return !selDay.isBefore(start) && !selDay.isAfter(end);
          }();

      final bool isDoneStatus =
          status == 'completed' ||
          status == 'completed_payment' ||
          status == 'cancelled' ||
          status == 'skipped' ||
          status == 'declined';

      final bool isOverdue =
          job.scheduledAt != null &&
          !isToday &&
          (job.endDate != null
              ? job.endDate!.isBefore(today)
              : job.scheduledAt!.isBefore(today)) &&
          !isDoneStatus;

      final bool isUpcoming = !isToday && !isOverdue && isScheduled;

      if (selectedFilter.value == "Today's Jobs") {
        return isToday;
      } else if (selectedFilter.value == "Upcoming Jobs") {
        return isUpcoming;
      } else if (selectedFilter.value == "Overdue Jobs") {
        return isOverdue;
      } else if (selectedFilter.value == "Completed Jobs") {
        return isCompleted;
      }

      return true;
    }).toList();
  }

  String _formatMonthKey(DateTime date) {
    return "${date.year}-${date.month.toString().padLeft(2, '0')}";
  }

  List<String> get availableMonths {
    final months = allJobs
        .where((j) => j.scheduledAt != null)
        .map((j) => _formatMonthKey(j.scheduledAt!))
        .toSet()
        .toList();
    months.sort((a, b) => b.compareTo(a)); // Newest first
    return months;
  }

  void changeFilter(String value) => selectedFilter.value = value;

  void setPreset(String newPreset) {
    preset.value = newPreset;
    final now = DateTime.now();

    if (newPreset == 'day') {
      startDate.value = DateTime(now.year, now.month, now.day, 0, 0, 0);
      endDate.value = DateTime(now.year, now.month, now.day, 23, 59, 59);
    } else if (newPreset == 'week') {
      final monday = now.subtract(Duration(days: now.weekday - 1));
      startDate.value = DateTime(
        monday.year,
        monday.month,
        monday.day,
        0,
        0,
        0,
      );
      final sunday = monday.add(const Duration(days: 6));
      endDate.value = DateTime(
        sunday.year,
        sunday.month,
        sunday.day,
        23,
        59,
        59,
      );
    } else if (newPreset == 'month') {
      startDate.value = DateTime(now.year, now.month, 1, 0, 0, 0);
      final lastDay = DateTime(now.year, now.month + 1, 0);
      endDate.value = DateTime(now.year, now.month, lastDay.day, 23, 59, 59);
    } else if (newPreset == 'custom') {
      if (customStart.value != null && customEnd.value != null) {
        startDate.value = DateTime(
          customStart.value!.year,
          customStart.value!.month,
          customStart.value!.day,
          0,
          0,
          0,
        );
        endDate.value = DateTime(
          customEnd.value!.year,
          customEnd.value!.month,
          customEnd.value!.day,
          23,
          59,
          59,
        );
      }
    }
    _calculateStats();
  }

  void setCustomRange(DateTime start, DateTime end) {
    customStart.value = start;
    customEnd.value = end;
    preset.value = 'custom';
    startDate.value = DateTime(start.year, start.month, start.day, 0, 0, 0);
    endDate.value = DateTime(end.year, end.month, end.day, 23, 59, 59);
    _calculateStats();
  }

  void goToPrevious() {
    if (preset.value == 'day') {
      startDate.value = startDate.value.subtract(const Duration(days: 1));
      endDate.value = endDate.value.subtract(const Duration(days: 1));
    } else if (preset.value == 'week') {
      startDate.value = startDate.value.subtract(const Duration(days: 7));
      endDate.value = endDate.value.subtract(const Duration(days: 7));
    } else if (preset.value == 'month') {
      final prevMonthStart = DateTime(
        startDate.value.year,
        startDate.value.month - 1,
        1,
        0,
        0,
        0,
      );
      final prevMonthEndDay = DateTime(
        startDate.value.year,
        startDate.value.month,
        0,
      ).day;
      final prevMonthEnd = DateTime(
        startDate.value.year,
        startDate.value.month - 1,
        prevMonthEndDay,
        23,
        59,
        59,
      );
      startDate.value = prevMonthStart;
      endDate.value = prevMonthEnd;
    } else if (preset.value == 'custom') {
      final diff = endDate.value.difference(startDate.value);
      startDate.value = startDate.value.subtract(diff);
      endDate.value = endDate.value.subtract(diff);
    }
    _calculateStats();
  }

  void goToNext() {
    if (preset.value == 'day') {
      startDate.value = startDate.value.add(const Duration(days: 1));
      endDate.value = endDate.value.add(const Duration(days: 1));
    } else if (preset.value == 'week') {
      startDate.value = startDate.value.add(const Duration(days: 7));
      endDate.value = endDate.value.add(const Duration(days: 7));
    } else if (preset.value == 'month') {
      final nextMonthStart = DateTime(
        startDate.value.year,
        startDate.value.month + 1,
        1,
        0,
        0,
        0,
      );
      final nextMonthEndDay = DateTime(
        startDate.value.year,
        startDate.value.month + 2,
        0,
      ).day;
      final nextMonthEnd = DateTime(
        startDate.value.year,
        startDate.value.month + 1,
        nextMonthEndDay,
        23,
        59,
        59,
      );
      startDate.value = nextMonthStart;
      endDate.value = nextMonthEnd;
    } else if (preset.value == 'custom') {
      final diff = endDate.value.difference(startDate.value);
      startDate.value = startDate.value.add(diff);
      endDate.value = endDate.value.add(diff);
    }
    _calculateStats();
  }

  void goToToday() {
    setPreset('day');
  }

  void goToPreviousDay() => goToPrevious();
  void goToNextDay() => goToNext();

  bool get isTodayRange {
    final now = DateTime.now();
    return startDate.value.year == now.year &&
        startDate.value.month == now.month &&
        startDate.value.day == now.day &&
        endDate.value.year == now.year &&
        endDate.value.month == now.month &&
        endDate.value.day == now.day;
  }

  String get rangeLabel {
    final s = startDate.value;
    final e = endDate.value;

    if (s.year == e.year && s.month == e.month && s.day == e.day) {
      return DateFormat('d MMM yyyy').format(s);
    }
    if (s.year == e.year && s.month == e.month) {
      return "${s.day} - ${e.day} ${DateFormat('MMM yyyy').format(s)}";
    }
    if (s.year == e.year) {
      return "${DateFormat('d MMM').format(s)} - ${DateFormat('d MMM yyyy').format(e)}";
    }
    return "${DateFormat('d MMM yyyy').format(s)} - ${DateFormat('d MMM yyyy').format(e)}";
  }

  List<HomeJobModel> get displayJobs {
    final start = DateTime(
      startDate.value.year,
      startDate.value.month,
      startDate.value.day,
      0,
      0,
      0,
    );
    final end = DateTime(
      endDate.value.year,
      endDate.value.month,
      endDate.value.day,
      23,
      59,
      59,
      999,
    );
    final uid = AppPreferences.getUserId() ?? _auth.currentUser?.uid ?? '';

    final filteredList = allJobs.where((job) {
      if (job.isSiteVisit != showSiteVisitsOnly.value) return false;

      final schedAt = job.effectiveScheduledDate;
      if (schedAt == null || (job.noDateRequired && !job.isSiteVisit)) {
        return false;
      }

      // Assignment check: job must be assigned to the employee in some way.
      final isAssignedDirectly = (job.assignedEmployees ?? []).contains(uid);
      final isAssignedViaTask = allTasks.values.any((t) {
        if (t['jobId'] != job.id) return false;
        final dynamic rawAssigned = t['assignedTo'] ?? t['assignedEmployees'];
        if (rawAssigned is List) return rawAssigned.contains(uid);
        if (rawAssigned is String) return rawAssigned == uid;
        return false;
      });
      final isAssignedViaEmbeddedTask = (job.todos ?? []).any((t) {
        if (t is Map) {
          final dynamic rawAssigned =
              t['assignees'] ?? t['assignedTo'] ?? t['assignedEmployees'];
          if (rawAssigned is List) return rawAssigned.contains(uid);
          if (rawAssigned is String) return rawAssigned == uid;
        }
        return false;
      });

      if (!isAssignedDirectly &&
          !isAssignedViaTask &&
          !isAssignedViaEmbeddedTask) {
        return false;
      }

      // Date range check uses the site-visit date for site-visit cards.
      final jobStart = DateTime(
        schedAt.year,
        schedAt.month,
        schedAt.day,
        0,
        0,
        0,
      );
      final jobEnd = job.endDate != null
          ? DateTime(
              job.endDate!.year,
              job.endDate!.month,
              job.endDate!.day,
              23,
              59,
              59,
              999,
            )
          : DateTime(schedAt.year, schedAt.month, schedAt.day, 23, 59, 59, 999);

      if (jobEnd.isBefore(start) || jobStart.isAfter(end)) return false;

      // Search filter
      final query = searchText.value.toLowerCase();
      if (query.isNotEmpty) {
        final matchesSearch =
            job.title.toLowerCase().contains(query) ||
            job.customerName.toLowerCase().contains(query) ||
            job.jobid.toLowerCase().contains(query) ||
            job.jobReference.toLowerCase().contains(query);
        if (!matchesSearch) return false;
      }

      return true;
    }).toList();

    // Sort: chronologically by scheduled time (earliest first)
    filteredList.sort((a, b) {
      final aTime = a.effectiveScheduledDate;
      final bTime = b.effectiveScheduledDate;
      if (aTime == null && bTime == null) return 0;
      if (aTime == null) return 1;
      if (bTime == null) return -1;
      return aTime.compareTo(bTime);
    });

    return filteredList;
  }

  /// Calculates progress for a single job based exclusively on `todos`
  Map<String, dynamic> calculateEmployeeProgress(
    HomeJobModel job, {
    String? currentEmployeeId,
  }) {
    // ALWAYS prioritize 'todos' to avoid counting line items as tasks.
    final List<Map<String, dynamic>> tasksList = getTodosForUser(job);

    if (tasksList.isEmpty) {
      return {'completed': 0, 'remaining': 0, 'total': 0, 'percentage': 0.0};
    }

    final int total = tasksList.length;
    final int completed = tasksList.where((t) {
      final val = t['completed'];
      final isComp = t['isCompleted'];
      final done = t['done'];
      final completedAt = t['completedAt'];
      final status = (t['status'] ?? '').toString().toLowerCase();

      return val == true ||
          val == 1 ||
          val.toString().toLowerCase() == 'true' ||
          isComp == true ||
          done == true ||
          completedAt != null ||
          status == 'completed';
    }).length;

    return {
      'completed': completed,
      'remaining': total - completed,
      'total': total,
      'percentage': total > 0 ? (completed / total) * 100.0 : 0.0,
    };
  }

  Map<String, dynamic> getJobProgress(HomeJobModel job) =>
      calculateEmployeeProgress(job);

  // ── Task Actions ─────────────────────────────────────────────────────────────

  void toggleJobExpansion(String jobId) {
    if (expandedJobs.contains(jobId)) {
      expandedJobs.remove(jobId);
    } else {
      expandedJobs.add(jobId);
    }
  }

  // --- Multi-Selection Helpers ---

  List<Map<String, dynamic>> get selectableTasks {
    List<Map<String, dynamic>> tasksList = [];
    for (var job in filteredJobs) {
      if (!isJobCompleted(job)) {
        for (var task in (job.todos ?? [])) {
          bool isDone = false;
          String tId = '';
          if (task is Map) {
            isDone = task['completed'] == true || task['completedAt'] != null;
            tId =
                task['id']?.toString() ??
                task['title']?.toString() ??
                task['name']?.toString() ??
                '';
          } else if (task is String) {
            tId = task;
          }

          if (!isDone && tId.isNotEmpty) {
            tasksList.add({
              'jobId': job.id,
              'taskId': tId,
              'taskName': task is Map
                  ? (task['title'] ?? task['name'] ?? 'Task')
                  : task,
            });
          }
        }
      }
    }
    return tasksList;
  }

  void toggleTaskSelection(String jobId, String taskId) {
    final identifier = "$jobId|$taskId";
    if (selectedTasks.contains(identifier)) {
      selectedTasks.remove(identifier);
    } else {
      selectedTasks.add(identifier);
    }
  }

  void selectAllTasks() {
    final allSelectable = selectableTasks;
    if (selectedTasks.length == allSelectable.length) {
      selectedTasks.clear();
    } else {
      selectedTasks.addAll(
        allSelectable.map((t) => "${t['jobId']}|${t['taskId']}"),
      );
    }
  }

  Future<void> updateTaskStatus(
    String jobId,
    String taskId,
    bool completed,
  ) async {
    try {
      // 1. Update the separate 'tasks' collection if it exists there
      final taskDoc = _firestore.collection('tasks').doc(taskId);
      final taskSnap = await taskDoc.get();
      bool isSyncedTask = taskSnap.exists;

      if (isSyncedTask) {
        await taskDoc.update({
          'completed': completed,
          'completedAt': completed ? FieldValue.serverTimestamp() : null,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      // 2. Update the embedded tasks in the job document for consistency
      final jobDoc = _firestore.collection('jobs').doc(jobId);
      final jobSnapshot = await jobDoc.get();
      if (!jobSnapshot.exists) return;

      final jobData = jobSnapshot.data();
      List<dynamic> embeddedTasks = List.from(
        jobData?['employeeTasks'] ?? jobData?['tasks'] ?? [],
      );

      bool foundinembedded = false;
      for (int i = 0; i < embeddedTasks.length; i++) {
        final t = embeddedTasks[i];
        if (t is Map && (t['id'] == taskId || t['name'] == taskId)) {
          embeddedTasks[i]['completed'] = completed;
          foundinembedded = true;
          break;
        } else if (t is String && t == taskId) {
          embeddedTasks[i] = {'id': t, 'name': t, 'completed': completed};
          foundinembedded = true;
          break;
        }
      }

      // 3. Determine if all tasks for this job are completed
      bool allTasksDone = false;

      if (isSyncedTask) {
        // Check all tasks in the collection for this job
        final allJobTasks = await _firestore
            .collection('tasks')
            .where('jobId', isEqualTo: jobId)
            .get();
        if (allJobTasks.docs.isNotEmpty) {
          allTasksDone = allJobTasks.docs.every((doc) {
            if (doc.id == taskId) return completed;
            return doc.data()['completed'] == true;
          });
        }
      } else if (embeddedTasks.isNotEmpty) {
        allTasksDone = embeddedTasks.every(
          (t) => t is Map && t['completed'] == true,
        );
      }

      // 4. Update the job document
      Map<String, dynamic> updates = {
        'employeeTasks': embeddedTasks,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (allTasksDone) {
        updates['status'] = 'completed';
        updates['completedAt'] = FieldValue.serverTimestamp();
      } else if (!completed && jobData?['status'] == 'completed') {
        // If we unchecked a task, move job back to in_progress
        updates['status'] = 'in_progress';
      }

      await jobDoc.update(updates);

      if (allTasksDone && jobData?['status'] != 'completed') {
        final tenantId = AppPreferences.getTenantId();
        if (tenantId != null) {
          CommunicationService.sendInvoiceOnCompletion(jobId, tenantId);
        }
      }
    } catch (e) {
      debugPrint("EmployeHomeController: Error updating task: $e");
      AppSnackbar().show(
        title: "Error",
        message: "Failed to update task status",
        type: SnackType.error,
      );
    }
  }

  Future<void> bulkCompleteSelectedTasks() async {
    if (selectedTasks.isEmpty) return;

    isLoading.value = true;
    try {
      // Group tasks by Job ID
      Map<String, List<String>> tasksByJob = {};
      for (var identifier in selectedTasks) {
        final parts = identifier.split('|');
        if (parts.length == 2) {
          final jobId = parts[0];
          final taskId = parts[1];
          tasksByJob.putIfAbsent(jobId, () => []).add(taskId);
        }
      }

      // Process each job's tasks
      for (var entry in tasksByJob.entries) {
        final jobId = entry.key;
        final taskIds = entry.value;

        // 1. Update the separate 'tasks' collection
        for (var taskId in taskIds) {
          final taskDoc = _firestore.collection('tasks').doc(taskId);
          final taskSnap = await taskDoc.get();
          if (taskSnap.exists) {
            await taskDoc.update({
              'completed': true,
              'completedAt': FieldValue.serverTimestamp(),
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
        }

        // 2. Update embedded tasks and todos in the job document
        final jobDoc = _firestore.collection('jobs').doc(jobId);
        final jobSnapshot = await jobDoc.get();
        if (!jobSnapshot.exists) continue;

        final jobData = jobSnapshot.data();
        List<dynamic> embeddedTasks = List.from(
          jobData?['employeeTasks'] ?? jobData?['tasks'] ?? [],
        );
        List<dynamic> todos = List.from(jobData?['todos'] ?? []);

        final displayName = AppPreferences.getDisplayName() ?? 'Employee';
        final currentUid = AppPreferences.getUserId() ?? '';

        for (int i = 0; i < embeddedTasks.length; i++) {
          final t = embeddedTasks[i];
          if (t is Map && taskIds.contains(t['id'])) {
            embeddedTasks[i]['completed'] = true;
          } else if (t is String && taskIds.contains(t)) {
            embeddedTasks[i] = {'id': t, 'name': t, 'completed': true};
          }
        }

        for (int i = 0; i < todos.length; i++) {
          final t = todos[i];
          if (t is Map && taskIds.contains(t['id'])) {
            final updatedTodo = Map<String, dynamic>.from(t);
            updatedTodo['completed'] = true;
            updatedTodo['skipped'] = false;
            updatedTodo['status'] = 'completed';
            updatedTodo['completedBy'] = currentUid;
            updatedTodo['completedByName'] = displayName;
            updatedTodo['completedAt'] = Timestamp.now();
            updatedTodo['skippedAt'] = null;
            updatedTodo['skipReason'] = null;
            todos[i] = updatedTodo;
          }
        }

        // 3. Check if all tasks for this job are now completed
        bool allTasksDone = false;

        // Check collection first
        final allJobTasks = await _firestore
            .collection('tasks')
            .where('jobId', isEqualTo: jobId)
            .get();

        if (allJobTasks.docs.isNotEmpty) {
          allTasksDone = allJobTasks.docs.every(
            (doc) => doc.data()['completed'] == true,
          );
        } else if (embeddedTasks.isNotEmpty) {
          allTasksDone = embeddedTasks.every(
            (t) => t is Map && t['completed'] == true,
          );
        } else if (todos.isNotEmpty) {
          allTasksDone = todos.every((t) => t is Map && t['completed'] == true);
        }

        Map<String, dynamic> updates = {
          'employeeTasks': embeddedTasks,
          'todos': todos,
          'updatedAt': FieldValue.serverTimestamp(),
        };

        if (allTasksDone) {
          updates['status'] = 'completed';
          updates['completedAt'] = FieldValue.serverTimestamp();
        }

        await jobDoc.update(updates);

        if (allTasksDone && jobData?['status'] != 'completed') {
          final tenantId = AppPreferences.getTenantId();
          if (tenantId != null) {
            CommunicationService.sendInvoiceOnCompletion(jobId, tenantId);
          }
        }
      }

      AppSnackbar().show(
        title: "Success",
        message: "Selected tasks completed",
        type: SnackType.success,
      );

      selectedTasks.clear();
      isSelectionMode.value = false;
    } catch (e) {
      debugPrint("Error bulk completing: $e");
      AppSnackbar().show(
        title: "Error",
        message: "Failed to complete selected tasks",
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // --- Skip Job Functionality ---

  Future<void> skipJob({
    required String jobId,
    required String reason,
    File? photo,
  }) async {
    isLoading.value = true;
    try {
      String? photoUrl;
      if (photo != null) {
        final ts = DateTime.now().millisecondsSinceEpoch;
        final fileName = photo.path.split('/').last;
        final storePath = 'jobs/$jobId/skippedPhotos/${ts}_$fileName';
        final ref = _storage.ref(storePath);
        await ref.putFile(photo);
        photoUrl = await ref.getDownloadURL();
      }

      await _firestore.collection('jobs').doc(jobId).update({
        'status': 'skipped',
        'skippedReason': reason,
        if (photoUrl != null) 'skippedPhotoUrl': photoUrl,
        'updatedAt': FieldValue.serverTimestamp(),
        'skippedAt': FieldValue.serverTimestamp(),
        'skippedBy': AppPreferences.getUserId() ?? _auth.currentUser?.uid ?? '',
        'skippedByName': AppPreferences.getDisplayName() ?? 'Unknown',
      });

      // Also mark all tasks as 'skipped' or just leave them
      // Usually skipping a job means the whole job is done but not completed successfully

      AppSnackbar().show(
        title: "Success",
        message: "Job marked as skipped",
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint("Error skipping job: $e");
      AppSnackbar().show(
        title: "Error",
        message: "Failed to skip job",
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<File?> pickPhoto({bool useCamera = true}) async {
    final picked = await _picker.pickImage(
      source: useCamera ? ImageSource.camera : ImageSource.gallery,
      imageQuality: 70,
    );
    if (picked != null) return File(picked.path);
    return null;
  }
}
