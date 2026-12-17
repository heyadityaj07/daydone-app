import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/controller/owner/settings/site_visit_calendar_controller.dart';
import 'package:day_done/model/holiday_request_model.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/model/private_event.dart';
import 'package:day_done/services/private_event_service.dart';
import 'package:day_done/model/site_visit_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/views/job/bottom_sheet/DeleteJobBottomSheet.dart';
import 'package:day_done/views/job/widget/dialogs/deleting_progress_dialog.dart';
import 'package:day_done/widget/calendar/calendar_layout_toggle.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CalendarController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ═══════════════════════════════════════════════════
  // DATA
  // ═══════════════════════════════════════════════════
  final RxList<HomeJobModel> jobs = <HomeJobModel>[].obs;
  final RxList<Map<String, dynamic>> employees = <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> tasks = <Map<String, dynamic>>[].obs;
  final RxList<SiteVisit> siteVisits = <SiteVisit>[].obs;
  final RxList<SiteVisitSlotModel> siteVisitSlots = <SiteVisitSlotModel>[].obs;
  final RxList<HolidayRequest> holidays = <HolidayRequest>[].obs;
  final RxList<PrivateEvent> privateEvents = <PrivateEvent>[].obs;

  // ═══════════════════════════════════════════════════
  // VIEW STATE
  // ═══════════════════════════════════════════════════
  final RxString selectedView = 'Daily'.obs; // 'Daily', 'Weekly', 'Monthly'
  final Rx<DateTime> selectedDate = DateTime.now().obs;
  final Rx<DateTime> focusedDay = DateTime.now().obs;
  final RxString selectedEmployee = 'all'.obs;
  final Rx<CalendarLayout> layout = CalendarLayout.classic.obs;
  final RxBool isLoading = false.obs;

  // ═══════════════════════════════════════════════════
  // SELECTED ITEM STATES
  // ═══════════════════════════════════════════════════
  final Rxn<HomeJobModel> selectedJob = Rxn<HomeJobModel>();
  final Rxn<SiteVisit> selectedSiteVisit = Rxn<SiteVisit>();

  // Tasks for selected job
  final RxList<Map<String, dynamic>> selectedJobTasks =
      <Map<String, dynamic>>[].obs;

  // Streaming subscriptions for cleanup
  final List<Function()> _unsubs = [];

  Map<String, Map<String, List<dynamic>>>? _cachedCalendarData;
  final Map<String, DayCellData> _cachedDayCellData = {};
  String _lastCacheKey = '';

  void invalidateCalendarCache() {
    _cachedCalendarData = null;
    _cachedDayCellData.clear();
    _lastCacheKey = '';
  }

  String get tenantId => AppPreferences.getTenantId() ?? '';

  // ═══════════════════════════════════════════════════
  // LIFECYCLE
  // ═══════════════════════════════════════════════════
  @override
  void onInit() {
    super.onInit();
    if (tenantId.isNotEmpty) {
      _listenToJobs();
      _listenToEmployees();
      _listenToTasks();
      _listenToSiteVisits();
      _listenToSiteVisitSlots();
      _listenToHolidays();
      _unsubs.add(
        PrivateEventService.listen(tenantId, privateEvents.assignAll),
      );
    }
    // Auto-load tasks when selectedJob changes
    ever(selectedJob, (_) => _loadJobTasks());
    ever(jobs, (_) => invalidateCalendarCache());
    ever(siteVisits, (_) => invalidateCalendarCache());
    ever(siteVisitSlots, (_) => invalidateCalendarCache());
    ever(holidays, (_) => invalidateCalendarCache());
    ever(tasks, (_) => invalidateCalendarCache());
    ever(selectedEmployee, (_) => invalidateCalendarCache());
  }

  @override
  void onClose() {
    for (final unsub in _unsubs) {
      unsub();
    }
    super.onClose();
  }

  // ═══════════════════════════════════════════════════
  // FIRESTORE LISTENERS
  // ═══════════════════════════════════════════════════
  void _listenToJobs() {
    isLoading.value = true;
    final sub = _db
        .collection('jobs')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen(
          (snapshot) {
            final list = snapshot.docs
                .map((doc) => HomeJobModel.fromFirestore(doc))
                .toList();
            list.sort((a, b) {
              if (a.scheduledAt == null && b.scheduledAt == null) return 0;
              if (a.scheduledAt == null) return 1;
              if (b.scheduledAt == null) return -1;
              return (a.scheduledAt ?? DateTime(1970)).compareTo(
                b.scheduledAt ?? DateTime(1970),
              );
            });
            jobs.value = list;
            isLoading.value = false;
          },
          onError: (e) {
            isLoading.value = false;
            debugPrint('Error listening to jobs: $e');
          },
        );
    _unsubs.add(sub.cancel);
  }

  void _listenToEmployees() {
    final sub = _db
        .collection('users')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen((snapshot) {
          employees.value = snapshot.docs
              .map((doc) => {'id': doc.id, ...doc.data()})
              .toList();
        });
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
        .snapshots()
        .listen(
          (snapshot) {
            final list = snapshot.docs
                .map((doc) => SiteVisit.fromFirestore(doc))
                .toList();
            // Sort by scheduledAt
            list.sort((a, b) {
              if (a.scheduledAt == null) return 1;
              if (b.scheduledAt == null) return -1;
              return (a.scheduledAt ?? DateTime(1970)).compareTo(
                b.scheduledAt ?? DateTime(1970),
              );
            });
            siteVisits.value = list;
          },
          onError: (e) {
            debugPrint('Error listening to site visits: $e');
          },
        );
    _unsubs.add(sub.cancel);
  }

  void _listenToSiteVisitSlots() {
    final sub = _db
        .collection('siteVisitSlots')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen(
          (snapshot) {
            final list = snapshot.docs
                .map((doc) => SiteVisitSlotModel.fromFirestore(doc))
                .toList();
            list.sort((a, b) => a.startTime.compareTo(b.startTime));
            siteVisitSlots.value = list;
          },
          onError: (e) {
            debugPrint('Error listening to site visit slots: $e');
          },
        );
    _unsubs.add(sub.cancel);
  }

  void _listenToHolidays() {
    final sub = _db
        .collection('holidayRequests')
        .where('tenantId', isEqualTo: tenantId)
        .where('status', isEqualTo: 'approved')
        .snapshots()
        .listen(
          (snapshot) {
            final list = <HolidayRequest>[];
            for (var doc in snapshot.docs) {
              try {
                final holiday = HolidayRequest.fromFirestore(doc);
                final status = holiday.status.toLowerCase();
                // Only show approved holidays in the calendar
                if (status != 'approved') continue;

                // Enrich employeeName if empty or generic
                String empName = holiday.employeeName.trim();
                if (empName.isEmpty || empName.toLowerCase() == 'employee') {
                  final empMatch = employees.firstWhereOrNull(
                    (e) => e['id'] == holiday.employeeId,
                  );
                  if (empMatch != null) {
                    empName =
                        (empMatch['name'] ??
                                empMatch['fullName'] ??
                                empMatch['displayName'] ??
                                empMatch['email'] ??
                                empName)
                            .toString();
                  }
                }

                list.add(
                  HolidayRequest(
                    id: holiday.id,
                    employeeName: empName.isNotEmpty ? empName : 'Team Member',
                    employeeEmail: holiday.employeeEmail,
                    employeeId: holiday.employeeId,
                    startDate: holiday.startDate,
                    endDate: holiday.endDate,
                    duration: holiday.duration,
                    note: holiday.note,
                    status: holiday.status,
                    requestedAt: holiday.requestedAt,
                    reviewedAt: holiday.reviewedAt,
                    reviewedBy: holiday.reviewedBy,
                    tenantId: holiday.tenantId,
                  ),
                );
              } catch (e) {
                debugPrint('Error parsing holiday ${doc.id}: $e');
              }
            }
            holidays.value = list;
          },
          onError: (e) {
            debugPrint('Error listening to holidayRequests: $e');
          },
        );
    _unsubs.add(sub.cancel);
  }

  void _loadJobTasks() {
    if (selectedJob.value == null) {
      selectedJobTasks.clear();
      return;
    }
    final jid = selectedJob.value?.id;
    final jobTasksList = tasks.where((t) => t['jobId'] == jid).toList();
    selectedJobTasks.value = jobTasksList;
  }

  // ═══════════════════════════════════════════════════
  // CALENDAR DATA HELPERS
  // ═══════════════════════════════════════════════════

  /// Build a map of dateKey -> {jobs, siteVisits}
  Map<String, Map<String, List<dynamic>>> get calendarData {
    final currentKey =
        '${selectedEmployee.value}_${jobs.length}_${siteVisits.length}_${siteVisitSlots.length}_${holidays.length}_${tasks.length}';
    if (_cachedCalendarData != null && _lastCacheKey == currentKey) {
      return _cachedCalendarData!;
    }

    final Map<String, Map<String, List<dynamic>>> result = {};

    // Filter jobs by selected employee
    final filteredJobs = _getFilteredJobs();

    // 1. Process authoritative site visits first
    // Note: converted site visits are intentionally kept on the calendar
    // (matching web behaviour — both the original visit card and the converted
    // job card appear on the same date).
    for (final sv in siteVisits) {
      final dt = sv.scheduledAt;
      if (dt == null) continue;

      final key = _dateKey(dt);
      result.putIfAbsent(
        key,
        () => {
          'jobs': [],
          'siteVisits': [],
          'siteVisitSlots': [],
          'holidays': [],
        },
      );
      final svList = result[key]?['siteVisits'];
      final exists =
          svList != null &&
          svList.any(
            (item) =>
                item is SiteVisit &&
                (item.id == sv.id ||
                    (sv.jobCardId.isNotEmpty &&
                        item.jobCardId == sv.jobCardId)),
          );
      if (!exists) {
        result[key]?['siteVisits']?.add(sv);
      }
    }

    // 2. Process filtered jobs
    for (final job in filteredJobs) {
      final isConvertedSiteVisit =
          job.convertedFromSiteVisit ||
          job.origin?['convertedFromSiteVisit'] == true;
      if (job.noDateRequired && !isConvertedSiteVisit) continue;
      final dt =
          (isConvertedSiteVisit
              ? job.scheduledAt ?? job.siteVisitDate
              : null) ??
          job.effectiveScheduledDate ??
          job.scheduledAt ??
          job.flexibleDateStart;
      if (dt == null) continue;

      final localDt = dt.toLocal();
      final startDate = DateTime(localDt.year, localDt.month, localDt.day);

      // Resolve end date: check all possible field names (cross-platform: Flutter & Web)
      DateTime baseEndDate = startDate;
      final endDate = job.endDate ?? job.flexibleDateEnd;
      if (endDate != null) {
        final localEnd = endDate.toLocal();
        final parsedEndDate = DateTime(
          localEnd.year,
          localEnd.month,
          localEnd.day,
        );
        if (!parsedEndDate.isBefore(startDate)) {
          baseEndDate = parsedEndDate;
        }
      }

      for (
        var d = startDate;
        !d.isAfter(baseEndDate);
        d = d.add(const Duration(days: 1))
      ) {
        final key = _dateKey(d);
        result.putIfAbsent(
          key,
          () => {
            'jobs': [],
            'siteVisits': [],
            'siteVisitSlots': [],
            'holidays': [],
          },
        );

        if (job.isSiteVisit) {
          final svList = result[key]?['siteVisits'];
          final alreadyPresent =
              svList != null &&
              svList.any(
                (item) =>
                    item is SiteVisit &&
                    (item.id == job.id ||
                        item.id == job.siteVisitId ||
                        (item.jobCardId.isNotEmpty &&
                            item.jobCardId == job.id)),
              );
          if (!alreadyPresent) {
            final effectiveSvId =
                (job.siteVisitId != null && job.siteVisitId!.isNotEmpty)
                ? job.siteVisitId!
                : job.id;
            result[key]?['siteVisits']?.add(
              SiteVisit(
                id: effectiveSvId,
                customerId: job.customerId,
                customerName: job.customerName.isNotEmpty
                    ? job.customerName
                    : job.title,
                customerAddress: job.propertyAddress.isNotEmpty
                    ? job.propertyAddress
                    : job.customerAddress,
                customerNotes: job.customerNotes,
                siteVisitNotes: job.siteVisitNotes.isNotEmpty
                    ? job.siteVisitNotes
                    : job.description,
                notes: job.internalNotes,
                status: job.status.toLowerCase() == 'completed'
                    ? 'completed'
                    : job.status.toLowerCase() == 'converted'
                    ? 'converted'
                    : 'scheduled',
                scheduledAt: dt.toLocal(),
                noTimeRequired: job.noTimeRequired,
                tenantId: job.tenantId,
                jobCardId: job.id,
              ),
            );
          }
        } else {
          // Exclude jobs linked to site visits and unsaved drafts. Created jobs
          // with a scheduled date still belong on the calendar.
          final isLinkedToSiteVisit =
              !isConvertedSiteVisit &&
              ((job.siteVisitId != null && job.siteVisitId!.isNotEmpty) ||
                  (job.origin != null && job.origin?['siteVisitId'] != null));
          final isDraft = job.status.toLowerCase() == 'draft';

          if (isLinkedToSiteVisit || isDraft) {
            continue;
          }

          result[key]?['jobs']?.add(job);

          // If this job was converted from a site visit, also add the original
          // site visit entry to the calendar on its visit date (matching web behaviour
          // where both the converted job card and the site visit appear).
          if (isConvertedSiteVisit) {
            final svDate = job.siteVisitDate ?? dt;
            final svKey = _dateKey(svDate);
            result.putIfAbsent(
              svKey,
              () => {
                'jobs': [],
                'siteVisits': [],
                'siteVisitSlots': [],
                'holidays': [],
              },
            );
            final svList = result[svKey]?['siteVisits'];
            final alreadyPresent =
                svList != null &&
                svList.any(
                  (item) =>
                      item is SiteVisit &&
                      (item.id == job.id ||
                          item.id == job.siteVisitId ||
                          (item.jobCardId.isNotEmpty &&
                              item.jobCardId == job.id)),
                );
            if (!alreadyPresent) {
              final effectiveSvId =
                  (job.siteVisitId != null && job.siteVisitId!.isNotEmpty)
                      ? job.siteVisitId!
                      : job.id;
              result[svKey]?['siteVisits']?.add(
                SiteVisit(
                  id: effectiveSvId,
                  customerId: job.customerId,
                  customerName: job.customerName.isNotEmpty
                      ? job.customerName
                      : job.title,
                  customerAddress: job.propertyAddress.isNotEmpty
                      ? job.propertyAddress
                      : job.customerAddress,
                  customerNotes: job.customerNotes,
                  siteVisitNotes: job.siteVisitNotes.isNotEmpty
                      ? job.siteVisitNotes
                      : job.description,
                  notes: job.internalNotes,
                  status: 'converted',
                  scheduledAt: svDate.toLocal(),
                  noTimeRequired: job.noTimeRequired,
                  tenantId: job.tenantId,
                  jobCardId: job.id,
                ),
              );
            }
          }
        }
      }
    }

    for (final slot in siteVisitSlots) {
      final key = _dateKey(slot.startTime);
      result.putIfAbsent(
        key,
        () => {
          'jobs': [],
          'siteVisits': [],
          'siteVisitSlots': [],
          'holidays': [],
        },
      );
      result[key]?['siteVisitSlots']?.add(slot);
    }

    for (final holiday in holidays) {
      if (holiday.status.toLowerCase() != 'approved') continue;
      final localStart = holiday.startDate.toLocal();
      final start = DateTime(localStart.year, localStart.month, localStart.day);
      final localEnd = holiday.endDate.toLocal();
      final rawEnd = DateTime(localEnd.year, localEnd.month, localEnd.day);
      final end = rawEnd.isBefore(start) ? start : rawEnd;

      for (var d = start; !d.isAfter(end); d = d.add(const Duration(days: 1))) {
        final key = _dateKey(d);
        result.putIfAbsent(
          key,
          () => {
            'jobs': [],
            'siteVisits': [],
            'siteVisitSlots': [],
            'holidays': [],
          },
        );
        result[key]?['holidays']?.add(holiday);
      }
    }

    _cachedCalendarData = result;
    _cachedDayCellData.clear();
    _lastCacheKey = currentKey;
    return result;
  }

  String _dateKey(DateTime dt) {
    final local = dt.toLocal();
    return '${local.year}-${local.month.toString().padLeft(2, '0')}-${local.day.toString().padLeft(2, '0')}';
  }

  DayCellData getDayCellData(DateTime date) {
    final key = _dateKey(date);
    final cached = _cachedDayCellData[key];
    if (cached != null) return cached;

    final data = calendarData[key];
    if (data == null) {
      const empty = DayCellData(
        jobCount: 0,
        siteVisitCount: 0,
        holidayCount: 0,
        remainingTasks: 0,
        hasUnscheduledRecurring: false,
      );
      _cachedDayCellData[key] = empty;
      return empty;
    }

    final rawJobs = data['jobs'] ?? const [];
    final rawSiteVisits = data['siteVisits'] ?? const [];
    final rawHolidays = data['holidays'] ?? const [];

    int approvedHolidays = 0;
    if (rawHolidays.isNotEmpty) {
      for (final h in rawHolidays) {
        if (h is HolidayRequest && h.status.toLowerCase() == 'approved') {
          if (selectedEmployee.value == 'all' ||
              h.employeeId == selectedEmployee.value) {
            approvedHolidays++;
          }
        }
      }
    }

    bool hasUnscheduledRecurring = false;
    int remainingTasks = 0;
    for (final j in rawJobs) {
      if (j is HomeJobModel) {
        if (j.isRecurring && j.status.toLowerCase() != 'scheduled') {
          hasUnscheduledRecurring = true;
        }
        final prog = getJobProgress(j);
        remainingTasks += (prog['remaining'] as int? ?? 0);
      }
    }

    final cellData = DayCellData(
      jobCount: rawJobs.length,
      siteVisitCount: rawSiteVisits.length,
      holidayCount: approvedHolidays,
      remainingTasks: remainingTasks,
      hasUnscheduledRecurring: hasUnscheduledRecurring,
    );
    _cachedDayCellData[key] = cellData;
    return cellData;
  }

  List<HomeJobModel> getJobsForDate(DateTime date) {
    final key = _dateKey(date);
    final data = calendarData[key];
    if (data == null) return [];
    final list = List<HomeJobModel>.from(data['jobs'] ?? []);

    List<HomeJobModel> activeList;
    if (selectedEmployee.value != 'all') {
      activeList = list.where((job) {
        // Fix: Also show the job if the employee is directly assigned to it, even without tasks
        final isAssignedToJob = (job.assignedEmployees ?? []).contains(
          selectedEmployee.value,
        );
        if (isAssignedToJob) return true;

        final validTasks = getJobTasks(job);
        return validTasks.isNotEmpty;
      }).toList();
    } else {
      activeList = list;
    }

    activeList.sort((a, b) {
      if (a.scheduledAt == null && b.scheduledAt == null) return 0;
      if (a.scheduledAt == null) return 1;
      if (b.scheduledAt == null) return -1;
      return (a.scheduledAt ?? DateTime(1970)).compareTo(
        b.scheduledAt ?? DateTime(1970),
      );
    });
    return activeList;
  }

  List<SiteVisit> getSiteVisitsForDate(DateTime date) {
    final key = _dateKey(date);
    final data = calendarData[key];
    if (data == null) return [];
    final list = List<SiteVisit>.from(data['siteVisits'] ?? []);
    list.sort((a, b) {
      if (a.noTimeRequired && !b.noTimeRequired) return 1;
      if (!a.noTimeRequired && b.noTimeRequired) return -1;
      final aDt = a.scheduledAt ?? DateTime(1970);
      final bDt = b.scheduledAt ?? DateTime(1970);
      return aDt.compareTo(bDt);
    });
    return list;
  }

  List<SiteVisitSlotModel> getSiteVisitSlotsForDate(DateTime date) {
    final key = _dateKey(date);
    final data = calendarData[key];
    if (data == null) return [];
    return List<SiteVisitSlotModel>.from(data['siteVisitSlots'] ?? []);
  }

  List<HolidayRequest> getHolidaysForDate(DateTime date) {
    final key = _dateKey(date);
    final data = calendarData[key];
    if (data == null) return [];
    final list = List<HolidayRequest>.from(
      data['holidays'] ?? [],
    ).where((h) => h.status.toLowerCase() == 'approved').toList();

    if (selectedEmployee.value != 'all') {
      return list.where((h) => h.employeeId == selectedEmployee.value).toList();
    }
    return list;
  }

  /// With one person selected: the whole-business events and their own.
  List<PrivateEvent> getPrivateEventsForDate(DateTime date) {
    final who = selectedEmployee.value;
    return privateEvents
        .where(
          (e) =>
              e.occursOn(date) &&
              (who == 'all' || e.isBusiness || e.createdBy == who),
        )
        .toList()
      ..sort((a, b) => a.startAt.compareTo(b.startAt));
  }

  int getHolidayCountForDate(DateTime date) => getHolidaysForDate(date).length;

  bool isOwnerEmployee(String employeeId) {
    final emp = employees.firstWhereOrNull((e) => e['id'] == employeeId);
    if (emp != null) {
      final role = emp['role']?.toString().toLowerCase();
      if (role == 'owner' || role == 'admin') return true;
    }
    return false;
  }

  int getJobCountForDate(DateTime date) => getJobsForDate(date).length;

  int getSiteVisitCountForDate(DateTime date) =>
      getSiteVisitsForDate(date).length;

  // List<dynamic> _getRawTasksForJob(HomeJobModel job) {
  //   if (job.tasks != null && job.tasks?.isNotEmpty == true)
  //     return job.tasks ?? [];
  //   if (job.employeeTasks != null && job.employeeTasks?.isNotEmpty == true)
  //     return job.employeeTasks ?? [];
  //   if (job.todos != null && job.todos?.isNotEmpty == true)
  //     return job.todos ?? [];
  //   return job.effectiveTasks;
  // }

  List<Map<String, dynamic>> getJobTasks(HomeJobModel job) {
    final list = <Map<String, dynamic>>[];

    // Use the selected employee from the dropdown for filtering, if applicable.
    final filterUserId = selectedEmployee.value == 'all'
        ? null
        : selectedEmployee.value;

    // ONLY prioritize 'todos', as this is the modern web app standard.
    // Do not fallback to employeeTasks or standalone tasks to avoid counting line items.
    if (job.todos != null && job.todos!.isNotEmpty) {
      for (var t in job.todos!) {
        if (t is Map) {
          final map = Map<String, dynamic>.from(t);

          // Filter based on assignedEmployees
          final rawAssignees =
              map['assignedEmployees'] ?? map['assignees'] ?? [];

          // If there are no assigned employees, skip calculation for this todo entirely
          if (rawAssignees is! List || rawAssignees.isEmpty) {
            continue;
          }

          bool isAssignedToSelectedUser = true;

          // If a specific employee is selected, check if they are in the assignees list
          if (filterUserId != null) {
            isAssignedToSelectedUser = rawAssignees.any((a) {
              if (a is Map) return a['id'] == filterUserId;
              return a.toString() == filterUserId;
            });
          }

          // Only show/count if the selected employee is assigned (or if 'all' is selected and it has at least one assignee)
          if (isAssignedToSelectedUser) {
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

  Map<String, dynamic> calculateEmployeeProgress(HomeJobModel job) {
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

  int getIncompleteTasksCountForDate(DateTime date) {
    final dayJobs = getJobsForDate(date);
    int count = 0;
    for (var job in dayJobs) {
      final progress = getJobProgress(job);
      count += (progress['remaining'] as int? ?? 0);
    }
    return count;
  }

  List<HomeJobModel> _getFilteredJobs() {
    var filtered = List<HomeJobModel>.from(jobs);

    if (selectedEmployee.value != 'all') {
      final eid = selectedEmployee.value;

      // 1. Get Job IDs from standalone tasks assigned to this employee
      final assignedJobIdsFromTasks = tasks
          .where((t) => (t['assignedTo'] as List? ?? []).contains(eid))
          .map((t) => t['jobId'] as String?)
          .whereType<String>()
          .toSet();

      filtered = filtered.where((j) {
        // 2. Check direct assignment to the job
        final isAssignedToJob = (j.assignedEmployees ?? []).contains(eid);
        if (isAssignedToJob) return true;

        // 3. Check assignment via standalone tasks
        if (assignedJobIdsFromTasks.contains(j.id)) return true;

        // 4. Check assignment via embedded tasks (employeeTasks or tasks)
        final embeddedTasks = j.effectiveTasks;
        for (final task in embeddedTasks) {
          if (task is Map) {
            final assigned = task['assignedTo'];
            if (assigned is List && assigned.contains(eid)) return true;
            if (assigned == eid) return true;
          }
        }

        return false;
      }).toList();
    }
    return filtered;
  }

  // ═══════════════════════════════════════════════════
  // PAYMENT STATUS LOGIC
  // ═══════════════════════════════════════════════════

  /// Returns null, 'green', 'orange', or 'red'
  String? getPaymentStatusColor(HomeJobModel job) {
    // 1. Paid or fully paid (remaining amount 0) is always green
    if (job.paymentStatus == 'paid' || job.remainingAmount <= 0) {
      return 'green';
    }

    // 2. Determine the reference date (Completion date if exists, else Scheduled date)
    final referenceDate = job.completedAt ?? job.scheduledAt;
    if (referenceDate == null) return null;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final ref = DateTime(
      referenceDate.year,
      referenceDate.month,
      referenceDate.day,
    );
    final daysSince = today.difference(ref).inDays;

    // 3. Not paid - apply rules based on completion/scheduled date
    // Future jobs don't show payment warnings
    if (daysSince < 0) return null;

    // Not paid for more than 14 days after completion -> red
    if (daysSince > 14) {
      return 'red';
    }

    // Not paid after completion date (0-14 days) -> orange
    // We only show this if the job is actually completed or the scheduled date has passed
    return 'orange';
  }

  Color getPaymentBorderColor(HomeJobModel job) {
    final c = getPaymentStatusColor(job);
    switch (c) {
      case 'green':
        return Colors.green;
      case 'orange':
        return Colors.orange;
      case 'red':
        return Colors.red;
      default:
        return Colors.transparent;
    }
  }

  // ═══════════════════════════════════════════════════
  // TASK HELPERS
  // ═══════════════════════════════════════════════════
  List<Map<String, dynamic>> getTasksForJob(String jobId) {
    return tasks.where((t) => t['jobId'] == jobId).toList();
  }

  List<Map<String, dynamic>> getAssignedEmployeesForJob(HomeJobModel job) {
    final jobTasks = getTasksForJob(job.id);
    final Set<String> empIds = {};

    // 1. From job document direct assignment
    if (job.assignedEmployees != null) {
      empIds.addAll(job.assignedEmployees?.map((e) => e.toString()) ?? []);
    }

    // 2. From standalone tasks
    for (final t in jobTasks) {
      final assigned = t['assignedTo'];
      if (assigned is List) {
        for (final e in assigned) {
          empIds.add(e.toString());
        }
      } else if (assigned is String) {
        empIds.add(assigned);
      }
    }

    // 3. From embedded tasks in job document
    for (final t in job.effectiveTasks) {
      if (t is Map) {
        final assigned = t['assignedTo'];
        if (assigned is List) {
          for (final e in assigned) {
            empIds.add(e.toString());
          }
        } else if (assigned is String) {
          empIds.add(assigned);
        }
      }
    }

    return empIds
        .map((id) => employees.firstWhereOrNull((e) => e['id'] == id))
        .where((e) => e != null)
        .cast<Map<String, dynamic>>()
        .toList();
  }

  // ═══════════════════════════════════════════════════
  // NAVIGATION
  // ═══════════════════════════════════════════════════
  void setViewType(String view) {
    if (view == 'Monthly') {
      focusedDay.value = selectedDate.value;
    }
    selectedView.value = view;
  }

  void previousDay() {
    if (selectedView.value == 'Weekly') {
      selectedDate.value = selectedDate.value.subtract(const Duration(days: 7));
    } else if (selectedView.value == 'Monthly') {
      final prevMonth = DateTime(
        focusedDay.value.year,
        focusedDay.value.month - 1,
        1,
      );
      focusedDay.value = prevMonth;
      selectedDate.value = prevMonth;
    } else {
      selectedDate.value = selectedDate.value.subtract(const Duration(days: 1));
    }
  }

  void nextDay() {
    if (selectedView.value == 'Weekly') {
      selectedDate.value = selectedDate.value.add(const Duration(days: 7));
    } else if (selectedView.value == 'Monthly') {
      final nextMonth = DateTime(
        focusedDay.value.year,
        focusedDay.value.month + 1,
        1,
      );
      focusedDay.value = nextMonth;
      selectedDate.value = nextMonth;
    } else {
      selectedDate.value = selectedDate.value.add(const Duration(days: 1));
    }
  }

  void goToToday() {
    final now = DateTime.now();
    selectedDate.value = now;
    focusedDay.value = now;
  }

  // ═══════════════════════════════════════════════════
  // JOB ACTIONS
  // ═══════════════════════════════════════════════════
  Future<void> markJobComplete(String jobId) async {
    try {
      final batch = _db.batch();
      final jobTasks_ = getTasksForJob(jobId);
      for (final task in jobTasks_) {
        final ref = _db.collection('tasks').doc(task['id']);
        batch.update(ref, {
          'completed': true,
          'completedAt': FieldValue.serverTimestamp(),
        });
      }
      batch.update(_db.collection('jobs').doc(jobId), {'status': 'completed'});
      await batch.commit();
      AppSnackbar().show(
        title: 'Success',
        message: 'Job marked as completed!',
        type: SnackType.success,
      );
      selectedJob.value = null;
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to mark job as complete.',
        type: SnackType.error,
      );
    }
  }

  Future<void> rescheduleJob(String jobId, DateTime targetDate) async {
    try {
      await _db.collection('jobs').doc(jobId).update({
        'scheduledAt': Timestamp.fromDate(targetDate),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      AppSnackbar().show(
        title: 'Success',
        message: 'Job rescheduled successfully!',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to reschedule job.',
        type: SnackType.error,
      );
    }
  }

  Future<void> deleteJob(HomeJobModel job) async {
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
      final batch = _db.batch();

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
          await _db.collection('tenants').doc(tenantId).update({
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
      selectedJob.value = null;
    } catch (e) {
      debugPrint('Failed to delete: $e');
    } finally {
      DeletingProgressDialog.hide();
    }
  }

  // ═══════════════════════════════════════════════════
  // SITE VISIT ACTIONS
  // ═══════════════════════════════════════════════════
  Future<void> addSiteVisit({
    required String customerId,
    required String customerName,
    required String customerEmail,
    required String customerPhone,
    required String customerAddress,
    String notes = '',
    required DateTime scheduledAt,
    bool noTimeRequired = false,
  }) async {
    try {
      await _db.collection('siteVisits').add({
        'customerId': customerId,
        'customerName': customerName,
        'customerEmail': customerEmail,
        'customerPhone': customerPhone,
        'customerAddress': customerAddress,
        'notes': notes,
        'status': 'scheduled',
        'scheduledAt': Timestamp.fromDate(scheduledAt),
        'noTimeRequired': noTimeRequired,
        'tenantId': tenantId,
        'createdAt': FieldValue.serverTimestamp(),
      });
      AppSnackbar().show(
        title: 'Success',
        message: 'Site visit added successfully!',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to add site visit: $e',
        type: SnackType.error,
      );
    }
  }

  Future<void> deleteSiteVisit(SiteVisit siteVisit) async {
    try {
      final linkedJobIds = <String>{};
      for (final job in jobs) {
        final originSiteVisitId = job.origin?['siteVisitId']?.toString();
        if (job.id == siteVisit.jobCardId ||
            job.siteVisitId == siteVisit.id ||
            originSiteVisitId == siteVisit.id ||
            (siteVisit.jobCardId.isEmpty && job.id == siteVisit.id)) {
          linkedJobIds.add(job.id);
        }
      }

      final batch = _db.batch();
      if (siteVisits.any((visit) => visit.id == siteVisit.id)) {
        batch.delete(_db.collection('siteVisits').doc(siteVisit.id));
      }
      for (final jobId in linkedJobIds) {
        batch.delete(_db.collection('jobs').doc(jobId));
      }
      await batch.commit();

      AppSnackbar().show(
        title: 'Success',
        message: 'Site visit deleted!',
        type: SnackType.success,
      );
      selectedSiteVisit.value = null;
    } catch (e) {
      debugPrint('Failed to delete site visit ${siteVisit.id}: $e');
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to delete site visit: $e',
        type: SnackType.error,
      );
    }
  }

  Future<void> convertSiteVisitToJob(SiteVisit siteVisit) async {
    try {
      await _db.collection('siteVisits').doc(siteVisit.id).update({
        'status': 'converted',
      });
      selectedSiteVisit.value = null;
      // Navigate to add job screen with pre-filled data
      Get.toNamed(
        Routes.addJob,
        arguments: {
          'fromSiteVisit': true,
          'siteVisitId': siteVisit.id,
          'customerId': siteVisit.customerId,
          'customerName': siteVisit.customerName,
          'notes': siteVisit.notes,
        },
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to convert site visit.',
        type: SnackType.error,
      );
    }
  }

  // ═══════════════════════════════════════════════════
  // DATE / FORMAT HELPERS
  // ═══════════════════════════════════════════════════
  bool isToday() {
    final now = DateTime.now();
    if (selectedView.value == 'Weekly') {
      final current = selectedDate.value;
      final startOfWeek = current.subtract(Duration(days: current.weekday % 7));
      final endOfWeek = startOfWeek.add(const Duration(days: 6));
      return now.isAfter(startOfWeek.subtract(const Duration(seconds: 1))) &&
          now.isBefore(endOfWeek.add(const Duration(days: 1)));
    }
    if (selectedView.value == 'Monthly') {
      return focusedDay.value.year == now.year &&
          focusedDay.value.month == now.month;
    }
    return selectedDate.value.year == now.year &&
        selectedDate.value.month == now.month &&
        selectedDate.value.day == now.day;
  }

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
    const days = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];

    if (selectedView.value == 'Weekly') {
      final current = selectedDate.value;
      final startOfWeek = current.subtract(Duration(days: current.weekday % 7));
      final endOfWeek = startOfWeek.add(const Duration(days: 6));
      final startDay = startOfWeek.day.toString();
      final endDay = endOfWeek.day.toString();
      final endMonthName = months[endOfWeek.month - 1];
      if (startOfWeek.month != endOfWeek.month) {
        final startMonthName = months[startOfWeek.month - 1];
        return '$startDay $startMonthName - $endDay $endMonthName, ${endOfWeek.year}';
      }
      return '$startDay - $endDay $endMonthName, ${selectedDate.value.year}';
    }

    if (selectedView.value == 'Monthly') {
      return '${months[focusedDay.value.month - 1]} ${focusedDay.value.year}';
    }

    final dayName = days[selectedDate.value.weekday - 1];
    final monthName = months[selectedDate.value.month - 1];
    return '$dayName, $monthName ${selectedDate.value.day}, ${selectedDate.value.year}';
  }

  String formatTime(
    DateTime? dt, {
    bool noTime = false,
    String? scheduledTime,
  }) {
    if (noTime) return 'No time set';
    // If the raw scheduledTime string is missing or placeholder, show 'No time set'
    if (scheduledTime != null) {
      final t = scheduledTime.trim();
      if (t.isEmpty ||
          t == 'N/A' ||
          t == 'N/A:--' ||
          t == '00:00' ||
          t.toLowerCase() == 'select time') {
        return 'No time set';
      }
      // Use the raw string directly if it looks like HH:mm
      if (RegExp(r'^\d{1,2}:\d{2}$').hasMatch(t) && t != '00:00') {
        return t;
      }
    }
    if (dt == null) return 'No time set';
    // If scheduledAt is midnight and no scheduledTime string, treat as no time
    if (dt.hour == 0 && dt.minute == 0 && scheduledTime == null) {
      return 'No time set';
    }
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  // ═══════════════════════════════════════════════════
  // STATUS COLORS
  // ═══════════════════════════════════════════════════
  Color getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'scheduled':
        return Colors.blue;
      case 'in_progress':
        return Colors.orange;
      case 'pending':
        return Colors.purple;
      case 'created':
        return Colors.deepPurple;
      case 'cancelled':
        return Colors.grey;
      default:
        return Colors.grey;
    }
  }

  Color getStatusBgColor(String status) =>
      getStatusColor(status).withOpacity(0.12);

  String getStatusLabel(String raw) {
    switch (raw.toLowerCase()) {
      case 'in_progress':
        return 'In Progress';
      default:
        return raw[0].toUpperCase() + raw.substring(1);
    }
  }
}

class DayCellData {
  final int jobCount;
  final int siteVisitCount;
  final int holidayCount;
  final int remainingTasks;
  final bool hasUnscheduledRecurring;

  const DayCellData({
    required this.jobCount,
    required this.siteVisitCount,
    required this.holidayCount,
    required this.remainingTasks,
    required this.hasUnscheduledRecurring,
  });
}
