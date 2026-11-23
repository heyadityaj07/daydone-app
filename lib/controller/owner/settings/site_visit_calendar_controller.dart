import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/controller/owner/settings/settings_controller.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:get/get.dart';

class SiteVisitSlotModel {
  final String id;
  final DateTime startTime;
  final DateTime endTime;
  final bool isAvailable;
  final String? bookedBy;

  SiteVisitSlotModel({
    required this.id,
    required this.startTime,
    required this.endTime,
    required this.isAvailable,
    this.bookedBy,
  });

  factory SiteVisitSlotModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    DateTime parseDate(dynamic value) {
      if (value is Timestamp) {
        return value.toDate();
      } else if (value is String) {
        return DateTime.tryParse(value) ?? DateTime.now();
      }
      return DateTime.now();
    }

    return SiteVisitSlotModel(
      id: doc.id,
      startTime: parseDate(data['startTime']),
      endTime: parseDate(data['endTime']),
      isAvailable: data['isAvailable'] ?? true,
      bookedBy: data['bookedBy'],
    );
  }
}

class SiteVisitCalendarController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Rx<DateTime> currentWeekStart = DateTime.now().obs;
  RxList<SiteVisitSlotModel> siteVisitSlots = <SiteVisitSlotModel>[].obs;
  RxList<Map<String, dynamic>> jobs = <Map<String, dynamic>>[].obs;

  RxBool isLoading = true.obs;
  RxBool isFeatureEnabled = false.obs;
  RxBool isTrial = true.obs;
  RxMap<String, dynamic> siteVisitReminderSettings = <String, dynamic>{
    'enabled': false,
    'notifyEmail': true,
    'notifySMS': false,
  }.obs;
  RxMap<String, dynamic> workingPattern = <String, dynamic>{}.obs;

  bool isTimeWithinWorkingHours(DateTime dateTime) {
    Map<String, dynamic> activePattern = workingPattern;
    
    if (activePattern.isEmpty) {
      try {
        // Fallback to SettingsController if our local copy is empty
        final settingsCtrl = Get.find<SettingsController>();
        if (settingsCtrl.workingPattern.isNotEmpty) {
          activePattern = settingsCtrl.workingPattern;
        }
      } catch (_) {}
    }
    
    if (activePattern.isEmpty) return true; // fallback if settings aren't loaded

    final dayNames = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday'
    ];
    final dayKey = dayNames[dateTime.weekday - 1];

    final pattern = activePattern[dayKey];
    if (pattern == null) return true;

    final bool enabled = pattern['enabled'] ?? false;
    if (!enabled) return false;

    final startStr = pattern['startTime'] as String? ?? '00:00';
    final endStr = pattern['endTime'] as String? ?? '23:59';

    final startParts = startStr.split(':').map(int.parse).toList();
    final endParts = endStr.split(':').map(int.parse).toList();

    final startMinutes = startParts[0] * 60 + startParts[1];
    final endMinutes = endParts[0] * 60 + endParts[1];

    final currentMinutes = dateTime.hour * 60 + dateTime.minute;

    return currentMinutes >= startMinutes && currentMinutes < endMinutes;
  }

  @override
  void onInit() {
    super.onInit();
    // Normalize to start of current week (Monday)
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    currentWeekStart.value = DateTime(
      startOfWeek.year,
      startOfWeek.month,
      startOfWeek.day,
    );

    fetchCalendarData();
  }

  Future<void> fetchCalendarData() async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return;

    isLoading.value = true;
    try {
      final start = currentWeekStart.value;
      final end = start.add(const Duration(days: 7));

      // 1. Fetch Tenant Settings
      final tenantDoc = await _firestore
          .collection('tenants')
          .doc(tenantId)
          .get();
      if (tenantDoc.exists) {
        final data = tenantDoc.data()!;
        isFeatureEnabled.value = data['siteVisitsEnabled'] ?? false;
        isTrial.value = data['planType'] == 'trial';
        if (data['siteVisitReminderSettings'] != null) {
          siteVisitReminderSettings.value =
              Map<String, dynamic>.from(data['siteVisitReminderSettings']);
        }
        if (data['workingPattern'] != null) {
          workingPattern.value = Map<String, dynamic>.from(data['workingPattern']);
        }
      }

      // 2. Fetch Slots
      final slotsSnap = await _firestore
          .collection('siteVisitSlots')
          .where('tenantId', isEqualTo: tenantId)
          .get();

      final allSlots = slotsSnap.docs
          .map((doc) => SiteVisitSlotModel.fromFirestore(doc))
          .toList();

      siteVisitSlots.value = allSlots
          .where(
            (s) =>
                s.startTime.isAfter(
                  start.subtract(const Duration(milliseconds: 1)),
                ) &&
                s.startTime.isBefore(end),
          )
          .toList();

      // 3. Fetch Jobs
      final jobsSnap = await _firestore
          .collection('jobs')
          .where('tenantId', isEqualTo: tenantId)
          .get();

      final allJobs = jobsSnap.docs.map((doc) {
        final data = doc.data();
        DateTime? scheduledAt;
        if (data['scheduledAt'] is Timestamp) {
          scheduledAt = (data['scheduledAt'] as Timestamp).toDate();
        } else if (data['scheduledAt'] is String) {
          scheduledAt = DateTime.tryParse(data['scheduledAt']);
        }

        final String reference = data['jobReference'] ?? '';
        final String title = data['title'] ?? 'Booked Job';

        return {
          'id': doc.id,
          'title': title,
          'jobReference': reference,
          'scheduledAt': scheduledAt,
        };
      }).toList();

      // 4. Fetch Site Visits (Conflicts)
      final visitsSnap = await _firestore
          .collection('siteVisits')
          .where('tenantId', isEqualTo: tenantId)
          .get();

      final allVisits = visitsSnap.docs.map((doc) {
        final data = doc.data();
        DateTime? scheduledAt;
        if (data['scheduledAt'] is Timestamp) {
          scheduledAt = (data['scheduledAt'] as Timestamp).toDate();
        } else if (data['scheduledAt'] is String) {
          scheduledAt = DateTime.tryParse(data['scheduledAt']);
        }

        return {
          'id': doc.id,
          'title': 'Booked Site Visit',
          'jobReference': '',
          'scheduledAt': scheduledAt,
        };
      }).toList();

      final allConflicts = [...allJobs, ...allVisits];

      jobs.value = allConflicts.where((j) {
        final scheduledAt = j['scheduledAt'] as DateTime?;
        if (scheduledAt == null) return false;
        return scheduledAt.isAfter(
              start.subtract(const Duration(milliseconds: 1)),
            ) &&
            scheduledAt.isBefore(end);
      }).toList();
    } catch (e) {
      debugPrint("Fetch calendar error: $e");
    } finally {
      isLoading.value = false;
    }
  }

  void navigateWeek(int direction) {
    currentWeekStart.value = currentWeekStart.value.add(
      Duration(days: direction * 7),
    );
    fetchCalendarData();
  }

  Future<void> toggleFeature() async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return;

    try {
      final newValue = !isFeatureEnabled.value;
      await _firestore.collection('tenants').doc(tenantId).update({
        'siteVisitsEnabled': newValue,
      });
      isFeatureEnabled.value = newValue;
      AppSnackbar().show(
        title: 'Success',
        message: 'Site visits ${newValue ? 'enabled' : 'disabled'}',
        position: SnackPosition.BOTTOM,
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to update settings',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
    }
  }

  Future<void> saveReminderSettings(Map<String, dynamic> newSettings) async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return;

    final previousSettings = Map<String, dynamic>.from(
      siteVisitReminderSettings,
    );
    siteVisitReminderSettings.value = newSettings;

    try {
      await _firestore.collection('tenants').doc(tenantId).update({
        'siteVisitReminderSettings': newSettings,
      });
    } catch (e) {
      siteVisitReminderSettings.value = previousSettings;
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to save settings',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
    }
  }

  Future<void> createSiteVisitSlot(DateTime start, DateTime end) async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return;

    if (!isTimeWithinWorkingHours(start)) {
      final dayNames = [
        'Monday',
        'Tuesday',
        'Wednesday',
        'Thursday',
        'Friday',
        'Saturday',
        'Sunday'
      ];
      final dayName = dayNames[start.weekday - 1];
      AppSnackbar().show(
        title: 'Outside Working Hours',
        message: 'Cannot create a site visit slot outside working hours for $dayName.',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
      return;
    }

    try {
      if (siteVisitSlots.any((s) => s.startTime.isAtSameMomentAs(start))) {
        AppSnackbar().show(
          title: 'Warning',
          message: 'This slot is already marked.',
          position: SnackPosition.BOTTOM,
          type: SnackType.warning,
        );
        return;
      }

      await _firestore.collection('siteVisitSlots').add({
        'tenantId': tenantId,
        'startTime': Timestamp.fromDate(start),
        'endTime': Timestamp.fromDate(end),
        'isAvailable': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'slotRef': '${start.millisecondsSinceEpoch}',
      });

      AppSnackbar().show(
        title: 'Success',
        message: 'Site visit slot created!',
        position: SnackPosition.BOTTOM,
        type: SnackType.success,
      );
      fetchCalendarData();
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to create slot',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
    }
  }

  Future<void> removeSiteVisitSlot(String docId) async {
    try {
      await _firestore.collection('siteVisitSlots').doc(docId).delete();
      AppSnackbar().show(
        title: 'Success',
        message: 'Site visit slot removed',
        position: SnackPosition.BOTTOM,
        type: SnackType.success,
      );
      fetchCalendarData();
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to remove slot',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
    }
  }
}
