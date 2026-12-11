import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../configure/api_config.dart';
import '../../../configure/custom_snackbar.dart';
import '../../../model/customer_model.dart';
import '../../../model/enquiry_model.dart';
import '../../../model/maintenance_programme_model.dart';
import '../../../model/maintenance_rules.dart';
import '../../../model/maintenance_upcoming.dart';
import '../../../offlinedata/sharepreferencedata.dart';

/// Reads maintenance data directly; every change goes through the same backend
/// functions the web uses, which own scheduling and cancellation.
class CustomerMaintenanceController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Customer? customer;
  EnquiryModel? enquiry;

  RxList<MaintenanceProgrammeModel> programmes =
      <MaintenanceProgrammeModel>[].obs;
  RxList<Map<String, dynamic>> templates = <Map<String, dynamic>>[].obs;
  RxBool isLoading = true.obs;
  RxBool isSaving = false.obs;
  final RxInt smsCredits = 0.obs;
  final RxSet<String> expandedProgrammeIds = <String>{}.obs;
  final RxMap<String, List<Map<String, dynamic>>> programmeReminders =
      <String, List<Map<String, dynamic>>>{}.obs;
  StreamSubscription<QuerySnapshot>? _programmeSubscription;
  StreamSubscription<DocumentSnapshot>? _tenantSubscription;

  String get _tenantId => AppPreferences.getTenantId() ?? '';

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
      _listenSmsCredits();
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
              programmes.assignAll(list);
              for (final prog in list) {
                fetchRemindersForProgramme(prog.id);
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

  void _listenSmsCredits() {
    if (_tenantId.isEmpty) return;
    _tenantSubscription = _firestore
        .collection('tenants')
        .doc(_tenantId)
        .snapshots()
        .listen(
          (doc) {
            smsCredits.value = (doc.data()?['credits'] as num?)?.toInt() ?? 0;
          },
          onError: (e) => debugPrint('Error reading SMS credits: $e'),
        );
  }

  @override
  void onClose() {
    _programmeSubscription?.cancel();
    _tenantSubscription?.cancel();
    super.onClose();
  }

  Future<void> fetchTemplates() async {
    if (_tenantId.isEmpty) return;

    try {
      final snap = await _firestore
          .collection('reminderTemplates')
          .where('tenantId', isEqualTo: _tenantId)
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

    try {
      // Programmes live only in maintenanceConfigurations (same as web).
      // maintenanceReminders holds the individual services of a programme.
      final snap = await _firestore
          .collection('maintenanceConfigurations')
          .where('customerId', isEqualTo: customer!.id)
          .get();
      final list = snap.docs
          .map(MaintenanceProgrammeModel.fromFirestore)
          .toList();

      programmes.assignAll(list);
      await Future.wait(list.map((p) => fetchRemindersForProgramme(p.id)));
    } catch (e) {
      debugPrint('Error fetching maintenance programmes: $e');
      AppSnackbar().show(
        title: 'Error',
        message: 'Unable to load maintenance for this customer.',
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<List<Map<String, dynamic>>> _readReminders(String programmeId) async {
    final snap = await _firestore
        .collection('maintenanceReminders')
        .where('configurationId', isEqualTo: programmeId)
        .get();
    return snap.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList();
  }

  Future<void> fetchRemindersForProgramme(String programmeId) async {
    try {
      programmeReminders[programmeId] = await _readReminders(programmeId);
      programmeReminders.refresh();
    } catch (e) {
      debugPrint('Error fetching maintenanceReminders: $e');
    }
  }

  /// Fresh history for the history sheet; throws so the sheet can say so.
  Future<List<Map<String, dynamic>>> loadHistory(String programmeId) =>
      _readReminders(programmeId);

  /// Pending or skipped reminders dated today or later, oldest first. Same
  /// rule as the web: dates are never computed from the start date.
  List<Map<String, dynamic>> getUpcomingServicesList(
    MaintenanceProgrammeModel programme,
  ) {
    return upcomingServices(
      programmeReminders[programme.id] ?? [],
      dateOnly(DateTime.now()),
    );
  }

  String getNextServiceText(MaintenanceProgrammeModel programme) {
    final next = getUpcomingServicesList(
      programme,
    ).firstWhereOrNull((r) => r['lifecycleStatus'] == 'pending');
    final parsed = next == null ? null : DateTime.tryParse(next['dueDate']);
    return parsed == null
        ? 'No upcoming services for this programme.'
        : DateFormat('d MMM yyyy').format(parsed);
  }

  String getTemplateLabel(MaintenanceProgrammeModel programme) {
    if (programme.rawData['messageSource'] == 'custom') {
      return 'Custom message';
    }
    final templateId = programme.rawData['templateId'];
    final name = templates.firstWhereOrNull(
      (t) => t['id'] == templateId,
    )?['name'];
    return name == null || '$name'.isEmpty ? 'Saved message' : '$name';
  }

  /// Runs one backend function, then reloads. Returns whether it succeeded.
  Future<bool> _runAction(
    String function,
    Map<String, dynamic> payload, {
    required String success,
    required String failure,
  }) async {
    if (isSaving.value) return false;
    isSaving.value = true;
    try {
      await FirebaseFunctions.instance.httpsCallable(function).call(payload);
      await fetchProgrammes(showLoading: false);
      AppSnackbar().show(
        title: 'Success',
        message: success,
        type: SnackType.success,
      );
      return true;
    } catch (e) {
      debugPrint('$function failed: $e');
      final message = e is FirebaseFunctionsException ? e.message : null;
      AppSnackbar().show(
        title: 'Error',
        message: message ?? failure,
        type: SnackType.error,
      );
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  /// Creates a programme, or updates it when [existing] is given.
  Future<bool> saveProgramme(
    MaintenanceForm form, {
    MaintenanceProgrammeModel? existing,
  }) async {
    if (_tenantId.isEmpty || customer == null) return false;

    final problem = form.validate(
      today: dateOnly(DateTime.now()),
      originalStartDate: (existing?.rawData['recurrence'] as Map?)?['startDate'],
    );
    if (problem != null) {
      AppSnackbar().show(
        title: 'Complete the maintenance setup',
        message: problem,
        type: SnackType.error,
      );
      return false;
    }

    return _runAction(
      'saveMaintenanceConfiguration',
      form.toPayload(
        tenantId: _tenantId,
        customerId: customer!.id,
        frontendUrl: ApiConfig.webUrl,
        configurationId: existing?.id,
      ),
      success: existing == null ? 'Maintenance created' : 'Maintenance updated',
      failure: 'Unable to save maintenance',
    );
  }

  Future<bool> setProgrammeEnabled(
    MaintenanceProgrammeModel programme,
    bool enabled,
  ) {
    return _runAction(
      'saveMaintenanceConfiguration',
      toggleMaintenancePayload(
        programme.rawData,
        configurationId: programme.id,
        tenantId: _tenantId,
        customerId: programme.customerId,
        frontendUrl: ApiConfig.webUrl,
        enabled: enabled,
      ),
      success: enabled ? 'Reminders turned on' : 'Reminders turned off',
      failure: 'Unable to change maintenance state',
    );
  }

  Future<bool> skipService(
    MaintenanceProgrammeModel programme,
    String reminderId,
  ) {
    return _runAction(
      'skipMaintenanceOccurrence',
      {
        'tenantId': _tenantId,
        'configurationId': programme.id,
        'reminderId': reminderId,
      },
      success: 'Service skipped',
      failure: 'Unable to skip this service',
    );
  }

  Future<bool> deleteProgramme(MaintenanceProgrammeModel programme) {
    return _runAction(
      'deleteMaintenanceConfiguration',
      {
        'tenantId': _tenantId,
        'configurationId': programme.id,
        'customerId': programme.customerId,
      },
      success: 'Maintenance programme deleted',
      failure: 'Unable to delete this service reminder',
    );
  }
}
