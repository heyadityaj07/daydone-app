import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SettingsController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const int invoiceNumberPadWidth = 3;
  static const String defaultInvoicePrefix = 'INV';
  static const int invoiceNumberMax = 99999999;
  static const int invoiceNumberMaxPrefixLength = 8;
  static const int reminderTemplateNameMaxLength = 120;
  static const int reminderTemplateMessageMaxLength = 5000;

  /// Normalizes invoice prefix: uppercase, letters and digits only, max length 8.
  /// Trailing hyphens are stripped so 'INV-' and 'inv' both become 'INV'.
  static String normalizeInvoicePrefix(dynamic prefix) {
    if (prefix == null) return defaultInvoicePrefix;
    final raw = prefix.toString().trim().toUpperCase().replaceAll(
      RegExp(r'[^A-Z0-9]'),
      '',
    );
    final truncated = raw.length > invoiceNumberMaxPrefixLength
        ? raw.substring(0, invoiceNumberMaxPrefixLength)
        : raw;
    return truncated.isEmpty ? defaultInvoicePrefix : truncated;
  }

  /// Normalizes next number: positive whole number up to 99999999.
  static int normalizeInvoiceNumberNext(dynamic value) {
    if (value == null) return 1;
    final parsed = int.tryParse(
      value.toString().trim().replaceAll(RegExp(r'\D'), ''),
    );
    if (parsed == null || parsed <= 0) return 1;
    return parsed > invoiceNumberMax ? invoiceNumberMax : parsed;
  }

  /// Pads numeric sequence to at least 3 digits, matching web's padInvoiceNumberSequence.
  /// e.g. 1 -> '001', 23 -> '023', 155 -> '155', 1000 -> '1000'.
  static String padInvoiceNumberSequence(dynamic number) {
    if (number == null) return '001';
    final raw = number.toString().trim().replaceAll(RegExp(r'\D'), '');
    if (raw.isEmpty) return '001';
    final parsed = int.tryParse(raw);
    if (parsed == null || parsed <= 0) {
      return raw.padLeft(invoiceNumberPadWidth, '0');
    }
    return parsed.toString().padLeft(invoiceNumberPadWidth, '0');
  }

  /// Formats preview matching backend & web: e.g. 'INV-023'.
  static String formatInvoiceNumber(dynamic prefix, dynamic number) {
    final cleanPrefix = normalizeInvoicePrefix(prefix);
    final cleanNumber = padInvoiceNumberSequence(number);
    return '$cleanPrefix-$cleanNumber';
  }

  final isLoading = true.obs;
  final isSaving = false.obs;

  final wasteManagementSkipNumber = "".obs;
  final requireWasteManagementByDefault = true.obs;
  final businessCode = "".obs;
  final gasSafeRegisterNumber = "".obs;
  final jobsRequireWorkOrderNumbers = false.obs;
  final defaultAllowedPaymentMethods = <String>[
    'cash',
    'bank_transfer',
    'online_payment',
  ].obs;
  final customJobReferencesEnabled = false.obs;
  final customJobReferencePrefix = "".obs;
  final customJobReferenceNextNumber = "1".obs;
  final invoicePrefix = "INV".obs;
  final invoiceNextNumber = "001".obs;
  late final TextEditingController invoicePrefixController;
  late final TextEditingController invoiceNextNumberController;
  final FocusNode invoiceNextNumberFocusNode = FocusNode();
  final workingPattern = <String, dynamic>{}.obs;
  final tenantData = <String, dynamic>{}.obs;
  final isBiometricsEnabled = false.obs;

  // Terms and Conditions
  final termsEnabled = false.obs;
  final termsDefaultEnabled = false.obs;
  final draftTermsContent = "".obs;
  final termsVersions = <Map<String, dynamic>>[].obs;
  final termsCurrentVersionId = Rxn<String>();

  // Reminder Messages (Maintenance Templates)
  final reminderTemplates = <Map<String, dynamic>>[].obs;
  final reminderTemplatesLoading = true.obs;
  final reminderTemplatesSaving = false.obs;
  final reminderTemplatesUsage = <String, int>{}.obs;
  final reminderTemplatesProgrammes =
      <String, List<Map<String, dynamic>>>{}.obs;
  StreamSubscription? _reminderTemplatesSubscription;

  final List<Map<String, String>> days = [
    {'key': 'monday', 'label': 'Monday'},
    {'key': 'tuesday', 'label': 'Tuesday'},
    {'key': 'wednesday', 'label': 'Wednesday'},
    {'key': 'thursday', 'label': 'Thursday'},
    {'key': 'friday', 'label': 'Friday'},
    {'key': 'saturday', 'label': 'Saturday'},
    {'key': 'sunday', 'label': 'Sunday'},
  ];

  @override
  void onInit() {
    super.onInit();
    invoicePrefixController = TextEditingController(text: invoicePrefix.value);
    invoiceNextNumberController = TextEditingController(
      text: invoiceNextNumber.value,
    );

    // Automatically pad with leading zeros when focus is lost (e.g. 23 -> 023)
    invoiceNextNumberFocusNode.addListener(() {
      if (!invoiceNextNumberFocusNode.hasFocus) {
        final clean = invoiceNextNumber.value.trim().replaceAll(
          RegExp(r'\D'),
          '',
        );
        if (clean.isNotEmpty) {
          final padded = padInvoiceNumberSequence(clean);
          invoiceNextNumber.value = padded;
          invoiceNextNumberController.text = padded;
        }
      }
    });

    isBiometricsEnabled.value = AppPreferences.isBiometricsEnabled();
    fetchSettings();
    fetchReminderTemplates();
  }

  @override
  void onClose() {
    invoicePrefixController.dispose();
    invoiceNextNumberController.dispose();
    invoiceNextNumberFocusNode.dispose();
    _reminderTemplatesSubscription?.cancel();
    super.onClose();
  }

  String getTermsContentById(String? versionId) {
    if (versionId == null || versionId.isEmpty) {
      return "No terms content available.";
    }
    final version = termsVersions.firstWhere(
      (v) => v['id'] == versionId,
      orElse: () => <String, dynamic>{},
    );
    if (version.isNotEmpty && version['content'] != null) {
      return version['content'] as String;
    }
    return "Terms content not found.";
  }

  /// Reloads only the business record, leaving unsaved edits on screen alone.
  Future<void> reloadTenant() async {
    final String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;
    try {
      final doc = await _db.collection('tenants').doc(tenantId).get();
      if (doc.exists) tenantData.value = doc.data() ?? {};
    } catch (_) {}
  }

  Future<void> fetchSettings() async {
    final String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      isLoading.value = false;
      return;
    }

    try {
      isLoading.value = true;
      final doc = await _db.collection('tenants').doc(tenantId).get();

      if (doc.exists) {
        final data = doc.data() ?? {};
        tenantData.value = data;

        wasteManagementSkipNumber.value =
            data['wasteManagementSkipNumber'] ?? "";
        requireWasteManagementByDefault.value =
            data['defaultRequiresWasteManagement'] ?? true;
        businessCode.value = data['businessCode'] ?? "";
        gasSafeRegisterNumber.value = data['gasSafeRegisterNumber'] ?? "";
        jobsRequireWorkOrderNumbers.value =
            data['jobsRequireWorkOrderNumbers'] ?? false;
        defaultAllowedPaymentMethods.assignAll(
          _normalizePaymentMethods(data['defaultAllowedPaymentMethods']),
        );

        customJobReferencesEnabled.value = data['jobReferenceMode'] == 'custom';
        final customJobRef =
            data['customJobReference'] as Map<String, dynamic>? ?? {};
        customJobReferencePrefix.value =
            customJobRef['prefix']?.toString() ?? '';
        customJobReferenceNextNumber.value =
            customJobRef['nextNumber']?.toString() ?? '1';

        // Initialize invoice numbering
        final invoiceNum =
            data['invoiceNumbering'] as Map<String, dynamic>? ??
            data['customInvoiceReference'] as Map<String, dynamic>? ??
            data['invoiceReference'] as Map<String, dynamic>? ??
            data['invoiceSettings'] as Map<String, dynamic>? ??
            {};
        final rawPrefix = invoiceNum['prefix'] ?? data['invoicePrefix'];
        invoicePrefix.value =
            rawPrefix != null && rawPrefix.toString().trim().isNotEmpty
            ? normalizeInvoicePrefix(rawPrefix)
            : defaultInvoicePrefix;

        final rawNext =
            invoiceNum['nextNumber'] ??
            invoiceNum['nextInvoiceNumber'] ??
            data['nextInvoiceNumber'] ??
            1;
        invoiceNextNumber.value = padInvoiceNumberSequence(rawNext);
        invoicePrefixController.text = invoicePrefix.value;
        invoiceNextNumberController.text = invoiceNextNumber.value;

        // Initialize working pattern if missing
        final Map<String, dynamic> pattern = Map<String, dynamic>.from(
          data['workingPattern'] ?? {},
        );
        if (pattern.isEmpty) {
          for (var day in days) {
            pattern[day['key']!] = {
              'enabled': day['key'] != 'saturday' && day['key'] != 'sunday',
              'startTime': '09:00',
              'endTime': '17:00',
            };
          }
        }
        workingPattern.value = pattern;

        // Initialize terms and conditions
        final terms = data['termsAndConditions'] as Map<String, dynamic>? ?? {};
        termsEnabled.value = terms['enabled'] ?? false;
        termsDefaultEnabled.value = terms['defaultEnabled'] ?? false;

        final versionsList = terms['versions'] as List<dynamic>? ?? [];
        termsVersions.value = versionsList
            .map((e) => Map<String, dynamic>.from(e))
            .toList();

        termsCurrentVersionId.value = terms['currentVersionId'];

        // Get latest content
        String latestContent = "";
        if (termsVersions.isNotEmpty) {
          final sortedVersions = List<Map<String, dynamic>>.from(termsVersions)
            ..sort((a, b) {
              final aTime = a['createdAt'] is Timestamp
                  ? (a['createdAt'] as Timestamp).millisecondsSinceEpoch
                  : 0;
              final bTime = b['createdAt'] is Timestamp
                  ? (b['createdAt'] as Timestamp).millisecondsSinceEpoch
                  : 0;
              return bTime.compareTo(aTime);
            });
          latestContent = sortedVersions.first['content'] ?? "";
        }
        draftTermsContent.value = latestContent;
      }
    } catch (e) {
      debugPrint("Error fetching settings: $e");
      AppSnackbar().show(
        title: "Error",
        message: "Failed to load settings",
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void updateWorkingPattern(String day, String field, dynamic value) {
    final Map<String, dynamic> current = Map<String, dynamic>.from(
      workingPattern,
    );
    current[day][field] = value;
    workingPattern.value = current;
  }

  bool validateWorkingHours() {
    for (var dayKey in workingPattern.keys) {
      final pattern = workingPattern[dayKey];
      if (pattern['enabled'] == true) {
        final startStr = pattern['startTime'] as String;
        final endStr = pattern['endTime'] as String;

        final startParts = startStr.split(':').map(int.parse).toList();
        final endParts = endStr.split(':').map(int.parse).toList();

        final startMinutes = startParts[0] * 60 + startParts[1];
        final endMinutes = endParts[0] * 60 + endParts[1];

        if (endMinutes <= startMinutes) {
          final dayName = days.firstWhere((d) => d['key'] == dayKey)['label'];
          AppSnackbar().show(
            title: "Invalid Hours",
            message: "End time must be after start time for $dayName",
            type: SnackType.error,
          );
          return false;
        }
      }
    }
    return true;
  }

  List<String> _normalizePaymentMethods(dynamic raw) {
    const defaults = ['cash', 'bank_transfer', 'online_payment'];
    if (raw is! List) return List<String>.from(defaults);

    final normalized = raw
        .map((item) {
          final value = item.toString().trim().toLowerCase();
          if (value == 'cash' || value == 'cash payment') return 'cash';
          if (value == 'bank_transfer' || value == 'bank transfer') {
            return 'bank_transfer';
          }
          if (value == 'online_payment' || value == 'online payment') {
            return 'online_payment';
          }
          return '';
        })
        .where((value) => value.isNotEmpty)
        .toSet()
        .toList();

    return normalized.isEmpty ? List<String>.from(defaults) : normalized;
  }

  void toggleDefaultPaymentMethod(String method) {
    if (defaultAllowedPaymentMethods.contains(method)) {
      if (defaultAllowedPaymentMethods.length > 1) {
        defaultAllowedPaymentMethods.remove(method);
      } else {
        AppSnackbar().show(
          title: "Warning",
          message: "At least one payment method must be selected",
          type: SnackType.warning,
        );
      }
    } else {
      defaultAllowedPaymentMethods.add(method);
    }
  }

  Future<void> saveSettings() async {
    if (!validateWorkingHours()) return;

    final String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return;

    if (customJobReferencesEnabled.value &&
        customJobReferencePrefix.value.trim().isEmpty) {
      AppSnackbar().show(
        title: "Error",
        message: "Enter a custom job reference prefix",
        type: SnackType.error,
      );
      return;
    }

    final cleanInvoicePrefix = normalizeInvoicePrefix(invoicePrefix.value);
    final rawInvoiceNextNumber = invoiceNextNumber.value.trim().replaceAll(
      RegExp(r'\D'),
      '',
    );

    if (rawInvoiceNextNumber.isEmpty) {
      AppSnackbar().show(
        title: "Error",
        message: "Enter the next invoice number",
        type: SnackType.error,
      );
      return;
    }

    final int nextNumberInt = normalizeInvoiceNumberNext(rawInvoiceNextNumber);
    final cleanInvoiceNextNumber = padInvoiceNumberSequence(nextNumberInt);

    // Keep inputs synced to normalized and padded values
    invoicePrefix.value = cleanInvoicePrefix;
    invoiceNextNumber.value = cleanInvoiceNextNumber;
    invoicePrefixController.text = cleanInvoicePrefix;
    invoiceNextNumberController.text = cleanInvoiceNextNumber;

    try {
      isSaving.value = true;

      final currentUser = AppPreferences.getUserId();
      final currentUserName = AppPreferences.getDisplayName() ?? 'Unknown';

      // Terms handling
      List<Map<String, dynamic>> newTermsVersions = List.from(termsVersions);
      String? newTermsCurrentVersionId = termsCurrentVersionId.value;

      if (termsEnabled.value) {
        String latestContent = "";
        if (newTermsVersions.isNotEmpty) {
          final sortedVersions =
              List<Map<String, dynamic>>.from(newTermsVersions)..sort((a, b) {
                final aTime = a['createdAt'] is Timestamp
                    ? (a['createdAt'] as Timestamp).millisecondsSinceEpoch
                    : 0;
                final bTime = b['createdAt'] is Timestamp
                    ? (b['createdAt'] as Timestamp).millisecondsSinceEpoch
                    : 0;
                return bTime.compareTo(aTime);
              });
          latestContent = sortedVersions.first['content'] ?? "";
        }

        if (latestContent != draftTermsContent.value) {
          final newVersion = {
            'id': DateTime.now().millisecondsSinceEpoch.toString(),
            'content': draftTermsContent.value,
            'createdBy': currentUser ?? '',
            'createdByName': currentUserName,
            'createdAt': Timestamp.now(),
          };
          newTermsVersions.add(newVersion);
          newTermsCurrentVersionId = newVersion['id'] as String?;
        }
      }

      // Try Cloud Function callable to validate collisions against permanent ledger
      bool callableHandled = false;
      try {
        final callable = FirebaseFunctions.instanceFor(
          region: 'us-central1',
        ).httpsCallable('updateInvoiceNumberingSettings');
        await callable.call({
          'tenantId': tenantId,
          'prefix': cleanInvoicePrefix,
          'nextNumber': nextNumberInt,
        });
        callableHandled = true;
      } on FirebaseFunctionsException catch (e) {
        final msg = e.message ?? '';
        if (msg.contains('already been issued') ||
            e.code == 'failed-precondition' ||
            e.code == 'invalid-argument') {
          AppSnackbar().show(
            title: "Error",
            message: msg.isNotEmpty
                ? msg
                : "Could not save invoice numbering. Numbers already issued cannot be reused.",
            type: SnackType.error,
          );
          isSaving.value = false;
          return;
        }
        debugPrint(
          "Callable updateInvoiceNumberingSettings error: ${e.code} ${e.message}",
        );
      } catch (e) {
        debugPrint("Callable updateInvoiceNumberingSettings fallback: $e");
      }

      final invoicePayload = {
        'prefix': cleanInvoicePrefix,
        'nextNumber': nextNumberInt,
      };

      final Map<String, dynamic> updateData = {
        'wasteManagementSkipNumber': wasteManagementSkipNumber.value.trim(),
        'defaultRequiresWasteManagement': requireWasteManagementByDefault.value,
        'defaultAllowedPaymentMethods': defaultAllowedPaymentMethods.toList(),
        'businessCode': businessCode.value,
        'gasSafeRegisterNumber': gasSafeRegisterNumber.value,
        'jobsRequireWorkOrderNumbers': jobsRequireWorkOrderNumbers.value,
        'jobReferenceMode': customJobReferencesEnabled.value
            ? 'custom'
            : 'customer',
        'customJobReference': {
          'prefix': customJobReferencePrefix.value.toUpperCase().replaceAll(
            RegExp(r'[^A-Z]'),
            '',
          ),
          'nextNumber':
              int.tryParse(
                customJobReferenceNextNumber.value.replaceAll(
                  RegExp(r'\D'),
                  '',
                ),
              ) ??
              1,
          'updatedAt': FieldValue.serverTimestamp(),
        },
        if (!callableHandled) 'invoiceNumbering': invoicePayload,
        'workingPattern': Map<String, dynamic>.from(workingPattern),
        // Preserve automation settings from tenantData if present
        'automationSettings':
            tenantData['automationSettings'] ??
            {'sendInvoiceOnComplete': false},
        'termsAndConditions': {
          'enabled': termsEnabled.value,
          'defaultEnabled': termsDefaultEnabled.value,
          'currentVersionId': newTermsCurrentVersionId,
          'versions': newTermsVersions,
          'updatedAt': Timestamp.now(),
        },
      };

      if (!callableHandled) {
        if (tenantData['customInvoiceReference'] != null) {
          updateData['customInvoiceReference'] = invoicePayload;
        }
        if (tenantData['invoiceReference'] != null) {
          updateData['invoiceReference'] = invoicePayload;
        }
        if (tenantData['invoiceSettings'] != null) {
          updateData['invoiceSettings'] = invoicePayload;
        }
      }

      await _db.collection('tenants').doc(tenantId).update(updateData);
      tenantData['invoiceNumbering'] = invoicePayload;

      // Update local state
      termsVersions.value = newTermsVersions;
      termsCurrentVersionId.value = newTermsCurrentVersionId;

      // Save local biometric preference
      await AppPreferences.setBiometricsEnabled(isBiometricsEnabled.value);

      AppSnackbar().show(
        title: "Success",
        message: "Settings saved successfully",
        type: SnackType.success,
      );

      if (Get.context != null) {
        Navigator.of(Get.context!).pop();
      }
    } catch (e) {
      debugPrint("Error saving settings: $e");
      AppSnackbar().show(
        title: "Error",
        message: "Failed to save settings",
        type: SnackType.error,
      );
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> promoteTermsVersion(String versionId) async {
    final String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return;

    try {
      isSaving.value = true;
      await _db.collection('tenants').doc(tenantId).update({
        'termsAndConditions.currentVersionId': versionId,
        'termsAndConditions.updatedAt': Timestamp.now(),
      });
      termsCurrentVersionId.value = versionId;

      final promotedVersion = termsVersions.firstWhere(
        (v) => v['id'] == versionId,
        orElse: () => <String, dynamic>{},
      );
      if (promotedVersion.isNotEmpty) {
        draftTermsContent.value = promotedVersion['content'] ?? '';
      }

      AppSnackbar().show(
        title: "Success",
        message: "Version promoted successfully",
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint("Error promoting version: $e");
      AppSnackbar().show(
        title: "Error",
        message: "Failed to promote version",
        type: SnackType.error,
      );
    } finally {
      isSaving.value = false;
    }
  }

  // ── Reminder Messages (Maintenance Templates) ─────────────────────────

  Future<void> fetchReminderTemplates() async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      reminderTemplatesLoading.value = false;
      return;
    }

    try {
      reminderTemplatesLoading.value = true;
      _reminderTemplatesSubscription?.cancel();
      _reminderTemplatesSubscription = _db
          .collection('reminderTemplates')
          .where('tenantId', isEqualTo: tenantId)
          .snapshots()
          .listen(
            (snap) {
              final list = snap.docs.map((doc) {
                final data = doc.data();
                return {
                  'id': doc.id,
                  'name': (data['name'] ?? '').toString(),
                  'message': (data['message'] ?? '').toString(),
                  'createdAt': data['createdAt'],
                  'updatedAt': data['updatedAt'],
                  'tenantId': data['tenantId'],
                };
              }).toList();

              list.sort(
                (a, b) => (a['name'] as String).toLowerCase().compareTo(
                  (b['name'] as String).toLowerCase(),
                ),
              );
              reminderTemplates.assignAll(list);
              reminderTemplatesLoading.value = false;

              fetchReminderTemplateUsage();
            },
            onError: (e) {
              debugPrint('Error listening to reminderTemplates: $e');
              reminderTemplatesLoading.value = false;
            },
          );
    } catch (e) {
      debugPrint('Error fetching reminder templates: $e');
      reminderTemplatesLoading.value = false;
    }
  }

  Future<void> fetchReminderTemplateUsage() async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    try {
      final Map<String, int> counts = {};
      final Map<String, List<Map<String, dynamic>>> programmes = {};

      try {
        final snap = await _db
            .collection('maintenanceConfigurations')
            .where('tenantId', isEqualTo: tenantId)
            .get();

        for (var doc in snap.docs) {
          final data = doc.data();
          final templateId = (data['templateId'] ?? '').toString().trim();
          if (templateId.isNotEmpty) {
            counts[templateId] = (counts[templateId] ?? 0) + 1;
            programmes.putIfAbsent(templateId, () => []).add({
              'id': doc.id,
              'name':
                  data['name'] ??
                  data['reminderName'] ??
                  'Maintenance Programme',
              'customerId': data['customerId'] ?? '',
              'customerName': data['customerName'] ?? '',
              'recurrence': data['recurrence'],
            });
          }
        }
      } catch (e) {
        debugPrint('Error querying maintenanceConfigurations for usage: $e');
      }

      try {
        final snap = await _db
            .collection('customerMaintenanceConfigurations')
            .where('tenantId', isEqualTo: tenantId)
            .get();

        for (var doc in snap.docs) {
          final data = doc.data();
          final templateId = (data['templateId'] ?? '').toString().trim();
          if (templateId.isNotEmpty && !programmes.containsKey(templateId)) {
            counts[templateId] = (counts[templateId] ?? 0) + 1;
            programmes.putIfAbsent(templateId, () => []).add({
              'id': doc.id,
              'name':
                  data['name'] ??
                  data['reminderName'] ??
                  'Maintenance Programme',
              'customerId': data['customerId'] ?? '',
              'customerName': data['customerName'] ?? '',
              'recurrence': data['recurrence'],
            });
          }
        }
      } catch (e) {
        debugPrint(
          'Error querying customerMaintenanceConfigurations for usage: $e',
        );
      }

      reminderTemplatesUsage.assignAll(counts);
      reminderTemplatesProgrammes.assignAll(programmes);
    } catch (e) {
      debugPrint('Error fetching reminder template usage: $e');
    }
  }

  Future<bool> createReminderTemplate({
    required String name,
    required String message,
  }) async {
    final tenantId = AppPreferences.getTenantId();
    final uid = AppPreferences.getUserId();
    if (tenantId == null || tenantId.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'No business tenant ID found.',
        type: SnackType.error,
      );
      return false;
    }

    final trimmedName = name.trim();
    final trimmedMessage = message.trim();

    if (trimmedName.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Give this message a name.',
        type: SnackType.error,
      );
      return false;
    }
    if (trimmedName.length > reminderTemplateNameMaxLength) {
      AppSnackbar().show(
        title: 'Error',
        message:
            'Keep the name under $reminderTemplateNameMaxLength characters.',
        type: SnackType.error,
      );
      return false;
    }
    if (trimmedMessage.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Write the message customers will see.',
        type: SnackType.error,
      );
      return false;
    }
    if (trimmedMessage.length > reminderTemplateMessageMaxLength) {
      AppSnackbar().show(
        title: 'Error',
        message:
            'Keep the message under $reminderTemplateMessageMaxLength characters.',
        type: SnackType.error,
      );
      return false;
    }

    reminderTemplatesSaving.value = true;
    try {
      await _db.collection('reminderTemplates').add({
        'tenantId': tenantId,
        'name': trimmedName,
        'message': trimmedMessage,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        'createdBy': uid ?? '',
        'updatedBy': uid ?? '',
      });

      AppSnackbar().show(
        title: 'Success',
        message: 'Reminder message created',
        type: SnackType.success,
      );
      return true;
    } catch (e) {
      debugPrint('Error creating reminder template: $e');
      AppSnackbar().show(
        title: 'Error',
        message: 'Unable to save reminder message: $e',
        type: SnackType.error,
      );
      return false;
    } finally {
      reminderTemplatesSaving.value = false;
    }
  }

  Future<bool> updateReminderTemplate({
    required String id,
    required String name,
    required String message,
  }) async {
    final uid = AppPreferences.getUserId();
    final trimmedName = name.trim();
    final trimmedMessage = message.trim();

    if (trimmedName.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Give this message a name.',
        type: SnackType.error,
      );
      return false;
    }
    if (trimmedName.length > reminderTemplateNameMaxLength) {
      AppSnackbar().show(
        title: 'Error',
        message:
            'Keep the name under $reminderTemplateNameMaxLength characters.',
        type: SnackType.error,
      );
      return false;
    }
    if (trimmedMessage.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Write the message customers will see.',
        type: SnackType.error,
      );
      return false;
    }
    if (trimmedMessage.length > reminderTemplateMessageMaxLength) {
      AppSnackbar().show(
        title: 'Error',
        message:
            'Keep the message under $reminderTemplateMessageMaxLength characters.',
        type: SnackType.error,
      );
      return false;
    }

    reminderTemplatesSaving.value = true;
    try {
      await _db.collection('reminderTemplates').doc(id).update({
        'name': trimmedName,
        'message': trimmedMessage,
        'updatedAt': FieldValue.serverTimestamp(),
        'updatedBy': uid ?? '',
      });

      AppSnackbar().show(
        title: 'Success',
        message: 'Reminder message updated',
        type: SnackType.success,
      );
      return true;
    } catch (e) {
      debugPrint('Error updating reminder template: $e');
      AppSnackbar().show(
        title: 'Error',
        message: 'Unable to save reminder message: $e',
        type: SnackType.error,
      );
      return false;
    } finally {
      reminderTemplatesSaving.value = false;
    }
  }

  Future<bool> deleteReminderTemplate(String id) async {
    reminderTemplatesSaving.value = true;
    try {
      // A template may be referenced by either the current maintenance
      // collection or its legacy customer-maintenance equivalent.  Recheck
      // immediately before deleting so a stale settings screen cannot remove
      // a message that is in use by an automatic reminder.
      final tenantId = AppPreferences.getTenantId();
      if (tenantId == null || tenantId.isEmpty) {
        throw StateError('No business tenant ID found.');
      }

      final usageSnapshots = await Future.wait([
        _db
            .collection('maintenanceConfigurations')
            .where('tenantId', isEqualTo: tenantId)
            .get(),
        _db
            .collection('customerMaintenanceConfigurations')
            .where('tenantId', isEqualTo: tenantId)
            .get(),
      ]);
      final isInUse = usageSnapshots.any(
        (snapshot) => snapshot.docs.any(
          (doc) => (doc.data()['templateId'] ?? '').toString().trim() == id,
        ),
      );

      if (isInUse) {
        AppSnackbar().show(
          title: 'Can’t delete message',
          message:
              'This reminder message is used by a maintenance programme. Remove it from the programme first.',
          type: SnackType.error,
        );
        return false;
      }

      await _db.collection('reminderTemplates').doc(id).delete();
      AppSnackbar().show(
        title: 'Success',
        message: 'Reminder message deleted',
        type: SnackType.success,
      );
      return true;
    } catch (e) {
      debugPrint('Error deleting reminder template: $e');
      AppSnackbar().show(
        title: 'Error',
        message: 'Unable to delete reminder message: $e',
        type: SnackType.error,
      );
      return false;
    } finally {
      reminderTemplatesSaving.value = false;
    }
  }
}
