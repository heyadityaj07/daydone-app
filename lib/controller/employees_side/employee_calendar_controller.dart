import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/model/holiday_request_model.dart';
import 'package:day_done/model/private_event.dart';
import 'package:day_done/services/private_event_service.dart';
import 'package:day_done/model/site_visit_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/widget/calendar/calendar_entry.dart';
import 'package:day_done/widget/calendar/calendar_layout_toggle.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

class EmployeeCalendarController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ── Data ──────────────────────────────────────────────────────────────────
  final RxList<HomeJobModel> jobs = <HomeJobModel>[].obs;
  final RxList<Map<String, dynamic>> tasks = <Map<String, dynamic>>[].obs;
  final RxList<SiteVisit> siteVisits = <SiteVisit>[].obs;
  final RxList<PrivateEvent> privateEvents = <PrivateEvent>[].obs;
  final RxList<HolidayRequest> approvedHolidays = <HolidayRequest>[].obs;
  final RxList<Map<String, dynamic>> employees = <Map<String, dynamic>>[].obs;

  // ── View State ─────────────────────────────────────────────────────────────
  final RxString selectedView = 'Daily'.obs;
  final Rx<CalendarLayout> layout = CalendarLayout.classic.obs;
  final Rx<DateTime> selectedDate = DateTime.now().obs;
  final Rx<DateTime> focusedDay = DateTime.now().obs;
  final RxBool isLoading = false.obs;
  final RxString searchQuery = ''.obs;
  final RxSet<String> expandedJobs = <String>{}.obs;

  final List<Function()> _unsubs = [];

  String get tenantId => AppPreferences.getTenantId() ?? '';
  String get userId => _auth.currentUser?.uid ?? '';

  @override
  void onInit() {
    super.onInit();
    if (tenantId.isNotEmpty && userId.isNotEmpty) {
      _listenToJobs();
      _listenToTasks();
      _listenToSiteVisits();
      _listenToApprovedHolidays();
      _fetchEmployees();
      _unsubs.add(
        PrivateEventService.listen(tenantId, privateEvents.assignAll),
      );
    }
  }

  @override
  void onClose() {
    for (final unsub in _unsubs) {
      unsub();
    }
    super.onClose();
  }

  List<PrivateEvent> getPrivateEventsForDate(DateTime date) =>
      privateEvents.where((e) => e.occursOn(date)).toList()
        ..sort((a, b) => a.startAt.compareTo(b.startAt));

  // ── Listeners ──────────────────────────────────────────────────────────────

  void _listenToJobs() {
    isLoading.value = true;
    final sub = _db
        .collection('jobs')
        .where('tenantId', isEqualTo: tenantId)
        .where('status', isNotEqualTo: 'completed')
        .snapshots()
        .listen((snapshot) {
          jobs.value = snapshot.docs
              .map((doc) => HomeJobModel.fromFirestore(doc))
              .toList();
          isLoading.value = false;
        }, onError: (e) => isLoading.value = false);
    _unsubs.add(sub.cancel);
  }

  void _listenToTasks() {
    final sub = _db
        .collection('tasks')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen((snapshot) {
          tasks.value = snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .toList();
        });
    _unsubs.add(sub.cancel);
  }

  void _listenToSiteVisits() {
    final sub = _db
        .collection('siteVisits')
        .where('tenantId', isEqualTo: tenantId)
        .where('status', isEqualTo: 'scheduled') // Only fetch scheduled ones
        .snapshots()
        .listen((snapshot) {
          final list = snapshot.docs
              .map((doc) => SiteVisit.fromFirestore(doc))
              .toList();
          list.sort(
            (a, b) => (a.scheduledAt ?? DateTime(0)).compareTo(
              b.scheduledAt ?? DateTime(0),
            ),
          );
          siteVisits.value = list;
        });
    _unsubs.add(sub.cancel);
  }

  void _listenToApprovedHolidays() {
    final sub = _db
        .collection('holidayRequests')
        .where('tenantId', isEqualTo: tenantId)
        .where('employeeId', isEqualTo: userId)
        .where('status', isEqualTo: 'approved')
        .snapshots()
        .listen((snapshot) {
          approvedHolidays.value = snapshot.docs
              .map((doc) => HolidayRequest.fromFirestore(doc))
              .where((h) => h.status.toLowerCase() == 'approved')
              .toList();
        }, onError: (_) {});
    _unsubs.add(sub.cancel);
  }

  List<HolidayRequest> getHolidaysForDate(DateTime date) {
    final checkDate = DateTime(date.year, date.month, date.day);
    return approvedHolidays.where((h) {
      if (h.status.toLowerCase() != 'approved') return false;
      final start = DateTime(h.startDate.year, h.startDate.month, h.startDate.day);
      final rawEnd = DateTime(h.endDate.year, h.endDate.month, h.endDate.day);
      final end = rawEnd.isBefore(start) ? start : rawEnd;
      return !checkDate.isBefore(start) && !checkDate.isAfter(end);
    }).toList();
  }

  Future<void> _fetchEmployees() async {
    try {
      final snap = await _db
          .collection('users')
          .where('tenantId', isEqualTo: tenantId)
          .get();
      employees.value = snap.docs
          .map((d) => {'id': d.id, ...d.data()})
          .toList();
    } catch (_) {}
  }

  // ── Filtering Logic ────────────────────────────────────────────────────────

  List<HomeJobModel> get assignedJobs {
    final uid = userId;
    if (uid.isEmpty) return [];

    return jobs.where((j) {
      // 0. Assignment Check (matches employe_home.dart logic)
      bool isAssignedDirectly = (j.assignedEmployees ?? []).contains(uid);

      bool isAssignedViaTask = getTasksForJob(j.id).any((t) {
        final dynamic rawAssigned = t['assignedTo'] ?? t['assignedEmployees'];
        if (rawAssigned is List) return rawAssigned.contains(uid);
        if (rawAssigned is String) return rawAssigned == uid;
        return false;
      });

      bool isAssignedViaEmbeddedTask = _getTodosForUser(j).isNotEmpty;

      if (!isAssignedDirectly &&
          !isAssignedViaTask &&
          !isAssignedViaEmbeddedTask) {
        return false;
      }

      // Apply search filter
      if (searchQuery.isNotEmpty) {
        final query = searchQuery.toLowerCase();
        final matchesTitle = j.title.toLowerCase().contains(query);
        final matchesCustomer = j.customerName.toLowerCase().contains(query);

        final jobTasks = getTasksForJob(j.id);
        final matchesTasks = jobTasks.any((t) {
          final taskName = (t['title'] ?? t['name'] ?? '')
              .toString()
              .toLowerCase();
          return taskName.contains(query);
        });

        return matchesTitle || matchesCustomer || matchesTasks;
      }

      return true;
    }).toList();
  }

  List<HomeJobModel> getJobsForDate(DateTime date) {
    final checkDate = DateTime(date.year, date.month, date.day);
    final filteredJobs = assignedJobs.where((j) {
      final status = j.status.toLowerCase();
      if (status == 'completed' || status == 'completed_payment') return false;

      final progress = getJobProgress(j);
      final total = progress['total'] as int? ?? 0;
      final completed = progress['completed'] as int? ?? 0;

      // Hide job completely if it has tasks and all of them are completed
      if (total > 0 && completed == total) {
        return false;
      }

      final start = j.scheduledAt;
      final end = j.endDate;

      if (start == null) return false;

      final startDay = DateTime(start.year, start.month, start.day);
      if (end != null) {
        final endDay = DateTime(end.year, end.month, end.day);
        return !checkDate.isBefore(startDay) && !checkDate.isAfter(endDay);
      }
      return startDay == checkDate;
    }).toList();

    // Sort by time order (ascending)
    filteredJobs.sort((a, b) {
      final timeA = a.scheduledAt ?? DateTime(0);
      final timeB = b.scheduledAt ?? DateTime(0);
      return timeA.compareTo(timeB);
    });

    return filteredJobs;
  }

  List<SiteVisit> getSiteVisitsForDate(DateTime date) {
    final dateKey = _formatDateKey(date);
    return siteVisits
        .where(
          (sv) =>
              sv.scheduledAt != null &&
              _formatDateKey(sv.scheduledAt!) == dateKey,
        )
        .toList();
  }

  String _formatDateKey(DateTime dt) => '${dt.year}-${dt.month}-${dt.day}';

  int getJobCountForDate(DateTime date) => getJobsForDate(date).length;

  List<Map<String, dynamic>> _getTodosForUser(HomeJobModel job) {
    final uid = userId;
    if (uid.isEmpty) return [];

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
              return e.toString() == uid;
            });
          }
          if (rawAssigned is String && rawAssigned.isNotEmpty)
            return rawAssigned == uid;

          return false; // MUST be specifically assigned in the todo
        })
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Map<String, dynamic> getJobProgress(HomeJobModel job) {
    // The user requested: "todo na hisab thi count thavu joiye assignedEmployees hovu joiye to j dekhashe"
    final userTodos = _getTodosForUser(job);

    if (userTodos.isEmpty) {
      return {'completed': 0, 'remaining': 0, 'total': 0, 'percentage': 0.0};
    }

    final int total = userTodos.length;
    final int completed = userTodos.where((t) {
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

    final int remaining = total - completed;

    return {
      'completed': completed,
      'remaining': remaining,
      'total': total,
      'percentage': total > 0 ? completed / total : 0.0,
    };
  }

  Map<String, dynamic> getJobProgressById(String jobId) {
    final job = jobs.firstWhereOrNull((j) => j.id == jobId);
    if (job == null)
      return {'completed': 0, 'remaining': 0, 'total': 0, 'percentage': 0.0};
    return getJobProgress(job);
  }

  List<Map<String, dynamic>> getItemsForJob(HomeJobModel job) {
    return _getTodosForUser(job);
  }

  List<Map<String, dynamic>> getTasksForJob(String jobId) {
    return tasks.where((t) => t['jobId'] == jobId).toList();
  }

  int getIncompleteTasksCountForDate(DateTime date) {
    final dayJobs = getJobsForDate(date);
    int count = 0;
    for (var job in dayJobs) {
      final progress = getJobProgress(job);
      count += (progress['remaining'] as int? ?? 0);
    }
    return count;
  }

  // ── Actions ────────────────────────────────────────────────────────────────

  Future<void> updateTaskStatus(
    HomeJobModel job,
    String taskId,
    bool completed,
  ) async {
    final isLegacy =
        job.employeeTaskMode == null || job.employeeTaskMode == 'tasks';

    try {
      if (isLegacy) {
        await _db.collection('tasks').doc(taskId).update({
          'completed': completed,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        final displayName = AppPreferences.getDisplayName() ?? 'Employee';
        final currentUid = userId;
        final docRef = _db.collection('jobs').doc(job.id);

        await _db.runTransaction((transaction) async {
          final snap = await transaction.get(docRef);
          if (!snap.exists) throw Exception('Job not found');

          final currentTodos = List<dynamic>.from(snap.data()?['todos'] ?? []);
          final transactionUpdated = currentTodos.map((t) {
            if (t is Map && t['id'] == taskId) {
              final updatedTodo = Map<String, dynamic>.from(t);
              if (completed) {
                updatedTodo['completed'] = true;
                updatedTodo['skipped'] = false;
                updatedTodo['status'] = 'completed';
                updatedTodo['completedBy'] = currentUid;
                updatedTodo['completedByName'] = displayName;
                updatedTodo['completedAt'] = Timestamp.now();
                updatedTodo['skippedAt'] = null;
                updatedTodo['skipReason'] = null;
              } else {
                updatedTodo['completed'] = false;
                updatedTodo['skipped'] = false;
                updatedTodo['status'] = 'pending';
                updatedTodo['completedBy'] = null;
                updatedTodo['completedByName'] = null;
                updatedTodo['completedAt'] = null;
                updatedTodo['skippedAt'] = null;
                updatedTodo['skipReason'] = null;
              }
              return updatedTodo;
            }
            return t;
          }).toList();

          transaction.update(docRef, {
            'todos': transactionUpdated,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        });
      }

      AppSnackbar().show(
        title: 'Success',
        message: 'Task marked as completed',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to update task',
        type: SnackType.error,
      );
    }
  }

  void toggleJobExpansion(String jobId) {
    if (expandedJobs.contains(jobId)) {
      expandedJobs.remove(jobId);
    } else {
      expandedJobs.add(jobId);
    }
  }

  // ── Navigation ─────────────────────────────────────────────────────────────

  void setViewType(String view) {
    selectedView.value = view;
    if (view == 'Monthly') focusedDay.value = selectedDate.value;
  }

  void previousDay() {
    if (selectedView.value == 'Weekly') {
      selectedDate.value = selectedDate.value.subtract(const Duration(days: 7));
    } else if (selectedView.value == 'Monthly') {
      focusedDay.value = DateTime(
        focusedDay.value.year,
        focusedDay.value.month - 1,
        1,
      );
    } else {
      selectedDate.value = selectedDate.value.subtract(const Duration(days: 1));
    }
  }

  void nextDay() {
    if (selectedView.value == 'Weekly') {
      selectedDate.value = selectedDate.value.add(const Duration(days: 7));
    } else if (selectedView.value == 'Monthly') {
      focusedDay.value = DateTime(
        focusedDay.value.year,
        focusedDay.value.month + 1,
        1,
      );
    } else {
      selectedDate.value = selectedDate.value.add(const Duration(days: 1));
    }
  }

  void goToToday() {
    final now = DateTime.now();
    selectedDate.value = now;
    focusedDay.value = now;
  }

  // ── Formatters ─────────────────────────────────────────────────────────────

  String getFormattedDate() {
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    if (selectedView.value == 'Weekly') {
      final start = selectedDate.value.subtract(
        Duration(days: selectedDate.value.weekday % 7),
      );
      final end = start.add(const Duration(days: 6));
      return '${start.day} ${months[start.month - 1]} - ${end.day} ${months[end.month - 1]}, ${end.year}';
    }
    if (selectedView.value == 'Monthly') {
      return '${months[focusedDay.value.month - 1]} ${focusedDay.value.year}';
    }
    return '${selectedDate.value.day} ${months[selectedDate.value.month - 1]} ${selectedDate.value.year}';
  }

  String formatTime(DateTime? dt, {bool noTime = false}) {
    if (noTime || dt == null) return 'No time set';
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  /// Whether the visible day, week or month contains today.
  bool isToday() {
    final now = DateTime.now();
    if (selectedView.value == 'Monthly') {
      return focusedDay.value.year == now.year &&
          focusedDay.value.month == now.month;
    }
    if (selectedView.value == 'Weekly') {
      return weekOf(selectedDate.value).any(
        (d) => d.year == now.year && d.month == now.month && d.day == now.day,
      );
    }
    return selectedDate.value.year == now.year &&
        selectedDate.value.month == now.month &&
        selectedDate.value.day == now.day;
  }
}
