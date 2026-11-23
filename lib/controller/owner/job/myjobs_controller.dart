import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/services/communication_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

class MyJobsController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  var allJobs = <HomeJobModel>[].obs;
  var isLoading = false.obs;
  // Date Range state
  var preset = 'month'.obs; // 'day', 'week', 'month', 'custom'
  var startDate = Rx<DateTime>(DateTime.now());
  var endDate = Rx<DateTime>(DateTime.now());
  var customStart = Rxn<DateTime>();
  var customEnd = Rxn<DateTime>();
  Rx<DateTime> get selectedDate => startDate;

  var expandedJobs = <String>{}.obs;
  var isSelectionMode = false.obs;
  var selectedTasks = <String>{}.obs; // taskId-jobId
  var updatingTasks = <String>{}.obs;

  var allTasks = <String, Map<String, dynamic>>{}.obs;
  final Map<String, StreamSubscription> _taskSubscriptions = {};

  // For quick add photos/notes
  var uploadingPhotos = <String, bool>{}.obs; // jobId -> isUploading
  var savingNotes = <String, bool>{}.obs; // jobId -> isSaving
  final Map<String, TextEditingController> noteControllers = {};

  // Photo lists: jobId -> List of photo data
  var beforePhotos = <String, List<Map<String, dynamic>>>{}.obs;
  var afterPhotos = <String, List<Map<String, dynamic>>>{}.obs;
  final Map<String, StreamSubscription> _photoSubscriptions = {};

  StreamSubscription? _jobsSubscription;

  @override
  void onInit() {
    super.onInit();
    setPreset('month');
    _startJobsListener();
  }

  void _startJobsListener() {
    final user = _auth.currentUser;
    final tenantId = AppPreferences.getTenantId();
    if (user == null || tenantId == null || tenantId.isEmpty) return;

    isLoading.value = true;

    _jobsSubscription = _db
        .collection('jobs')
        .where('tenantId', isEqualTo: tenantId)
        .where('assignedEmployees', arrayContains: user.uid)
        .snapshots()
        .listen(
          (snapshot) {
            final fetched = snapshot.docs
                .map((doc) => HomeJobModel.fromFirestore(doc))
                .where((j) {
                  // Match website: status IN ["scheduled", "completed", "created"]
                  final status = j.status.toLowerCase();
                  return status == 'scheduled' ||
                      status == 'completed' ||
                      status == 'completed_payment' ||
                      status == 'created';
                })
                .toList();

            // Sort jobs by scheduled date ascending matching React toDate(scheduledAt)
            fetched.sort((a, b) {
              final aDt =
                  _toDateTime(a.scheduledAt) ??
                  _toDateTime(a.flexibleDateStart) ??
                  _toDateTime(a.createdAt) ??
                  DateTime.fromMillisecondsSinceEpoch(0);
              final bDt =
                  _toDateTime(b.scheduledAt) ??
                  _toDateTime(b.flexibleDateStart) ??
                  _toDateTime(b.createdAt) ??
                  DateTime.fromMillisecondsSinceEpoch(0);
              return aDt.compareTo(bDt);
            });

            allJobs.value = fetched;
            _syncTasksForJobs(allJobs);
            isLoading.value = false;
          },
          onError: (e) {
            debugPrint("Error listening to jobs: $e");
            isLoading.value = false;
          },
        );
  }

  void _syncTasksForJobs(List<HomeJobModel> jobs) {
    final currentJobIds = jobs.map((j) => j.id).toSet();

    // Remove subscriptions for jobs that are no longer assigned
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
        _taskSubscriptions[job.id] = _db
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
            });
      }
    }
  }

  // ─────────────────────────────────────────────
  // ✅ HELPER FUNCTIONS (MATCH REACT EXACTLY)
  // ─────────────────────────────────────────────

  // Convert Timestamp to DateTime safely
  DateTime? _toDateTime(dynamic timestamp) {
    if (timestamp == null) return null;
    if (timestamp is DateTime) return timestamp;
    if (timestamp is Timestamp) return timestamp.toDate();
    return null;
  }

  // Check if job is scheduled for today (matches React SelfJobs.jsx)
  bool isJobToday(HomeJobModel job) {
    final scheduledAt = _toDateTime(job.scheduledAt);
    if (scheduledAt == null) return false;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final jobDate = DateTime(
      scheduledAt.year,
      scheduledAt.month,
      scheduledAt.day,
    );
    final endDate = job.endDate != null
        ? DateTime(
            job.endDate?.year ?? 1970,
            job.endDate?.month ?? 1,
            job.endDate?.day ?? 1,
          )
        : jobDate;

    return !jobDate.isAfter(today) && !endDate.isBefore(today);
  }

  // Check if job is overdue (EXACTLY MATCHES REACT LOGIC)
  bool isJobOverdue(HomeJobModel job) {
    final scheduledAt = _toDateTime(job.scheduledAt);
    if (scheduledAt == null) return false;

    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);

    final jobDate = DateTime(
      scheduledAt.year,
      scheduledAt.month,
      scheduledAt.day,
    );
    final endDate = job.endDate != null
        ? DateTime(
            job.endDate?.year ?? 1970,
            job.endDate?.month ?? 1,
            job.endDate?.day ?? 1,
          )
        : jobDate;

    return endDate.isBefore(todayStart) &&
        (job.status.toLowerCase() != 'completed');
  }

  // Check if job is active (not completed/cancelled/archived)
  bool isJobActive(HomeJobModel job) {
    final status = job.status.toLowerCase();
    return status != 'completed' &&
        status != 'cancelled' &&
        status != 'archived';
  }

  List<Map<String, dynamic>> getTasks(HomeJobModel job) {
    final list = <Map<String, dynamic>>[];
    final currentUserId = FirebaseAuth.instance.currentUser?.uid;

    // ONLY prioritize 'todos', as this is the modern web app standard.
    // Do not fallback to employeeTasks or standalone tasks to avoid counting line items.
    if (job.todos != null && job.todos!.isNotEmpty) {
      for (var t in job.todos!) {
        if (t is Map) {
          final map = Map<String, dynamic>.from(t);

          // Filter based on assignedEmployees
          final rawAssignees =
              map['assignedEmployees'] ?? map['assignees'] ?? [];
          bool isAssignedToCurrentUser = false;

          if (rawAssignees is List && currentUserId != null) {
            isAssignedToCurrentUser = rawAssignees.any((a) {
              if (a is Map) return a['id'] == currentUserId;
              return a.toString() == currentUserId;
            });
          }

          // Only show/count if the current employee is assigned to this todo
          if (isAssignedToCurrentUser) {
            if (!map.containsKey('name') && map.containsKey('title')) {
              map['name'] = map['title'];
            }
            if (!map.containsKey('completed') &&
                map.containsKey('completedAt')) {
              map['completed'] = map['completedAt'] != null;
            }
            list.add(map);
          }
        }
      }
    }

    return list;
  }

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
          customStart.value?.year ?? 1970,
          customStart.value?.month ?? 1,
          customStart.value?.day ?? 1,
          0,
          0,
          0,
        );
        endDate.value = DateTime(
          customEnd.value?.year ?? 1970,
          customEnd.value?.month ?? 1,
          customEnd.value?.day ?? 1,
          23,
          59,
          59,
        );
      }
    }
  }

  void setCustomRange(DateTime start, DateTime end) {
    customStart.value = start;
    customEnd.value = end;
    preset.value = 'custom';
    startDate.value = DateTime(start.year, start.month, start.day, 0, 0, 0);
    endDate.value = DateTime(end.year, end.month, end.day, 23, 59, 59);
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
  }

  void goToToday() {
    setPreset('day');
  }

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

  void goToPreviousDay() => goToPrevious();
  void goToNextDay() => goToNext();

  // ─────────────────────────────────────────────
  // ✅ FILTERS (MATCH REACT EXACTLY)
  // ─────────────────────────────────────────────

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

    return allJobs.where((j) {
      // Match website: only exclude cancelled/archived, no payment filter
      final status = j.status.toLowerCase();
      if (status == 'cancelled' || status == 'archived') return false;

      // Match website: skip noDateRequired jobs from date-range display
      if (j.noDateRequired) return false;

      // Match website: strictly check scheduledAt (no fallback to createdAt)
      final jobDate = _toDateTime(j.scheduledAt);
      if (jobDate == null) return false;

      final jobStart = DateTime(
        jobDate.year,
        jobDate.month,
        jobDate.day,
        0,
        0,
        0,
      );

      final jobEnd = j.endDate != null
          ? DateTime(
              j.endDate?.year ?? 1970,
              j.endDate?.month ?? 1,
              j.endDate?.day ?? 1,
              23,
              59,
              59,
              999,
            )
          : DateTime(jobDate.year, jobDate.month, jobDate.day, 23, 59, 59, 999);

      // Check date range strictly based on scheduled start date and end date
      if (jobEnd.isBefore(start) || jobStart.isAfter(end)) return false;

      return true;
    }).toList();
  }

  // ─────────────────────────────────────────────
  // ✅ INCOMPLETE TASKS (LIKE REACT)
  // ─────────────────────────────────────────────

  List<Map<String, dynamic>> get incompleteTasks {
    final tasks = <Map<String, dynamic>>[];

    for (var job in displayJobs) {
      final status = job.status.toLowerCase();
      final payStatus = job.paymentStatus.toLowerCase();
      if (status == 'completed' ||
          payStatus == 'paid' ||
          payStatus == 'customer_paid')
        continue;

      for (var task in getTasks(job)) {
        final val = task['completed'];
        final isDone =
            val == true || val == 1 || val.toString().toLowerCase() == 'true';
        if (!isDone) {
          tasks.add({...task, "jobId": job.id});
        }
      }
    }
    return tasks;
  }

  // ─────────────────────────────────────────────
  // ✅ TODAY STATS (LIKE REACT)
  // ─────────────────────────────────────────────

  Map<String, dynamic> gettodayStats() {
    int completed = 0;
    int remaining = 0;
    int total = 0;

    for (var job in displayJobs) {
      final progress = calculateEmployeeProgress(job);
      final c = (progress['completed'] as num? ?? 0).toInt();
      final r = (progress['remaining'] as num? ?? 0).toInt();
      final t = (progress['total'] as num? ?? 0).toInt();
      completed += c;
      remaining += r;
      total += t;
    }

    return {'completed': completed, 'remaining': remaining, 'total': total};
  }

  Map<String, dynamic> get todayStats => gettodayStats();

  // ─────────────────────────────────────────────
  // ✅ JOB PROGRESS (MATCHES REACT)
  // ─────────────────────────────────────────────

  // ─────────────────────────────────────────────
  // ✅ CORE CALCULATION LOGIC (MATCHES REACT EXACTLY)
  // ─────────────────────────────────────────────

  bool isJobCompleted(HomeJobModel job) {
    final status = (job.status).toLowerCase();
    return status == 'completed' ||
        status == 'completed_payment' ||
        status == 'cancelled' ||
        status == 'skipped' ||
        status == 'declined';
  }

  List<Map<String, dynamic>> getJobTasks(HomeJobModel job) {
    return getTasks(job);
  }

  /// Calculates progress for a single job matching React `calculateEmployeeProgress` 100%:
  /// - Legacy Tasks Mode: counts `job.employeeTasks` where `completed == true`.
  /// - Modern Todos Mode: filters `job.todos` to items where `assignedEmployees` matches `currentEmployeeId`, then counts `status == 'completed'`.
  Map<String, dynamic> calculateEmployeeProgress(
    HomeJobModel job, {
    String? currentEmployeeId,
  }) {
    final List<Map<String, dynamic>> tasksList = getJobTasks(job);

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

  // ─────────────────────────────────────────────
  // ✅ TASK UPDATE
  // ─────────────────────────────────────────────

  Future<void> updateTaskStatus(
    String jobId,
    String taskId,
    bool completed,
  ) async {
    final key = "$taskId-$jobId";
    if (updatingTasks.contains(key)) return;

    updatingTasks.add(key);
    updatingTasks.refresh();

    try {
      final doc = await _db.collection('jobs').doc(jobId).get();
      final data = doc.data()!;

      // Check if tasks are inline or standalone
      bool isInlineTask = false;
      String fieldName = 'tasks';
      List<Map<String, dynamic>> tasksData = [];

      if (data.containsKey('employeeTasks') &&
          data['employeeTasks'] != null &&
          (data['employeeTasks'] as List).isNotEmpty &&
          data['employeeTasks'][0] is Map) {
        isInlineTask = true;
        fieldName = 'employeeTasks';
        tasksData = List<Map<String, dynamic>>.from(data[fieldName] ?? []);
      } else if (data.containsKey('tasks') &&
          data['tasks'] != null &&
          (data['tasks'] as List).isNotEmpty &&
          data['tasks'][0] is Map) {
        isInlineTask = true;
        fieldName = 'tasks';
        tasksData = List<Map<String, dynamic>>.from(data[fieldName] ?? []);
      }

      if (isInlineTask) {
        final index = tasksData.indexWhere((t) => t['id'] == taskId);

        if (index != -1) {
          tasksData[index]['completed'] = completed;
          tasksData[index]['updatedAt'] = Timestamp.now();

          final allDone = tasksData.every((t) {
            final val = t['completed'];
            return val == true ||
                val == 1 ||
                val.toString().toLowerCase() == 'true';
          });

          await _db.collection('jobs').doc(jobId).update({
            fieldName: tasksData,
            'status': allDone ? 'completed' : 'in progress',
            'updatedAt': FieldValue.serverTimestamp(),
          });

          if (allDone) {
            final tenantId = AppPreferences.getTenantId();
            if (tenantId != null) {
              CommunicationService.sendInvoiceOnCompletion(jobId, tenantId);
            }
          }
        }
      } else {
        // Update standalone task document
        await _db.collection('tasks').doc(taskId).update({
          'completed': completed,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Evaluate job status
        final snap = await _db
            .collection('tasks')
            .where('jobId', isEqualTo: jobId)
            .get();
        bool allDone = true;
        for (var d in snap.docs) {
          final val = d.data()['completed'];
          final isDone =
              val == true || val == 1 || val.toString().toLowerCase() == 'true';
          if (!isDone) {
            allDone = false;
            break;
          }
        }

        await _db.collection('jobs').doc(jobId).update({
          'status': allDone ? 'completed' : 'in progress',
          'updatedAt': FieldValue.serverTimestamp(),
        });

        if (allDone) {
          final tenantId = AppPreferences.getTenantId();
          if (tenantId != null) {
            CommunicationService.sendInvoiceOnCompletion(jobId, tenantId);
          }
        }
      }

      AppSnackbar().show(
        title: "",
        type: SnackType.success,
        position: SnackPosition.BOTTOM,
        message: completed
            ? "Task completed successfully!"
            : "Task marked as pending!",
      );
    } catch (e) {
      debugPrint("Error updating task: $e");
      AppSnackbar().show(
        title: "",
        position: SnackPosition.BOTTOM,
        message: "Failed to update task status",
        type: SnackType.error,
      );
    } finally {
      updatingTasks.remove(key);
      updatingTasks.refresh();
    }
  }

  // ─────────────────────────────────────────────
  // ✅ BULK COMPLETE
  // ─────────────────────────────────────────────

  Future<void> bulkCompleteTasks() async {
    if (selectedTasks.isEmpty) return;

    final batch = _db.batch();
    final Map<String, List<Map<String, dynamic>>> jobTasksMap = {};

    // Group tasks by jobId
    for (var key in selectedTasks) {
      final parts = key.split('-');
      final taskId = parts[0];
      final jobId = parts[1];

      jobTasksMap.putIfAbsent(jobId, () => []).add({
        'taskId': taskId,
        'key': key,
      });
    }

    // Process each job
    for (var entry in jobTasksMap.entries) {
      final jobId = entry.key;
      final tasksToComplete = entry.value;

      final doc = await _db.collection('jobs').doc(jobId).get();
      final data = doc.data()!;

      bool isInlineTask = false;
      String fieldName = 'tasks';
      List<Map<String, dynamic>> tasksData = [];

      if (data.containsKey('employeeTasks') &&
          data['employeeTasks'] != null &&
          (data['employeeTasks'] as List).isNotEmpty &&
          data['employeeTasks'][0] is Map) {
        isInlineTask = true;
        fieldName = 'employeeTasks';
        tasksData = List<Map<String, dynamic>>.from(data[fieldName] ?? []);
      } else if (data.containsKey('tasks') &&
          data['tasks'] != null &&
          (data['tasks'] as List).isNotEmpty &&
          data['tasks'][0] is Map) {
        isInlineTask = true;
        fieldName = 'tasks';
        tasksData = List<Map<String, dynamic>>.from(data[fieldName] ?? []);
      }

      if (isInlineTask) {
        for (var taskInfo in tasksToComplete) {
          final taskId = taskInfo['taskId'];
          final index = tasksData.indexWhere((t) => t['id'] == taskId);
          if (index != -1) {
            tasksData[index]['completed'] = true;
            tasksData[index]['updatedAt'] = Timestamp.now();
          }
        }

        final allDone = tasksData.every((t) {
          final val = t['completed'];
          return val == true ||
              val == 1 ||
              val.toString().toLowerCase() == 'true';
        });

        batch.update(_db.collection('jobs').doc(jobId), {
          fieldName: tasksData,
          if (allDone) 'status': 'completed',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        // Bulk update standalone tasks
        for (var taskInfo in tasksToComplete) {
          final taskId = taskInfo['taskId'];
          batch.update(_db.collection('tasks').doc(taskId), {
            'completed': true,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }

        // Pre-fetch unaffected tasks to define the overall check
        final snap = await _db
            .collection('tasks')
            .where('jobId', isEqualTo: jobId)
            .get();
        bool allDone = true;
        for (var d in snap.docs) {
          bool completingNow = tasksToComplete.any(
            (info) => info['taskId'] == d.id,
          );
          if (!completingNow) {
            final val = d.data()['completed'];
            final isDone =
                val == true ||
                val == 1 ||
                val.toString().toLowerCase() == 'true';
            if (!isDone) {
              allDone = false;
              break;
            }
          }
        }

        batch.update(_db.collection('jobs').doc(jobId), {
          if (allDone) 'status': 'completed',
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    }

    try {
      await batch.commit();

      // Trigger invoice send for jobs that were completed
      final tenantId = AppPreferences.getTenantId();
      if (tenantId != null) {
        for (var entry in jobTasksMap.entries) {
          final jobId = entry.key;
          // We need to check if the job actually became 'completed'
          // Since we already calculated allDone in the loop above, we could pass it here,
          // but for safety we can just let CommunicationService handle the check.
          CommunicationService.sendInvoiceOnCompletion(jobId, tenantId);
        }
      }
      AppSnackbar().show(
        title: "",
        type: SnackType.success,
        position: SnackPosition.BOTTOM,
        message:
            "Successfully completed ${selectedTasks.length} task${selectedTasks.length > 1 ? 's' : ''}!",
      );
    } catch (e) {
      debugPrint("Error bulk completing: $e");

      AppSnackbar().show(
        title: "Alert",
        type: SnackType.error,
        position: SnackPosition.BOTTOM,
        message: "Failed to complete tasks",
      );
    }

    selectedTasks.clear();
    isSelectionMode.value = false;
    selectedTasks.refresh();
  }

  // ─────────────────────────────────────────────
  // ✅ UI STATE MANAGEMENT
  // ─────────────────────────────────────────────

  void toggleJobExpansion(String id) {
    if (expandedJobs.contains(id)) {
      expandedJobs.remove(id);
    } else {
      expandedJobs.add(id);
      // Start listening to photos when expanded
      _listenToPhotos(id);
    }
    expandedJobs.refresh();
  }

  void _listenToPhotos(String jobId) {
    if (_photoSubscriptions.containsKey("$jobId-before")) return;

    // Listen to beforePhotos
    _photoSubscriptions["$jobId-before"] = _db
        .collection('jobs')
        .doc(jobId)
        .collection('beforePhotos')
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .listen((snap) {
          beforePhotos[jobId] = snap.docs.map((doc) {
            final data = doc.data();
            data['id'] = doc.id;
            return data;
          }).toList();
          beforePhotos.refresh();
        });

    // Listen to afterPhotos
    _photoSubscriptions["$jobId-after"] = _db
        .collection('jobs')
        .doc(jobId)
        .collection('afterPhotos')
        .orderBy('uploadedAt', descending: true)
        .snapshots()
        .listen((snap) {
          afterPhotos[jobId] = snap.docs.map((doc) {
            final data = doc.data();
            data['id'] = doc.id;
            return data;
          }).toList();
          afterPhotos.refresh();
        });
  }

  Future<void> deletePhoto(
    String jobId,
    String type,
    String photoId,
    String photoUrl,
  ) async {
    try {
      // 1. Delete from Firestore
      await _db
          .collection('jobs')
          .doc(jobId)
          .collection('${type}Photos')
          .doc(photoId)
          .delete();

      // 2. Delete from Storage
      try {
        final ref = _storage.refFromURL(photoUrl);
        await ref.delete();
      } catch (e) {
        debugPrint("Error deleting from storage (maybe already gone): $e");
      }

      AppSnackbar().show(
        title: 'Success',
        message: 'Photo deleted successfully',
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint("Error deleting photo: $e");
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to delete photo',
        type: SnackType.error,
      );
    }
  }

  void toggleTaskSelection(String key) {
    if (selectedTasks.contains(key)) {
      selectedTasks.remove(key);
    } else {
      selectedTasks.add(key);
    }
    selectedTasks.refresh();
  }

  void toggleSelectAllIncomplete() {
    final incomplete = incompleteTasks;
    if (selectedTasks.length == incomplete.length) {
      selectedTasks.clear();
    } else {
      selectedTasks.clear();
      for (var task in incomplete) {
        selectedTasks.add("${task['id']}-${task['jobId']}");
      }
    }
    selectedTasks.refresh();
  }

  void cancelSelection() {
    selectedTasks.clear();
    isSelectionMode.value = false;
    selectedTasks.refresh();
  }

  // ─────────────────────────────────────────────
  // ✅ QUICK ACTIONS (PHOTOS & NOTES)
  // ─────────────────────────────────────────────

  bool isAnyPhotoUploading(String jobId) {
    return uploadingPhotos.entries.any(
      (e) => e.key.startsWith("$jobId-") && e.value == true,
    );
  }

  Future<void> uploadPhoto(
    String jobId,
    String type, {
    bool useCamera = true,
  }) async {
    final uploadKey = "$jobId-$type";
    if (uploadingPhotos[uploadKey] == true) return;

    final picked = await _picker.pickImage(
      source: useCamera ? ImageSource.camera : ImageSource.gallery,
      imageQuality: 70,
    );

    if (picked == null) return;

    uploadingPhotos[uploadKey] = true;
    uploadingPhotos.refresh();

    try {
      final file = File(picked.path);
      final fileName = picked.name;
      final ts = DateTime.now().millisecondsSinceEpoch;
      final storePath = 'jobs/$jobId/${type}Photos/${ts}_$fileName';

      final ref = _storage.ref(storePath);
      await ref.putFile(file);
      final url = await ref.getDownloadURL();

      await _db.collection('jobs').doc(jobId).collection('${type}Photos').add({
        'url': url,
        'fileName': fileName,
        'fileSize': await file.length(),
        'photoType': type,
        'uploadedAt': FieldValue.serverTimestamp(),
        'uploadedByName': AppPreferences.getDisplayName() ?? 'Unknown',
      });

      AppSnackbar().show(
        title: 'Success',
        message: '${type.capitalizeFirst} photo uploaded!',
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint("Error uploading photo: $e");
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to upload photo',
        type: SnackType.error,
      );
    } finally {
      uploadingPhotos[uploadKey] = false;
      uploadingPhotos.refresh();
    }
  }

  Future<void> updateInternalNotes(String jobId, String notes) async {
    if (savingNotes[jobId] == true) return;

    savingNotes[jobId] = true;
    savingNotes.refresh();

    try {
      await _db.collection('jobs').doc(jobId).update({
        'internalNotes': notes,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      AppSnackbar().show(
        title: 'Success',
        message: 'Notes updated successfully!',
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint("Error updating notes: $e");
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to update notes',
        type: SnackType.error,
      );
    } finally {
      savingNotes[jobId] = false;
      savingNotes.refresh();
    }
  }

  TextEditingController getNoteController(String jobId, String initialValue) {
    if (!noteControllers.containsKey(jobId)) {
      noteControllers[jobId] = TextEditingController(text: initialValue);
    }
    return noteControllers[jobId]!;
  }

  @override
  void onClose() {
    _jobsSubscription?.cancel();
    for (var sub in _taskSubscriptions.values) {
      sub.cancel();
    }
    for (var sub in _photoSubscriptions.values) {
      sub.cancel();
    }
    for (var controller in noteControllers.values) {
      controller.dispose();
    }
    super.onClose();
  }
}
