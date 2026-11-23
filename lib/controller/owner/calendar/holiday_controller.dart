import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/model/holiday_request_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class HolidayController extends GetxController {
  var holidays = <HolidayRequest>[].obs;
  var filteredHolidays = <HolidayRequest>[].obs;
  var selectedFilter = 'All'.obs;

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final reasonController = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    listenToHolidays();
  }

  void listenToHolidays() {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return;

    _firestore
        .collection('holidayRequests')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen((snapshot) {
          holidays.value = snapshot.docs
              .map((doc) => HolidayRequest.fromFirestore(doc))
              .toList();
          filterHolidays();
        });
  }

  void filterHolidays() {
    if (selectedFilter.value == 'All') {
      filteredHolidays.value = holidays;
    } else {
      filteredHolidays.value = holidays
          .where(
            (h) => h.status.toLowerCase() == selectedFilter.value.toLowerCase(),
          )
          .toList();
    }
  }

  void setFilter(String filter) {
    selectedFilter.value = filter;
    filterHolidays();
  }

  Future<void> approveHoliday(String id) async {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return;
    try {
      await _firestore.collection('holidayRequests').doc(id).update({
        'status': 'approved',
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': _auth.currentUser?.uid,
      });

      // Get Business Name
      String businessName = "DayDone";
      try {
        final tenantDoc = await _firestore
            .collection('tenants')
            .doc(tenantId)
            .get();
        if (tenantDoc.exists) {
          businessName = tenantDoc.data()?['businessName'] ?? "DayDone";
        }
      } catch (_) {}

      // // 1. Push Notification
      // await NotificationService.sendPushNotification(
      //   employeeIds: [holiday.employeeId],
      //   title: "Holiday Approved",
      //   body:
      //       "Your leave request for ${holiday.startDate.day}/${holiday.startDate.month} has been approved.",
      //   jobId: "", // Not job related
      //   type: 'holiday_approved',
      //   tenantId: tenantId,
      //   businessName: businessName,
      // );

      // // 2. In-App Notification (Tenant Stream)
      // await _firestore.collection('notifications').doc(tenantId).update({
      //   'notifications': FieldValue.arrayUnion([
      //     {
      //       'id': DateTime.now().millisecondsSinceEpoch.toString(),
      //       'title': "Holiday Approved",
      //       'message':
      //           "${holiday.employeeName}'s holiday has been approved by the office.",
      //       'type': "holiday_approved",
      //       'createdAt': DateTime.now().millisecondsSinceEpoch,
      //       'isRead': false,
      //       'metadata': {'holidayId': id, 'employeeId': holiday.employeeId},
      //     },
      //   ]),
      // });

      AppSnackbar().show(
        title: 'Approved',
        message: 'Holiday request approved',
        position: SnackPosition.BOTTOM,
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to approve holiday: $e',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
    }
  }

  Future<void> rejectHoliday(String id, String reason) async {
    if (reason.trim().isEmpty) {
      AppSnackbar().show(
        title: 'Required',
        message: 'Please provide a reason for rejection',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
      return;
    }
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return;
    try {
      await _firestore.collection('holidayRequests').doc(id).update({
        'status': 'rejected',
        'reason': reason,
        'reviewedAt': FieldValue.serverTimestamp(),
        'reviewedBy': _auth.currentUser?.uid,
      });

      // Send Notification
      final holiday = holidays.firstWhere((h) => h.id == id);

      // Get Business Name
      String businessName = "DayDone";
      try {
        final tenantDoc = await _firestore
            .collection('tenants')
            .doc(tenantId)
            .get();
        if (tenantDoc.exists) {
          businessName = tenantDoc.data()?['businessName'] ?? "DayDone";
        }
      } catch (e) {
        debugPrint(e.toString());
      }

      // // 1. Push Notification
      // await NotificationService.sendPushNotification(
      //   employeeIds: [holiday.employeeId],
      //   title: "Holiday Rejected",
      //   body:
      //       "Your leave request for ${holiday.startDate.day}/${holiday.startDate.month} was declined. Reason: $reason",
      //   jobId: "",
      //   type: 'holiday_rejected',
      //   tenantId: tenantId,
      //   businessName: businessName,
      // );

      // 2. In-App Notification (Tenant Stream)
      // await _firestore.collection('notifications').doc(tenantId).update({
      //   'notifications': FieldValue.arrayUnion([
      //     {
      //       'id': DateTime.now().millisecondsSinceEpoch.toString(),
      //       'title': "Holiday Rejected",
      //       'message':
      //           "${holiday.employeeName}'s holiday request was declined.",
      //       'type': "holiday_rejected",
      //       'createdAt': DateTime.now().millisecondsSinceEpoch,
      //       'isRead': false,
      //       'metadata': {
      //         'holidayId': id,
      //         'employeeId': holiday.employeeId,
      //         'reason': reason,
      //       },
      //     },
      //   ]),
      // });

      AppSnackbar().show(
        title: 'Rejected',
        message: 'Holiday request rejected',
        position: SnackPosition.TOP,
        type: SnackType.error,
      );

      if (Get.context != null) {
        Navigator.of(Get.context!).pop();
      }
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to reject holiday: $e',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
    }
  }

  int get pendingCount =>
      holidays.where((h) => h.status.toLowerCase() == 'pending').length;
  int get approvedCount =>
      holidays.where((h) => h.status.toLowerCase() == 'approved').length;
  int get rejectedCount =>
      holidays.where((h) => h.status.toLowerCase() == 'rejected').length;
}
