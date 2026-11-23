import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../configure/color.dart';
import '../../../configure/custom_snackbar.dart';
import '../../../model/holiday_request_model.dart';

class MyHolidaysController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  var holidayRequests = <HolidayRequest>[].obs;
  var isLoading = false.obs;

  // Form Controllers for Add Holiday
  final startDateController = TextEditingController();
  final endDateController = TextEditingController();
  final reasonController = TextEditingController();

  final Rx<DateTime?> _startDate = Rx<DateTime?>(null);
  final Rx<DateTime?> _endDate = Rx<DateTime?>(null);
  final RxString duration = "".obs;

  var checkingConflicts = false.obs;
  var conflictMessage = ''.obs;

  var allowance = 26.obs;

  DateTime? get startDate => _startDate.value;
  DateTime? get endDate => _endDate.value;

  @override
  void onInit() {
    super.onInit();
    listenToHolidays();
  }

  @override
  void onClose() {
    startDateController.dispose();
    endDateController.dispose();
    reasonController.dispose();
    super.onClose();
  }

  void listenToHolidays() async {
    String? tenantId = AppPreferences.getTenantId();
    String? employeeId = _auth.currentUser?.uid;

    if (tenantId == null || employeeId == null) return;

    // Fetch Allowance
    final userDoc = await _firestore.collection('users').doc(employeeId).get();
    allowance.value =
        (userDoc.data()?['holidayAllowance'] as num?)?.toInt() ?? 26;

    _firestore
        .collection('holidayRequests')
        .where('tenantId', isEqualTo: tenantId)
        .where('employeeId', isEqualTo: employeeId)
        .orderBy('requestedAt', descending: true)
        .snapshots()
        .listen((snapshot) {
          holidayRequests.value = snapshot.docs
              .map((doc) => HolidayRequest.fromFirestore(doc))
              .toList();
        });
  }

  void clearForm() {
    _startDate.value = null;
    _endDate.value = null;
    duration.value = "";
    startDateController.clear();
    endDateController.clear();
    reasonController.clear();
    checkingConflicts.value = false;
    conflictMessage.value = '';
  }

  Future<String?> _checkConflicts(
    DateTime start,
    DateTime end,
    String employeeId,
    String tenantId, {
    String? excludeHolidayId,
  }) async {
    try {
      final checkStart = DateTime(start.year, start.month, start.day);
      final checkEnd = DateTime(end.year, end.month, end.day, 23, 59, 59);

      // 1. Check for overlapping jobs
      final jobsSnap = await _firestore
          .collection('jobs')
          .where('tenantId', isEqualTo: tenantId)
          .where('assignedEmployees', arrayContains: employeeId)
          .get();

      int conflictingJobsCount = 0;

      for (var doc in jobsSnap.docs) {
        final data = doc.data();
        final status = data['status']?.toString().toLowerCase();
        if (status == 'completed' ||
            status == 'completed_payment' ||
            status == 'cancelled')
          continue;

        final jobStartTimestamp = data['scheduledAt'] as Timestamp?;
        final jobEndTimestamp = data['scheduledEndAt'] as Timestamp?;

        if (jobStartTimestamp != null) {
          final jobStart = jobStartTimestamp.toDate();
          final jStart = DateTime(jobStart.year, jobStart.month, jobStart.day);
          DateTime jEnd;
          if (jobEndTimestamp != null) {
            final jobEnd = jobEndTimestamp.toDate();
            jEnd = DateTime(jobEnd.year, jobEnd.month, jobEnd.day, 23, 59, 59);
          } else {
            jEnd = DateTime(
              jobStart.year,
              jobStart.month,
              jobStart.day,
              23,
              59,
              59,
            );
          }

          if ((jStart.isBefore(checkEnd) ||
                  jStart.isAtSameMomentAs(checkEnd)) &&
              (jEnd.isAfter(checkStart) || jEnd.isAtSameMomentAs(checkStart))) {
            conflictingJobsCount++;
          }
        }
      }

      if (conflictingJobsCount > 0) {
        return 'You have $conflictingJobsCount job(s) scheduled on the selected dates.';
      }

      // 2. Check for overlapping holidays
      final holidaysSnap = await _firestore
          .collection('holidayRequests')
          .where('employeeId', isEqualTo: employeeId)
          .get();

      for (var doc in holidaysSnap.docs) {
        if (excludeHolidayId != null && doc.id == excludeHolidayId) continue;
        final data = doc.data();
        final status = data['status']?.toString().toLowerCase();
        if (status == 'rejected' || status == 'cancelled') continue;

        final hStartTimestamp = data['startDate'] as Timestamp?;
        final hEndTimestamp = data['endDate'] as Timestamp?;

        if (hStartTimestamp != null && hEndTimestamp != null) {
          final hStart = hStartTimestamp.toDate();
          final hEnd = hEndTimestamp.toDate();

          final holStart = DateTime(hStart.year, hStart.month, hStart.day);
          final holEnd = DateTime(hEnd.year, hEnd.month, hEnd.day, 23, 59, 59);

          if ((holStart.isBefore(checkEnd) ||
                  holStart.isAtSameMomentAs(checkEnd)) &&
              (holEnd.isAfter(checkStart) ||
                  holEnd.isAtSameMomentAs(checkStart))) {
            return 'You already have a holiday request on the selected dates.';
          }
        }
      }
      return null;
    } catch (e) {
      debugPrint('Error checking conflicts: $e');
      return null;
    }
  }

  String formatDate(DateTime date) {
    return "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}";
  }

  Future<void> checkConflictsRealTime({
    DateTime? startOverride,
    DateTime? endOverride,
    String? excludeHolidayId,
  }) async {
    final start = startOverride ?? _startDate.value;
    final end = endOverride ?? _endDate.value;

    if (start == null || end == null) {
      conflictMessage.value = '';
      return;
    }

    checkingConflicts.value = true;
    conflictMessage.value = '';

    String? tenantId = AppPreferences.getTenantId();
    String? employeeId = _auth.currentUser?.uid;

    if (tenantId != null && employeeId != null) {
      final msg = await _checkConflicts(
        start,
        end,
        employeeId,
        tenantId,
        excludeHolidayId: excludeHolidayId,
      );
      conflictMessage.value = msg ?? '';
    }

    checkingConflicts.value = false;
  }

  void calculateDuration() {
    if (_startDate.value != null && _endDate.value != null) {
      final diff = _endDate.value!.difference(_startDate.value!).inDays;
      final days = diff + 1;
      duration.value = "$days day${days > 1 ? 's' : ''}";
    } else {
      duration.value = "";
    }
  }

  Future<void> selectDate(BuildContext context, bool isStart) async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    
    final initial = isStart
        ? (_startDate.value ?? today)
        : (_endDate.value ?? _startDate.value ?? today);
        
    DateTime first;
    if (isStart) {
      first = initial.isBefore(today) ? initial : today;
    } else {
      final start = _startDate.value ?? today;
      first = initial.isBefore(start) ? initial : start;
    }

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: DateTime(2101),
      builder: (context, child) {
        final isDarkMode = Theme.of(context).brightness == Brightness.dark;
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: isDarkMode
                ? ColorScheme.dark(
                    primary: primaryTheme,
                    onPrimary: white,
                    onSurface: white,
                    surface: darkblack,
                  )
                : ColorScheme.light(
                    primary: primaryTheme,
                    onPrimary: white,
                    onSurface: black,
                  ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(foregroundColor: primaryTheme),
            ),
            dialogTheme: DialogThemeData(
              backgroundColor: isDarkMode ? darkblack : white,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      if (isStart) {
        _startDate.value = picked;
        startDateController.text = formatDate(picked);
        if (_endDate.value != null &&
            _endDate.value!.isBefore(_startDate.value!)) {
          _endDate.value = _startDate.value;
          endDateController.text = formatDate(_startDate.value!);
        }
      } else {
        _endDate.value = picked;
        endDateController.text = formatDate(picked);
        if (_startDate.value != null &&
            _startDate.value!.isAfter(_endDate.value!)) {
          _startDate.value = _endDate.value;
          startDateController.text = formatDate(_endDate.value!);
        }
      }
      calculateDuration();
      checkConflictsRealTime();
    }
  }

  Future<void> addHolidayRequest() async {
    if (_startDate.value == null ||
        _endDate.value == null ||
        reasonController.text.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Please fill all fields',
        type: SnackType.error,
      );
      return;
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final sDate = DateTime(
      _startDate.value!.year,
      _startDate.value!.month,
      _startDate.value!.day,
    );
    final eDate = DateTime(
      _endDate.value!.year,
      _endDate.value!.month,
      _endDate.value!.day,
    );

    if (sDate.isBefore(today)) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Cannot add holidays in the past',
        type: SnackType.error,
      );
      return;
    }

    if (eDate.isBefore(sDate)) {
      AppSnackbar().show(
        title: 'Error',
        message: 'End date cannot be before start date',
        type: SnackType.error,
      );
      return;
    }

    isLoading.value = true;
    try {
      String? tenantId = AppPreferences.getTenantId();
      String? employeeEmail = _auth.currentUser?.email;
      String? employeeId = _auth.currentUser?.uid;
      String? employeeName = AppPreferences.getDisplayName();

      if (tenantId == null || employeeId == null) {
        throw Exception("Session expired. Please login again.");
      }

      // Check Holiday Allowance
      final int requestedDays = int.tryParse(duration.value.split(' ')[0]) ?? 0;
      final userDoc = await _firestore
          .collection('users')
          .doc(employeeId)
          .get();
      final int allowance =
          (userDoc.data()?['holidayAllowance'] as num?)?.toInt() ?? 25;

      // Calculate used days directly from Firestore for reliability
      final holidaysSnap = await _firestore
          .collection('holidayRequests')
          .where('employeeId', isEqualTo: employeeId)
          .where('status', isEqualTo: 'approved')
          .get();

      int usedDays = 0;
      final int currentYear = DateTime.now().year;
      for (var doc in holidaysSnap.docs) {
        final data = doc.data();
        final start = (data['startDate'] as Timestamp?)?.toDate();
        if (start != null && start.year == currentYear) {
          usedDays += (data['totalDays'] as num?)?.toInt() ?? 0;
        }
      }

      final int remaining = allowance - usedDays;

      if (requestedDays > remaining) {
        AppSnackbar().show(
          title: 'Insufficient Allowance',
          message:
              'You only have $remaining days remaining. Requested: $requestedDays',
          type: SnackType.warning,
        );
        isLoading.value = false;
        return;
      }

      final conflictMsg = await _checkConflicts(
        _startDate.value!,
        _endDate.value!,
        employeeId,
        tenantId,
      );
      if (conflictMsg != null) {
        isLoading.value = false;
        return;
      }

      final newRequest = HolidayRequest(
        id: "", // Firestore will generate ID
        employeeName: employeeName ?? "Employee",
        employeeEmail: employeeEmail ?? "",
        employeeId: employeeId,
        startDate: _startDate.value!,
        endDate: _endDate.value!,
        duration: duration.value.split(' ')[0], // Get the number part
        note: reasonController.text,
        reviewedAt: AppPreferences.getRole() == 'owner' ? DateTime.now() : null,
        reviewedBy: AppPreferences.getRole() == 'owner'
            ? _auth.currentUser?.uid
            : null,
        requestedAt: DateTime.now(),
        status: AppPreferences.getRole() == 'owner' ? 'approved' : 'pending',
        tenantId: tenantId,
      );

      await _firestore
          .collection('holidayRequests')
          .add(newRequest.toFirestore());

      AppSnackbar().show(
        title: 'Success',
        message: 'Holiday request submitted successfully',
        type: SnackType.success,
      );

      clearForm();
      if (Get.context != null) {
        Navigator.of(Get.context!).pop();
      }
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to add holiday: $e',
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  int get usedHolidays {
    final now = DateTime.now();
    int days = 0;
    for (var h in holidayRequests) {
      if (h.startDate.year == now.year &&
          h.status.toLowerCase() == 'approved') {
        days += int.tryParse(h.duration) ?? 0;
      }
    }
    return days;
  }

  int get pendingHolidays {
    final now = DateTime.now();
    int days = 0;
    for (var h in holidayRequests) {
      if (h.startDate.year == now.year && h.status.toLowerCase() == 'pending') {
        days += int.tryParse(h.duration) ?? 0;
      }
    }
    return days;
  }

  int get remainingHolidays {
    return allowance.value - usedHolidays;
  }

  Future<void> updateHolidayRequest(
    String id,
    Map<String, dynamic> data,
  ) async {
    try {
      isLoading.value = true;

      if (data.containsKey('startDate') && data.containsKey('endDate')) {
        String? tenantId = AppPreferences.getTenantId();
        String? employeeId = _auth.currentUser?.uid;
        if (tenantId != null && employeeId != null) {
          final sDate = (data['startDate'] as Timestamp).toDate();
          final eDate = (data['endDate'] as Timestamp).toDate();
          final conflictMsg = await _checkConflicts(
            sDate,
            eDate,
            employeeId,
            tenantId,
            excludeHolidayId: id,
          );
          if (conflictMsg != null) {
            isLoading.value = false;
            return;
          }
        }
      }

      await _firestore.collection('holidayRequests').doc(id).update(data);
      AppSnackbar().show(
        title: 'Success',
        message: 'Holiday request updated',
        type: SnackType.success,
      );
      if (Get.context != null) {
        Navigator.of(Get.context!).pop();
      }
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to update: $e',
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> deleteHoliday(String id) async {
    try {
      await _firestore.collection('holidayRequests').doc(id).delete();
      AppSnackbar().show(
        title: 'Success',
        message: 'Holiday request deleted',
        type: SnackType.success,
      );

      if (Get.context != null) {
        Navigator.of(Get.context!).pop();
      }
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to delete: $e',
        type: SnackType.error,
      );
    }
  }
}
