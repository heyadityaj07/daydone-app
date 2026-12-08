import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../configure/custom_snackbar.dart';
import '../../../model/customer_model.dart';
import '../../../model/enquiry_model.dart';
import '../../../model/maintenance_programme_model.dart';
import '../../../offlinedata/sharepreferencedata.dart';

class CustomerMaintenanceController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const int reminderNameMaxLength = 120;
  static const int customMessageMaxLength = 5000;

  Customer? customer;
  EnquiryModel? enquiry;

  RxList<MaintenanceProgrammeModel> programmes =
      <MaintenanceProgrammeModel>[].obs;
  RxList<Map<String, dynamic>> templates = <Map<String, dynamic>>[].obs;
  RxBool isLoading = true.obs;
  RxBool isSaving = false.obs;
  final RxSet<String> expandedProgrammeIds = <String>{}.obs;
  final RxMap<String, List<Map<String, dynamic>>> programmeReminders =
      <String, List<Map<String, dynamic>>>{}.obs;
  final RxBool isLoadingHistory = false.obs;
  StreamSubscription<QuerySnapshot>? _programmeSubscription;

  String _programmeIdentity(MaintenanceProgrammeModel programme) {
    String dateKey(DateTime? date) =>
        date == null ? '' : DateFormat('yyyy-MM-dd').format(date);

    return [
      programme.customerId.trim(),
      programme.name.trim().toLowerCase(),
      dateKey(programme.dueDate),
      programme.repeatUnit,
      programme.repeatInterval,
      dateKey(programme.endDate),
    ].join('|');
  }

  List<MaintenanceProgrammeModel> _sortAndDeduplicateProgrammes(
    Iterable<MaintenanceProgrammeModel> source,
  ) {
    // Preserve Firestore natural query order, deduplicating by document ID
    final byId = <String, MaintenanceProgrammeModel>{};
    for (final programme in source) {
      if (!byId.containsKey(programme.id)) {
        byId[programme.id] = programme;
      }
    }
    return byId.values.toList();
  }

  String _fallbackDocumentId(String identity) =>
      base64Url.encode(utf8.encode(identity)).replaceAll('=', '');

  Future<bool> _programmeAlreadyExists(
    MaintenanceProgrammeModel candidate,
  ) async {
    final identity = _programmeIdentity(candidate);
    if (programmes.any(
      (programme) => _programmeIdentity(programme) == identity,
    )) {
      return true;
    }

    final snap = await _firestore
        .collection('maintenanceConfigurations')
        .where('customerId', isEqualTo: customer!.id)
        .get();
    return snap.docs.any(
      (doc) =>
          _programmeIdentity(MaintenanceProgrammeModel.fromFirestore(doc)) ==
          identity,
    );
  }

  String? _programmeValidationError({
    required String reminderName,
    required String messageSource,
    String? templateId,
    String? customMessage,
    required DateTime startDate,
    required String repeatPreset,
    required int customValue,
    required String endCondition,
    DateTime? endDate,
    required int leadTimeValue,
    required bool emailEnabled,
    required bool smsEnabled,
  }) {
    final name = reminderName.trim();
    if (name.isEmpty) return 'Please enter a reminder name.';
    if (name.length > reminderNameMaxLength) {
      return 'Keep the reminder name under $reminderNameMaxLength characters.';
    }
    if (messageSource == 'custom') {
      final message = customMessage?.trim() ?? '';
      if (message.isEmpty) return 'Please enter a custom message.';
      if (message.length > customMessageMaxLength) {
        return 'Keep the custom message under $customMessageMaxLength characters.';
      }
    } else if ((templateId ?? '').trim().isEmpty) {
      return 'Please select a saved reminder message.';
    }
    if (repeatPreset == 'custom' && customValue < 1) {
      return 'Custom repeat interval must be at least 1.';
    }
    if (leadTimeValue < 1) return 'Reminder lead time must be at least 1.';
    if (endCondition == 'date' && endDate == null) {
      return 'Please choose an end date.';
    }
    if (endCondition == 'date' && endDate!.isBefore(startDate)) {
      return 'End date must be on or after the first service date.';
    }
    if (!emailEnabled && !smsEnabled) {
      return 'Enable at least Email or SMS.';
    }
    return null;
  }

  void toggleExpand(String id) {
    if (expandedProgrammeIds.contains(id)) {
      expandedProgrammeIds.remove(id);
    } else {
      expandedProgrammeIds.add(id);
    }
  }

  bool isExpanded(String id) => expandedProgrammeIds.contains(id);

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map) {
      customer = args['customer'] as Customer?;
      enquiry = args['enquiry'] as EnquiryModel?;
    } else if (args is Customer) {
      customer = args;
    }

    if (customer != null) {
      fetchProgrammes();
      fetchTemplates();
      _setupRealtimeListener();
    } else {
      isLoading.value = false;
    }
  }

  void _setupRealtimeListener() {
    if (customer == null) return;
    _programmeSubscription?.cancel();
    try {
      _programmeSubscription = _firestore
          .collection('maintenanceConfigurations')
          .where('customerId', isEqualTo: customer!.id)
          .snapshots()
          .listen(
            (snap) {
              final list = snap.docs
                  .map(MaintenanceProgrammeModel.fromFirestore)
                  .toList();
              programmes.assignAll(_sortAndDeduplicateProgrammes(list));
              for (final prog in list) {
                fetchRemindersForProgramme(prog.id, silent: true);
              }
            },
            onError: (e) {
              debugPrint('Error in maintenanceConfigurations stream: $e');
            },
          );
    } catch (e) {
      debugPrint('Error attaching maintenanceConfigurations listener: $e');
    }
  }

  @override
  void onClose() {
    _programmeSubscription?.cancel();
    super.onClose();
  }

  Future<void> fetchTemplates() async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    try {
      final snap = await _firestore
          .collection('reminderTemplates')
          .where('tenantId', isEqualTo: tenantId)
          .get();

      final list = snap.docs.map((doc) {
        final data = doc.data();
        return {
          'id': doc.id,
          'name': (data['name'] ?? '').toString().trim(),
          'message': (data['message'] ?? '').toString().trim(),
        };
      }).toList();

      templates.assignAll(list);
    } catch (e) {
      debugPrint('Error fetching reminder templates: $e');
    }
  }

  Future<void> fetchProgrammes({bool showLoading = true}) async {
    if (customer == null) return;
    if (showLoading) isLoading.value = true;

    final tenantId = AppPreferences.getTenantId();
    try {
      final List<MaintenanceProgrammeModel> list = [];
      final Set<String> seenIds = {};

      // 1. Fetch from maintenanceConfigurations (Web primary collection)
      try {
        final snap = await _firestore
            .collection('maintenanceConfigurations')
            .where('customerId', isEqualTo: customer!.id)
            .get();

        for (var doc in snap.docs) {
          if (!seenIds.contains(doc.id)) {
            seenIds.add(doc.id);
            list.add(MaintenanceProgrammeModel.fromFirestore(doc));
          }
        }
      } catch (e) {
        debugPrint('Error fetching maintenanceConfigurations: $e');
      }

      // 2. Fallback only if maintenanceConfigurations is completely empty
      if (list.isEmpty) {
        try {
          final snap = await _firestore
              .collection('customerMaintenanceConfigurations')
              .where('customerId', isEqualTo: customer!.id)
              .get();

          for (var doc in snap.docs) {
            if (!seenIds.contains(doc.id)) {
              seenIds.add(doc.id);
              list.add(MaintenanceProgrammeModel.fromFirestore(doc));
            }
          }
        } catch (e) {
          debugPrint('Error fetching customerMaintenanceConfigurations: $e');
        }
      }

      // If empty, also check legacy maintenanceReminders
      if (list.isEmpty && tenantId != null && tenantId.isNotEmpty) {
        try {
          final legacySnap = await _firestore
              .collection('maintenanceReminders')
              .where('customerId', isEqualTo: customer!.id)
              .get();

          for (var doc in legacySnap.docs) {
            final data = doc.data();
            list.add(
              MaintenanceProgrammeModel(
                id: doc.id,
                tenantId: tenantId,
                customerId: customer!.id,
                customerName: customer!.name,
                name: data['reminderName'] ?? data['name'] ?? 'Annual Service',
                intervalMonths: (data['intervalMonths'] ?? 12).toInt(),
                dueDate: data['dueDate'] is Timestamp
                    ? (data['dueDate'] as Timestamp).toDate()
                    : null,
                notes: data['notes'] ?? '',
                enabled: data['status'] != 'archived',
              ),
            );
          }
        } catch (_) {}
      }

      programmes.assignAll(_sortAndDeduplicateProgrammes(list));
      for (final prog in list) {
        fetchRemindersForProgramme(prog.id, silent: true);
      }
    } catch (e) {
      debugPrint('Error fetching maintenance programmes: $e');
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to load maintenance programmes: $e',
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> createProgramme({
    required String reminderName,
    required String messageSource, // 'template' or 'custom'
    String? templateId,
    String? customMessage,
    required DateTime startDate,
    required String
    repeatPreset, // 'months-3', 'months-6', 'months-12', 'years-2', 'custom'
    int customValue = 1,
    String customUnit = 'months',
    required String endCondition, // 'never' or 'date'
    DateTime? endDate,
    required int leadTimeValue,
    required String leadTimeUnit, // 'weeks' or 'days'
    required bool emailEnabled,
    required bool smsEnabled,
  }) async {
    if (isSaving.value) return false;

    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty || customer == null) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Missing customer or session information.',
        type: SnackType.error,
      );
      return false;
    }

    final validationError = _programmeValidationError(
      reminderName: reminderName,
      messageSource: messageSource,
      templateId: templateId,
      customMessage: customMessage,
      startDate: startDate,
      repeatPreset: repeatPreset,
      customValue: customValue,
      endCondition: endCondition,
      endDate: endDate,
      leadTimeValue: leadTimeValue,
      emailEnabled: emailEnabled,
      smsEnabled: smsEnabled,
    );
    if (validationError != null) {
      AppSnackbar().show(
        title: 'Check maintenance programme',
        message: validationError,
        type: SnackType.error,
      );
      return false;
    }

    isSaving.value = true;
    try {
      final dateStr = DateFormat('yyyy-MM-dd').format(startDate);
      final endDateStr = endDate != null
          ? DateFormat('yyyy-MM-dd').format(endDate)
          : null;
      int intervalMonths = 3;
      if (repeatPreset == 'months-3') {
        intervalMonths = 3;
      } else if (repeatPreset == 'months-6') {
        intervalMonths = 6;
      } else if (repeatPreset == 'months-12') {
        intervalMonths = 12;
      } else if (repeatPreset == 'years-2') {
        intervalMonths = 24;
      } else if (repeatPreset == 'custom') {
        if (customUnit == 'years') {
          intervalMonths = customValue * 12;
        } else if (customUnit == 'weeks') {
          intervalMonths = (customValue / 4).round().clamp(1, 120);
        } else if (customUnit == 'days') {
          intervalMonths = (customValue / 30).round().clamp(1, 120);
        } else {
          intervalMonths = customValue;
        }
      }

      Map<String, dynamic> recurrence;
      if (repeatPreset == 'custom') {
        recurrence = {
          'frequency': 'custom',
          'interval': customValue,
          'startDate': dateStr,
          'endDate': endCondition == 'date' ? endDateStr : null,
          'customInterval': {'value': customValue, 'unit': customUnit},
        };
      } else {
        final parts = repeatPreset.split('-');
        recurrence = {
          'frequency': parts.isNotEmpty ? parts[0] : 'months',
          'interval': parts.length > 1 ? (int.tryParse(parts[1]) ?? 3) : 3,
          'startDate': dateStr,
          'endDate': endCondition == 'date' ? endDateStr : null,
          'customInterval': null,
        };
      }

      final isCustom = messageSource == 'custom';
      final payload = {
        'tenantId': tenantId,
        'customerId': customer!.id,
        'reminderName': reminderName.trim(),
        'messageSource': isCustom ? 'custom' : 'template',
        'templateId': isCustom ? null : (templateId ?? ''),
        'customMessage': isCustom ? (customMessage?.trim() ?? '') : null,
        'enabled': true,
        'recurrence': recurrence,
        'repeatPreset': repeatPreset,
        'leadTime': {'value': leadTimeValue, 'unit': leadTimeUnit},
        'channels': {'email': emailEnabled, 'sms': smsEnabled},
      };

      final programmeNotes = isCustom ? (customMessage?.trim() ?? '') : '';
      final candidate = MaintenanceProgrammeModel(
        id: '',
        tenantId: tenantId,
        customerId: customer!.id,
        customerName: customer!.name,
        name: reminderName.trim(),
        intervalMonths: intervalMonths,
        dueDate: startDate,
        notes: programmeNotes,
        rawData: {
          ...payload,
          'dueDate': Timestamp.fromDate(startDate),
          'intervalMonths': intervalMonths,
          'notes': programmeNotes,
        },
      );
      final duplicateIdentity = _programmeIdentity(candidate);
      if (await _programmeAlreadyExists(candidate)) {
        AppSnackbar().show(
          title: 'Programme already exists',
          message: 'A matching maintenance programme already exists.',
          type: SnackType.warning,
        );
        return false;
      }

      bool savedViaCallable = false;
      String newDocId = '';

      // Only use the direct-write fallback when the callable is not deployed.
      // Retrying after a timeout or transport error can duplicate a successful
      // server write whose response was lost.
      try {
        final callable = FirebaseFunctions.instance.httpsCallable(
          'saveMaintenanceConfiguration',
        );
        final result = await callable.call(payload);
        if (result.data != null &&
            result.data is Map &&
            result.data['configurationId'] != null) {
          newDocId = result.data['configurationId'].toString();
          savedViaCallable = true;
        } else {
          throw StateError(
            'saveMaintenanceConfiguration returned no configurationId.',
          );
        }
      } on FirebaseFunctionsException catch (callError) {
        if (callError.code != 'not-found' &&
            callError.code != 'unimplemented') {
          rethrow;
        }
        debugPrint(
          'saveMaintenanceConfiguration callable is unavailable; using direct Firestore save.',
        );
      }

      if (!savedViaCallable) {
        final identity = duplicateIdentity;
        final ref = _firestore
            .collection('maintenanceConfigurations')
            .doc(_fallbackDocumentId(identity));
        final fullDoc = {
          ...payload,
          'name': reminderName.trim(),
          'programmeName': reminderName.trim(),
          'customerName': customer!.name,
          'customerEmail': customer!.email,
          'customerPhone': customer!.phone,
          'customerAddress': customer!.location,
          'dueDate': Timestamp.fromDate(startDate),
          'intervalMonths': intervalMonths,
          'advanceNoticeDays': leadTimeUnit == 'weeks'
              ? leadTimeValue * 7
              : leadTimeValue,
          'notes': isCustom ? (customMessage ?? '') : '',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        };
        newDocId = ref.id;
        await _firestore.runTransaction((transaction) async {
          final existing = await transaction.get(ref);
          if (existing.exists) {
            throw StateError(
              'A matching maintenance programme already exists.',
            );
          }
          transaction.set(ref, fullDoc);
        });
      }

      // Add to local observable list
      final createdProgramme = MaintenanceProgrammeModel(
        id: newDocId,
        tenantId: tenantId,
        customerId: customer!.id,
        customerName: customer!.name,
        customerEmail: customer!.email,
        customerPhone: customer!.phone,
        customerAddress: customer!.location,
        name: reminderName.trim(),
        intervalMonths: intervalMonths,
        dueDate: startDate,
        advanceNoticeDays: leadTimeUnit == 'weeks'
            ? leadTimeValue * 7
            : leadTimeValue,
        notes: programmeNotes,
        enabled: true,
        createdAt: DateTime.now(),
        rawData: {
          ...payload,
          'dueDate': startDate.toIso8601String(),
          'intervalMonths': intervalMonths,
          'notes': programmeNotes,
          'createdAt': DateTime.now().toIso8601String(),
        },
      );
      programmes.assignAll(
        _sortAndDeduplicateProgrammes([...programmes, createdProgramme]),
      );

      AppSnackbar().show(
        title: 'Success',
        message: 'Maintenance programme created successfully!',
        type: SnackType.success,
      );
      return true;
    } catch (e) {
      debugPrint('Error creating maintenance programme: $e');
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to create programme: $e',
        type: SnackType.error,
      );
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  Future<bool> updateProgramme({
    required String id,
    required String reminderName,
    required String messageSource,
    String? templateId,
    String? customMessage,
    required DateTime startDate,
    required String repeatPreset,
    int customValue = 1,
    String customUnit = 'months',
    required String endCondition,
    DateTime? endDate,
    required int leadTimeValue,
    required String leadTimeUnit,
    required bool emailEnabled,
    required bool smsEnabled,
  }) async {
    final validationError = _programmeValidationError(
      reminderName: reminderName,
      messageSource: messageSource,
      templateId: templateId,
      customMessage: customMessage,
      startDate: startDate,
      repeatPreset: repeatPreset,
      customValue: customValue,
      endCondition: endCondition,
      endDate: endDate,
      leadTimeValue: leadTimeValue,
      emailEnabled: emailEnabled,
      smsEnabled: smsEnabled,
    );
    if (validationError != null) {
      AppSnackbar().show(
        title: 'Check maintenance programme',
        message: validationError,
        type: SnackType.error,
      );
      return false;
    }

    isSaving.value = true;
    try {
      int intervalMonths = 3;
      if (repeatPreset == 'months-3') {
        intervalMonths = 3;
      } else if (repeatPreset == 'months-6') {
        intervalMonths = 6;
      } else if (repeatPreset == 'months-12') {
        intervalMonths = 12;
      } else if (repeatPreset == 'years-2') {
        intervalMonths = 24;
      } else if (repeatPreset == 'custom') {
        if (customUnit == 'years') {
          intervalMonths = customValue * 12;
        } else if (customUnit == 'weeks') {
          intervalMonths = (customValue / 4).round().clamp(1, 120);
        } else if (customUnit == 'days') {
          intervalMonths = (customValue / 30).round().clamp(1, 120);
        } else {
          intervalMonths = customValue;
        }
      }

      final dateStr = DateFormat('yyyy-MM-dd').format(startDate);
      final endDateStr = endDate != null
          ? DateFormat('yyyy-MM-dd').format(endDate)
          : null;

      Map<String, dynamic> recurrence;
      if (repeatPreset == 'custom') {
        recurrence = {
          'frequency': 'custom',
          'interval': customValue,
          'startDate': dateStr,
          'endDate': endCondition == 'date' ? endDateStr : null,
          'customInterval': {'value': customValue, 'unit': customUnit},
        };
      } else {
        final parts = repeatPreset.split('-');
        recurrence = {
          'frequency': parts.isNotEmpty ? parts[0] : 'months',
          'interval': parts.length > 1 ? (int.tryParse(parts[1]) ?? 3) : 3,
          'startDate': dateStr,
          'endDate': endCondition == 'date' ? endDateStr : null,
          'customInterval': null,
        };
      }

      final isCustom = messageSource == 'custom';
      final tenantId = AppPreferences.getTenantId() ?? '';
      final payload = {
        'configurationId': id,
        'tenantId': tenantId,
        'customerId': customer!.id,
        'reminderName': reminderName.trim(),
        'messageSource': isCustom ? 'custom' : 'template',
        'templateId': isCustom ? null : (templateId ?? ''),
        'customMessage': isCustom ? (customMessage?.trim() ?? '') : null,
        'enabled': true,
        'recurrence': recurrence,
        'repeatPreset': repeatPreset,
        'leadTime': {'value': leadTimeValue, 'unit': leadTimeUnit},
        'channels': {'email': emailEnabled, 'sms': smsEnabled},
      };

      // Call backend callable first so materialised reminders are regenerated on Web & Backend
      try {
        final callable = FirebaseFunctions.instance.httpsCallable(
          'saveMaintenanceConfiguration',
        );
        await callable.call(payload);
      } catch (callError) {
        debugPrint(
          'saveMaintenanceConfiguration update callable info: $callError',
        );
      }

      final updateData = {
        'reminderName': reminderName.trim(),
        'name': reminderName.trim(),
        'programmeName': reminderName.trim(),
        'messageSource': isCustom ? 'custom' : 'template',
        'templateId': isCustom ? null : (templateId ?? ''),
        'customMessage': isCustom ? (customMessage?.trim() ?? '') : null,
        'notes': isCustom ? (customMessage?.trim() ?? '') : '',
        'dueDate': Timestamp.fromDate(startDate),
        'intervalMonths': intervalMonths,
        'recurrence': recurrence,
        'repeatPreset': repeatPreset,
        'leadTime': {'value': leadTimeValue, 'unit': leadTimeUnit},
        'advanceNoticeDays': leadTimeUnit == 'weeks'
            ? leadTimeValue * 7
            : leadTimeValue,
        'channels': {'email': emailEnabled, 'sms': smsEnabled},
        'updatedAt': FieldValue.serverTimestamp(),
      };

      try {
        await _firestore
            .collection('maintenanceConfigurations')
            .doc(id)
            .set(updateData, SetOptions(merge: true));
      } catch (e) {
        debugPrint('Error updating maintenanceConfigurations: $e');
      }
      try {
        await _firestore
            .collection('customerMaintenanceConfigurations')
            .doc(id)
            .set(updateData, SetOptions(merge: true));
      } catch (e) {
        debugPrint('Error updating customerMaintenanceConfigurations: $e');
      }

      final index = programmes.indexWhere((p) => p.id == id);
      if (index != -1) {
        final old = programmes[index];
        final newRaw = Map<String, dynamic>.from(old.rawData)
          ..addAll(updateData);
        programmes[index] = old.copyWith(
          name: reminderName.trim(),
          intervalMonths: intervalMonths,
          dueDate: startDate,
          advanceNoticeDays: leadTimeUnit == 'weeks'
              ? leadTimeValue * 7
              : leadTimeValue,
          notes: isCustom ? (customMessage ?? '') : '',
          rawData: newRaw,
        );
      }

      AppSnackbar().show(
        title: 'Success',
        message: 'Maintenance programme updated successfully!',
        type: SnackType.success,
      );
      return true;
    } catch (e) {
      debugPrint('Error updating programme: $e');
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to update programme: $e',
        type: SnackType.error,
      );
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  DateTime _addInterval(DateTime base, String unit, int interval, int steps) {
    if (unit == 'days' || unit == 'day') {
      return DateTime(base.year, base.month, base.day + (steps * interval));
    } else if (unit == 'weeks' || unit == 'week') {
      return DateTime(base.year, base.month, base.day + (steps * interval * 7));
    } else if (unit == 'years' || unit == 'year') {
      int year = base.year + (steps * interval);
      int month = base.month;
      final day = base.day;
      final daysInMonth = DateTime(year, month + 1, 0).day;
      return DateTime(year, month, day > daysInMonth ? daysInMonth : day);
    } else {
      // months
      int year = base.year;
      int month = base.month + (steps * interval);
      year += (month - 1) ~/ 12;
      month = ((month - 1) % 12) + 1;
      final day = base.day;
      final daysInMonth = DateTime(year, month + 1, 0).day;
      return DateTime(year, month, day > daysInMonth ? daysInMonth : day);
    }
  }

  List<DateTime> _materializedCycleDates(MaintenanceProgrammeModel programme) {
    final rawCycles = programme.rawData['cycles'];
    if (rawCycles is! List) return [];

    DateTime? parseDate(dynamic value) {
      if (value is Timestamp) return value.toDate();
      if (value is DateTime) return value;
      if (value is String) return DateTime.tryParse(value);
      return null;
    }

    final dates = <DateTime>[];
    for (final cycle in rawCycles) {
      if (cycle is! Map) continue;
      final date = parseDate(
        cycle['serviceDate'] ??
            cycle['date'] ??
            cycle['dueDate'] ??
            cycle['scheduledDate'],
      );
      if (date != null) dates.add(date);
    }
    dates.sort((a, b) => a.compareTo(b));
    return dates;
  }

  List<DateTime> getUpcomingOccurrences(
    MaintenanceProgrammeModel programme, {
    int count = 3,
  }) {
    if (count <= 0) return [];

    final startDate = programme.dueDate ?? DateTime.now();
    final unit = programme.repeatUnit;
    final interval = programme.repeatInterval > 0
        ? programme.repeatInterval
        : 1;
    final endDate = programme.endDate;
    final materializedDates = _materializedCycleDates(programme);

    if (materializedDates.isNotEmpty) {
      final today = DateTime.now();
      final startDay = DateTime(today.year, today.month, today.day);
      final endDay = endDate == null
          ? null
          : DateTime(endDate.year, endDate.month, endDate.day);
      final uniqueDates = <String, DateTime>{};
      for (final date in materializedDates) {
        final day = DateTime(date.year, date.month, date.day);
        if (day.isBefore(startDay) || (endDay != null && day.isAfter(endDay))) {
          continue;
        }
        final dateKey =
            '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
        uniqueDates.putIfAbsent(dateKey, () => day);
      }
      final dates = uniqueDates.values.toList()..sort((a, b) => a.compareTo(b));
      return dates.take(count).toList();
    }

    final List<DateTime> list = [];
    for (int i = 0; i < count; i++) {
      final nextDate = _addInterval(startDate, unit, interval, i);

      if (endDate != null) {
        final nextDay = DateTime(nextDate.year, nextDate.month, nextDate.day);
        final endDay = DateTime(endDate.year, endDate.month, endDate.day);
        if (nextDay.isAfter(endDay)) break;
      }

      list.add(nextDate);
    }
    return list;
  }

  /// Returns past occurrences before [dueDate], going back up to [count] steps.
  List<DateTime> getPastOccurrences(
    MaintenanceProgrammeModel programme, {
    int count = 12,
  }) {
    final startDate = programme.dueDate;
    if (startDate == null) return [];
    final unit = programme.repeatUnit;
    final interval = programme.repeatInterval > 0
        ? programme.repeatInterval
        : 1;
    final createdAt = programme.createdAt;

    final List<DateTime> list = [];
    for (int i = 1; i <= count; i++) {
      final pastDate = _addInterval(startDate, unit, interval, -i);
      // Stop if we've gone before the programme was created
      if (createdAt != null) {
        final pastDay = DateTime(pastDate.year, pastDate.month, pastDate.day);
        final createdDay = DateTime(
          createdAt.year,
          createdAt.month,
          createdAt.day,
        );
        if (pastDay.isBefore(createdDay)) break;
      }
      list.add(pastDate);
    }
    return list;
  }

  Future<List<Map<String, dynamic>>> fetchRemindersForProgramme(
    String programmeId, {
    bool silent = false,
  }) async {
    if (!silent) isLoadingHistory.value = true;
    try {
      final snap = await _firestore
          .collection('maintenanceReminders')
          .where('configurationId', isEqualTo: programmeId)
          .get();

      final List<Map<String, dynamic>> list = [];
      for (var doc in snap.docs) {
        final data = doc.data();
        data['id'] = doc.id;
        list.add(data);
      }

      // Sort by sendAt or dueDate ascending
      list.sort((a, b) {
        DateTime? parse(dynamic v) {
          if (v is Timestamp) return v.toDate();
          if (v is String) return DateTime.tryParse(v);
          return null;
        }

        final da = parse(a['dueDate']) ?? parse(a['sendAt']) ?? DateTime(2099);
        final db = parse(b['dueDate']) ?? parse(b['sendAt']) ?? DateTime(2099);
        return da.compareTo(db);
      });

      programmeReminders[programmeId] = list;
      programmeReminders.refresh();
      return list;
    } catch (e) {
      debugPrint('Error fetching maintenanceReminders: $e');
      return [];
    } finally {
      if (!silent) isLoadingHistory.value = false;
    }
  }

  String? getOccurrenceDateStr(Map<String, dynamic> occ) {
    final due = occ['dueDate'];
    if (due is String && due.isNotEmpty) {
      if (due.length >= 10) return due.substring(0, 10);
      return due;
    }
    if (due is Timestamp) {
      return DateFormat('yyyy-MM-dd').format(due.toDate());
    }
    if (due is DateTime) {
      return DateFormat('yyyy-MM-dd').format(due);
    }
    final sendAt = occ['sendAt'];
    if (sendAt is Timestamp) {
      return DateFormat('yyyy-MM-dd').format(sendAt.toDate());
    }
    return null;
  }

  Map<String, dynamic>? getNextPendingService(
    MaintenanceProgrammeModel programme,
  ) {
    final reminders = programmeReminders[programme.id];
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

    if (reminders != null && reminders.isNotEmpty) {
      final upcoming = reminders.where((occ) {
        final status = (occ['lifecycleStatus'] ?? occ['status'] ?? 'pending')
            .toString()
            .toLowerCase();
        final dueDateStr = getOccurrenceDateStr(occ);
        if (dueDateStr == null) return false;
        if (status != 'pending' || programme.isServiceSkipped(dueDateStr)) {
          return false;
        }
        return dueDateStr.compareTo(todayStr) >= 0;
      }).toList();

      upcoming.sort((a, b) {
        final da = getOccurrenceDateStr(a) ?? '';
        final db = getOccurrenceDateStr(b) ?? '';
        return da.compareTo(db);
      });

      if (upcoming.isNotEmpty) {
        return upcoming.first;
      }
    }
    return null;
  }

  String getNextServiceText(MaintenanceProgrammeModel programme) {
    if (!programme.enabled) {
      return 'No upcoming services for this programme.';
    }

    final nextOcc = getNextPendingService(programme);
    if (nextOcc != null) {
      final dateStr = getOccurrenceDateStr(nextOcc);
      if (dateStr != null) {
        final parsed = DateTime.tryParse(dateStr);
        if (parsed != null) {
          return DateFormat('d MMM yyyy').format(parsed);
        }
      }
    }

    // Dynamic fallback if reminders are not materialized in Firestore yet
    final upcomingDates = getUpcomingOccurrences(programme, count: 12);
    final nextNonSkipped = upcomingDates.firstWhereOrNull(
      (d) => !programme.isServiceSkipped(DateFormat('yyyy-MM-dd').format(d)),
    );
    if (nextNonSkipped != null) {
      return DateFormat('d MMM yyyy').format(nextNonSkipped);
    }

    if (programme.dueDate != null) {
      return DateFormat('d MMM yyyy').format(programme.dueDate!);
    }
    return 'No upcoming services for this programme.';
  }

  String getTemplateLabel(MaintenanceProgrammeModel programme) {
    final messageSource =
        programme.rawData['messageSource']?.toString().trim() ?? '';
    if (messageSource == 'custom') {
      return 'Custom message';
    }
    final templateId = programme.rawData['templateId']?.toString().trim() ?? '';
    if (templateId.isNotEmpty) {
      final t = templates.firstWhereOrNull((tpl) => tpl['id'] == templateId);
      if (t != null && (t['name'] ?? '').isNotEmpty) {
        return t['name']!;
      }
    }
    if (messageSource == 'template' || messageSource.isEmpty) {
      return 'Saved message';
    }
    return messageSource;
  }

  List<Map<String, dynamic>> getUpcomingServicesList(
    MaintenanceProgrammeModel programme, {
    int count = 3,
  }) {
    final reminders = programmeReminders[programme.id];
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());

    if (reminders != null && reminders.isNotEmpty) {
      final upcoming = reminders.where((occ) {
        final status = (occ['lifecycleStatus'] ?? occ['status'] ?? 'pending')
            .toString()
            .toLowerCase();
        if (status != 'pending' && status != 'skipped') return false;
        final dueDateStr = getOccurrenceDateStr(occ);
        if (dueDateStr == null) return false;
        return dueDateStr.compareTo(todayStr) >= 0;
      }).toList();

      upcoming.sort((a, b) {
        final da = getOccurrenceDateStr(a) ?? '';
        final db = getOccurrenceDateStr(b) ?? '';
        return da.compareTo(db);
      });

      if (upcoming.isNotEmpty) {
        return upcoming.take(count).toList();
      }
    }

    // Fallback using dynamically computed occurrences
    final dates = getUpcomingOccurrences(programme, count: count);
    return dates.map((date) {
      final dateStr = DateFormat('yyyy-MM-dd').format(date);
      final isSkipped = programme.isServiceSkipped(dateStr);
      return {
        'dueDate': dateStr,
        'lifecycleStatus': isSkipped ? 'skipped' : 'pending',
      };
    }).toList();
  }

  /// Returns all occurrences (past + upcoming) sorted chronologically for history display.
  List<DateTime> getAllOccurrencesForHistory(
    MaintenanceProgrammeModel programme, {
    int maxPastCycles = 5,
    int maxFutureCycles = 10,
  }) {
    final materializedDates = _materializedCycleDates(programme);
    if (materializedDates.isNotEmpty) return materializedDates;

    // 2. Otherwise compute dynamically
    final past = getPastOccurrences(programme, count: maxPastCycles);
    final future = getUpcomingOccurrences(programme, count: maxFutureCycles);
    final all = [...past.reversed, ...future];
    all.sort((a, b) => a.compareTo(b));
    return all;
  }

  Map<String, dynamic>? getExecutionHistory(
    MaintenanceProgrammeModel programme, {
    String? dateStr,
    DateTime? serviceDate,
    DateTime? sendDate,
    int? cycleIndex,
  }) {
    final raw = programme.rawData;
    final List<String> matchDateKeys = [];
    if (dateStr != null && dateStr.isNotEmpty) {
      matchDateKeys.add(dateStr);
    }
    if (serviceDate != null) {
      matchDateKeys.add(DateFormat('yyyy-MM-dd').format(serviceDate));
    }
    if (sendDate != null) {
      matchDateKeys.add(DateFormat('yyyy-MM-dd').format(sendDate));
    }

    bool dateMatches(dynamic itemDate) {
      if (itemDate == null) return false;
      if (itemDate is Timestamp) {
        final dt = itemDate.toDate();
        final formatted = DateFormat('yyyy-MM-dd').format(dt);
        return matchDateKeys.contains(formatted);
      }
      final s = itemDate.toString();
      for (final k in matchDateKeys) {
        if (s.startsWith(k)) return true;
      }
      return false;
    }

    // All possible top-level keys where the web/backend may store per-cycle data
    for (final key in [
      'cycles',
      'sentCycles',
      'history',
      'executionHistory',
      'sentReminders',
      'deliveryLog',
      'sentHistory',
      'remindersSent',
      'notifications',
      'deliveryHistory',
      'reminderLog',
      'reminderHistory',
      'executionLog',
      'logs',
      'reminders',
    ]) {
      final val = raw[key];
      if (val is List) {
        for (int i = 0; i < val.length; i++) {
          final item = val[i];
          if (item is Map) {
            // Match by cycle index if available
            if (cycleIndex != null) {
              final idx = item['cycleIndex'] ?? item['index'] ?? item['cycle'];
              if (idx is num && idx.toInt() == cycleIndex) {
                return Map<String, dynamic>.from(item);
              }
            }

            // All possible date field names the web might use
            for (final dateField in [
              'serviceDate',
              'sendDate',
              'date',
              'dueDate',
              'scheduledDate',
              'reminderDate',
              'cycleDate',
              'occurrenceDate',
            ]) {
              final itemDate = item[dateField];
              if (dateMatches(itemDate)) {
                return Map<String, dynamic>.from(item);
              }
            }
          }
        }
      } else if (val is Map) {
        for (final k in matchDateKeys) {
          if (val[k] is Map) {
            return Map<String, dynamic>.from(val[k]);
          }
        }
        for (final mapKey in val.keys) {
          for (final k in matchDateKeys) {
            if (mapKey.toString().startsWith(k) && val[mapKey] is Map) {
              return Map<String, dynamic>.from(val[mapKey]);
            }
          }
        }
      }
    }
    return null;
  }

  Future<void> toggleSkipService(
    MaintenanceProgrammeModel programme,
    String dateStr,
  ) async {
    final currentSkipped = List<String>.from(programme.skippedDates);
    if (currentSkipped.contains(dateStr)) {
      return;
    }
    currentSkipped.add(dateStr);

    final newRaw = Map<String, dynamic>.from(programme.rawData);
    newRaw['skippedDates'] = currentSkipped;
    final updated = programme.copyWith(rawData: newRaw);
    final idx = programmes.indexWhere((p) => p.id == programme.id);
    if (idx != -1) {
      programmes[idx] = updated;
    }

    final reminders = programmeReminders[programme.id];
    final List<String> matchingReminderIds = [];
    if (reminders != null && reminders.isNotEmpty) {
      bool changed = false;
      for (final occ in reminders) {
        if (getOccurrenceDateStr(occ) == dateStr) {
          occ['lifecycleStatus'] = 'skipped';
          occ['status'] = 'skipped';
          final remId = occ['id']?.toString();
          if (remId != null && remId.isNotEmpty) {
            matchingReminderIds.add(remId);
          }
          changed = true;
        }
      }
      if (changed) {
        programmeReminders.refresh();
      }
    }

    // Update matching maintenanceReminders docs in Firestore so web stays in sync
    try {
      if (matchingReminderIds.isEmpty) {
        final fetched = await fetchRemindersForProgramme(
          programme.id,
          silent: true,
        );
        for (final occ in fetched) {
          if (getOccurrenceDateStr(occ) == dateStr) {
            occ['lifecycleStatus'] = 'skipped';
            occ['status'] = 'skipped';
            final remId = occ['id']?.toString();
            if (remId != null && remId.isNotEmpty) {
              matchingReminderIds.add(remId);
            }
          }
        }
        if (matchingReminderIds.isNotEmpty) {
          programmeReminders.refresh();
        }
      }

      for (final remId in matchingReminderIds) {
        await _firestore.collection('maintenanceReminders').doc(remId).update({
          'lifecycleStatus': 'skipped',
          'status': 'skipped',
          'skippedAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
    } catch (e) {
      debugPrint('Error updating maintenanceReminders on skip: $e');
    }

    try {
      await _firestore
          .collection('maintenanceConfigurations')
          .doc(programme.id)
          .update({
            'skippedDates': currentSkipped,
            'updatedAt': FieldValue.serverTimestamp(),
          });
    } catch (_) {}
    try {
      await _firestore
          .collection('customerMaintenanceConfigurations')
          .doc(programme.id)
          .update({
            'skippedDates': currentSkipped,
            'updatedAt': FieldValue.serverTimestamp(),
          });
    } catch (_) {}

    AppSnackbar().show(
      title: 'Service Skipped',
      message: 'Service on $dateStr marked as skipped.',
      type: SnackType.info,
    );
  }

  Future<void> toggleProgramme(MaintenanceProgrammeModel programme) async {
    final newEnabled = !programme.enabled;
    final newRaw = Map<String, dynamic>.from(programme.rawData);
    newRaw['enabled'] = newEnabled;
    final index = programmes.indexWhere((p) => p.id == programme.id);
    if (index != -1) {
      programmes[index] = programme.copyWith(
        enabled: newEnabled,
        rawData: newRaw,
      );
    }

    try {
      await _firestore
          .collection('maintenanceConfigurations')
          .doc(programme.id)
          .update({
            'enabled': newEnabled,
            'status': newEnabled ? 'active' : 'paused',
            'updatedAt': FieldValue.serverTimestamp(),
          });
    } catch (_) {}

    try {
      await _firestore
          .collection('customerMaintenanceConfigurations')
          .doc(programme.id)
          .update({
            'enabled': newEnabled,
            'status': newEnabled ? 'active' : 'paused',
            'updatedAt': FieldValue.serverTimestamp(),
          });
    } catch (_) {}
  }

  Future<void> deleteProgramme(String id) async {
    try {
      try {
        await _firestore
            .collection('maintenanceConfigurations')
            .doc(id)
            .delete();
      } catch (_) {}
      try {
        await _firestore
            .collection('customerMaintenanceConfigurations')
            .doc(id)
            .delete();
      } catch (_) {}

      programmes.removeWhere((p) => p.id == id);
      AppSnackbar().show(
        title: 'Deleted',
        message: 'Programme removed successfully',
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint('Error deleting programme: $e');
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to delete programme',
        type: SnackType.error,
      );
    }
  }
}
