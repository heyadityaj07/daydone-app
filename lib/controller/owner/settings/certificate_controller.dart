import 'dart:async';
import 'dart:developer';
import 'dart:io';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/model/certificate_model.dart';
import 'package:day_done/model/certificate_request_model.dart';
import 'package:day_done/model/certificate_schema.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/services/certificate_pdf_service.dart';
import 'package:day_done/views/employes_Side/bottemsheets/SignatureConfirmationSheet.dart';
import 'package:day_done/views/profile/certificate/delete_certificate_dialog.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class CertificateController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ── Observables ──────────────────────────────────────────────────────────────
  var certificateRequests = <CertificateRequest>[].obs;
  var jobs = <Map<String, dynamic>>[].obs; // Jobs for selection in Step 2
  var engineers = <Map<String, dynamic>>[].obs; // Engineers for selection
  var isLoading = false.obs;
  var selectedFilter =
      0.obs; // Legacy, kept for backwards compatibility if needed
  var searchQuery = ''.obs;
  var jobSearchQuery = ''.obs;
  var filterType = ''.obs;
  var filterStatus = ''.obs;
  var filterDateFrom = Rxn<DateTime>();
  var filterDateTo = Rxn<DateTime>();
  var showFilters = false.obs;

  // Tenant features
  var certificatesEnabled = false.obs;
  var wasteManagementEnabled = false.obs;
  var wasteManagementPackEnabled = false.obs;
  var isTrial = false.obs;

  var activeCertificateId = RxnString();

  /// Set of certificateIds currently generating a PDF
  var generatingPdfIds = <String>{}.obs;

  /// Set of certificateIds currently viewing/downloading
  var viewingPdfIds = <String>{}.obs;
  var downloadingPdfIds = <String>{}.obs;

  /// Set of certificateIds currently sending email
  var sendingEmailIds = <String>{}.obs;

  // Subscriptions
  StreamSubscription? _certificatesSubscription;
  StreamSubscription? _jobsSubscription;
  StreamSubscription? _engineersSubscription;

  // Old list – kept so existing UI code that still uses CertificateModel compiles
  var certificates = <CertificateModel>[].obs;

  // Getters
  int get totalCertificates => certificateRequests.length;
  int get draftCertificates => certificateRequests
      .where((c) => c.status == CertificateStatus.draft)
      .length;
  int get completedCertificates => certificateRequests
      .where((c) => c.status == CertificateStatus.completed)
      .length;

  int get thisMonthCertificates {
    final now = DateTime.now();
    return certificateRequests.where((c) {
      return c.createdAt.month == now.month && c.createdAt.year == now.year;
    }).length;
  }

  void clearFilters() {
    searchQuery.value = '';
    filterType.value = '';
    filterStatus.value = '';
    filterDateFrom.value = null;
    filterDateTo.value = null;
  }

  void startNewCertificateFlow() {
    activeCertificateId.value = null;

    // Reset selection to default (CP12 or first available)
    final types = filteredCertificateTypes;
    if (types.isNotEmpty) {
      selectedTypeKey.value = types.first['key']!;
    } else {
      selectedTypeKey.value = 'cp12';
    }

    // Clear form data
    formData.clear();
    formDataVersion.value++;
    applianceDetails.clear();
    hazardDetails.clear();
    serviceCheckDetails.clear();
    safetyCheckDetails.clear();
    circuitDetails.clear();
    distributionBoardDetails.clear();

    // Reset date and flags
    inspectionDate.value = DateTime.now();
    typeOfWork.value = 'Service';
    isGasTightnessTestCarriedOut.value = false;
    isRemedialWorkRequired.value = false;

    // Step 2 reset
    isManualEntry.value = false;
    selectedJobIndex.value = -1;
    selectedEngineerIndex.value = -1;

    // Clear text controllers
    nameController.clear();
    addressController.clear();
    postcodeController.clear();
    phoneController.clear();
    emailController.clear();

    update();
  }

  List<Map<String, dynamic>> get filteredJobs {
    var filtered = jobs.toList();

    if (jobSearchQuery.value.isNotEmpty) {
      final q = jobSearchQuery.value.toLowerCase();
      filtered = filtered.where((job) {
        final title = (job['title'] ?? '').toString().toLowerCase();
        final customerName = (job['customerName'] ?? '')
            .toString()
            .toLowerCase();
        final address = (job['location'] ?? '').toString().toLowerCase();
        return title.contains(q) ||
            customerName.contains(q) ||
            address.contains(q);
      }).toList();
    }
    return filtered;
  }

  List<CertificateRequest> get filteredCertificates {
    var filtered = certificateRequests.toList();

    if (searchQuery.value.isNotEmpty) {
      final q = searchQuery.value.toLowerCase();
      filtered = filtered.where((cert) {
        return cert.customerName.toLowerCase().contains(q) ||
            cert.certificateNumber.toLowerCase().contains(q) ||
            cert.engineerName.toLowerCase().contains(q);
      }).toList();
    }

    // Feature flags control whether a user CAN create certain types,
    // but we should always show existing certificates if they exist in the DB.
    // So we don't strictly filter the list by enabled features here.

    if (filterType.value.isNotEmpty) {
      filtered = filtered
          .where((cert) => cert.certificateType == filterType.value)
          .toList();
    }

    if (filterStatus.value.isNotEmpty) {
      filtered = filtered
          .where((cert) => cert.status == filterStatus.value)
          .toList();
    }

    if (filterDateFrom.value != null) {
      final from = DateTime(
        filterDateFrom.value!.year,
        filterDateFrom.value!.month,
        filterDateFrom.value!.day,
      );
      filtered = filtered
          .where(
            (cert) =>
                cert.createdAt.isAfter(from) ||
                cert.createdAt.isAtSameMomentAs(from),
          )
          .toList();
    }

    if (filterDateTo.value != null) {
      final end = DateTime(
        filterDateTo.value!.year,
        filterDateTo.value!.month,
        filterDateTo.value!.day,
        23,
        59,
        59,
      );
      filtered = filtered
          .where(
            (cert) =>
                cert.createdAt.isBefore(end) ||
                cert.createdAt.isAtSameMomentAs(end),
          )
          .toList();
    }

    // Newest first
    filtered.sort((a, b) => b.createdAt.compareTo(a.createdAt));

    return filtered;
  }

  List<Map<String, String>> get availableCertificateTypes {
    final types = [
      {'key': 'cp12', 'label': 'CP12 Gas Safety'},
      {'key': 'service', 'label': 'Service Record'},
      {'key': 'breakdown', 'label': 'Breakdown Report'},
      {'key': 'warning', 'label': 'Warning Notice'},
      {'key': 'eic', 'label': 'EIC (New Cert)'},
      {'key': 'eicr', 'label': 'EICR'},
      {'key': 'meiwc', 'label': 'MEIWC'},
      {'key': 'pat', 'label': 'PAT Testing'},
      {'key': 'risk', 'label': 'Risk Assessment'},
      {'key': 'wasteTransfer', 'label': 'Waste Transfer Note'},
    ];

    return types.where((type) {
      final isWasteCert = type['key'] == 'wasteTransfer';
      final showWasteCert =
          wasteManagementEnabled.value &&
          (!certificatesEnabled.value || wasteManagementPackEnabled.value);
      if (isWasteCert) return showWasteCert;
      return certificatesEnabled.value;
    }).toList();
  }

  String? get pendingCertificateId => activeCertificateId.value;

  bool get isReadOnly {
    if (activeCertificateId.value == null) return false;
    final cert = certificateRequests.firstWhereOrNull(
      (c) => c.id == activeCertificateId.value,
    );
    // If not found (e.g. just created and syncing), default to false (editable)
    if (cert == null) return false;
    // Same as React: isEditable = certificate?.status === 'draft'
    return cert.status != CertificateStatus.draft;
  }

  // ── Step 1 – Certificate type selection ──────────────────────────────────────
  var selectedTypeKey = 'cp12'.obs;
  var certificateTypes = <Map<String, String>>[
    {
      'title': 'CP12 - Landlord Gas Safety',
      'description': 'Legal requirement for rental properties',
      'icon': '🔥',
      'key': 'cp12',
    },
    {
      'title': 'Service Record',
      'description': 'Gas appliance service and maintenance',
      'icon': '🔧',
      'key': 'service',
    },
    {
      'title': 'Breakdown Report',
      'description': 'Emergency call-outs and repairs',
      'icon': '⚠️',
      'key': 'breakdown',
    },
    {
      'title': 'Warning Notice',
      'description': 'Safety warning / defect notice',
      'icon': '🚨',
      'key': 'warning',
    },
    {
      'title': 'EIC Electrical Certificate',
      'description': 'Electrical Installation Certificate',
      'icon': '⚡',
      'key': 'eic',
    },
    {
      'title': 'EICR Electrical Report',
      'description': 'Electrical Installation Condition Report',
      'icon': '📋',
      'key': 'eicr',
    },
    {
      'title': 'MEIWC Minor Works',
      'description': 'Minor Electrical Works Certificate',
      'icon': '🪫',
      'key': 'meiwc',
    },
    {
      'title': 'PAT Testing',
      'description': 'Portable Appliance Testing',
      'icon': '🔌',
      'key': 'pat',
    },
    {
      'title': 'Risk Assessment',
      'description': 'Risk assessment report',
      'icon': '📋',
      'key': 'risk',
    },
    {
      'title': 'Waste Transfer Note',
      'description': 'Duty of care waste transfer note',
      'icon': '♻️',
      'key': 'wasteTransfer',
    },
  ].obs;

  List<Map<String, String>> get filteredCertificateTypes {
    return certificateTypes.where((type) {
      final isWasteCert = type['key'] == 'wasteTransfer';
      // Logic matching React: Pack Certs vs Waste Management
      final showWasteCert =
          wasteManagementEnabled.value &&
          (!certificatesEnabled.value || wasteManagementPackEnabled.value);

      if (isWasteCert) return showWasteCert;
      return certificatesEnabled.value;
    }).toList();
  }

  void selectType(String key) {
    selectedTypeKey.value = key;
    selectedTypeKey.refresh();
    update();
  }

  // ── Form Data ────────────────────────────────────────────────────────────────
  var formData = <String, dynamic>{}.obs;

  /// Incremented every time formData is bulk-replaced (load / reset).
  /// Use as a ValueKey on TextFormField to force a full rebuild with fresh initialValue.
  var formDataVersion = 0.obs;
  var applianceDetails = <ApplianceDetail>[].obs;
  var hazardDetails = <Map<String, dynamic>>[].obs;
  var serviceCheckDetails = <Map<String, dynamic>>[].obs;
  var safetyCheckDetails = <Map<String, dynamic>>[].obs;
  var circuitDetails = <Map<String, dynamic>>[].obs;
  var distributionBoardDetails = <Map<String, dynamic>>[].obs;

  var inspectionDate = DateTime.now().obs;
  var typeOfWork = RxnString('Service'); // Default to Service
  var isGasTightnessTestCarriedOut = false.obs;
  var isRemedialWorkRequired = false.obs;

  void updateFormField(String key, dynamic value) {
    formData[key] = value;
    formData.refresh();
    _runAutoCalculations();
  }

  Timer? _autoSaveTimer;

  void _triggerAutoSave() {
    if (isReadOnly) return;
    final certId = activeCertificateId.value;
    if (certId == null) return;

    _autoSaveTimer?.cancel();
    _autoSaveTimer = Timer(const Duration(seconds: 2), () async {
      try {
        final payload = buildCertificatePayload(
          status: CertificateStatus.draft,
        );
        await updateCertificate(certId, payload);
        debugPrint("Auto-saved draft successfully for $certId");
      } catch (e) {
        debugPrint("Auto-save failed: $e");
      }
    });
  }

  void _runAutoCalculations() {
    final type = selectedTypeKey.value;
    if (type == 'eic' || type == 'eicr') {
      _calculateEICRCondition();
    }
    _calculateNextInspectionDate();
    _triggerAutoSave();
  }

  void _calculateEICRCondition() {
    bool hasUnsatisfactory = circuitDetails.any(
      (c) =>
          ['c1', 'c2', 'fi'].contains(
            c['observationClassification']?.toString().toLowerCase(),
          ) ||
          [
            'c1',
            'c2',
            'fi',
          ].contains(c['observationCode']?.toString().toLowerCase()),
    );

    formData['overallCondition'] = hasUnsatisfactory
        ? 'Unsatisfactory'
        : 'Satisfactory';
    formData['assessmentSummary'] = hasUnsatisfactory
        ? 'One or more items classified as C1, C2 or FI were identified. The installation is considered UNSATISFACTORY and requires remedial action.'
        : 'No items classified as C1, C2 or FI were identified. The installation is considered satisfactory at the time of inspection.';
    formData.refresh();
  }

  void _calculateNextInspectionDate() {
    if (formData['inspectionDate'] != null &&
        formData['recommendedRetest'] != null) {
      try {
        final date = DateTime.parse(formData['inspectionDate']);
        final months =
            int.tryParse(formData['recommendedRetest'].toString()) ?? 0;
        if (months > 0) {
          // React uses addMonths from date-fns
          final nextDate = DateTime(date.year, date.month + months, date.day);
          formData['nextInspectionDate'] = nextDate.toIso8601String().split(
            'T',
          )[0];
        }
      } catch (e) {
        debugPrint("Error calculating next inspection: $e");
      }
    }
  }

  Future<void> copyLandlordFromJob() async {
    final cert = activeCertificateId.value != null
        ? certificateRequests.firstWhereOrNull(
            (c) => c.id == activeCertificateId.value,
          )
        : null;

    if (cert?.jobId == null) {
      AppSnackbar().show(
        title: 'Info',
        message: 'No job associated with this certificate',
        type: SnackType.info,
      );
      return;
    }

    try {
      isLoading.value = true;
      final jobDoc = await _firestore.collection('jobs').doc(cert!.jobId).get();
      if (jobDoc.exists) {
        final jobData = jobDoc.data()!;
        formData['hasLandlord'] = true;
        formData['landlordName'] = jobData['customerName'] ?? cert.customerName;
        formData['landlordAddress'] =
            jobData['location'] ?? cert.customerAddress;
        formData['landlordContactNumber'] =
            jobData['customerPhone'] ?? cert.customerPhone;
        formData['tenantName'] = '';
        formData.refresh();
        AppSnackbar().show(
          title: 'Success',
          message: 'Landlord details copied from job booking!',
          type: SnackType.success,
        );
      }
    } catch (e) {
      debugPrint("Error copying landlord details: $e");
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to copy landlord details',
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Generic Repeater Logic
  void addRepeaterItem(String repeaterId) {
    switch (repeaterId) {
      case 'appliances':
        applianceDetails.add(ApplianceDetail());
        break;
      case 'hazards':
        hazardDetails.add({'id': DateTime.now().millisecondsSinceEpoch});
        break;
      case 'serviceChecks':
        serviceCheckDetails.add({'id': DateTime.now().millisecondsSinceEpoch});
        break;
      case 'safetyChecks':
        safetyCheckDetails.add({'id': DateTime.now().millisecondsSinceEpoch});
        break;
      case 'circuits':
        circuitDetails.add({'id': DateTime.now().millisecondsSinceEpoch});
        break;
      case 'distributionBoards':
        distributionBoardDetails.add({
          'id': DateTime.now().millisecondsSinceEpoch,
        });
        break;
    }
    _runAutoCalculations();
  }

  void removeRepeaterItem(String repeaterId, int index) {
    switch (repeaterId) {
      case 'appliances':
        applianceDetails.removeAt(index);
        break;
      case 'hazards':
        hazardDetails.removeAt(index);
        break;
      case 'serviceChecks':
        serviceCheckDetails.removeAt(index);
        break;
      case 'safetyChecks':
        safetyCheckDetails.removeAt(index);
        break;
      case 'circuits':
        circuitDetails.removeAt(index);
        break;
      case 'distributionBoards':
        distributionBoardDetails.removeAt(index);
        break;
    }
    _runAutoCalculations();
  }

  void updateRepeaterField(
    String repeaterId,
    int index,
    String fieldId,
    dynamic value,
  ) {
    switch (repeaterId) {
      case 'hazards':
        hazardDetails[index][fieldId] = value;
        hazardDetails.refresh();
        break;
      case 'serviceChecks':
        serviceCheckDetails[index][fieldId] = value;
        serviceCheckDetails.refresh();
        break;
      case 'safetyChecks':
        safetyCheckDetails[index][fieldId] = value;
        safetyCheckDetails.refresh();
        break;
      case 'circuits':
        circuitDetails[index][fieldId] = value;
        circuitDetails.refresh();
        break;
      case 'distributionBoards':
        distributionBoardDetails[index][fieldId] = value;
        distributionBoardDetails.refresh();
        break;
    }
    _runAutoCalculations();
  }

  // CP12 / Gas Specific Fields
  var hasLandlord = false.obs;
  var nextInspectionDue = DateTime.now().add(const Duration(days: 365)).obs;

  // Landlord Details
  var landlordName = "".obs;
  var landlordAddress = "".obs;
  var landlordPhone = "".obs;
  var landlordEmail = "".obs;

  // Gas Installation Pipework
  var pipeworkVisualSatisfactory = true.obs;
  var pipeworkJointsSatisfactory = true.obs;

  // Meter Details
  var meterLocation = "".obs;
  var meterAccessibility = true.obs;
  var meterCaseSatisfactory = true.obs;
  var meterGovernorSatisfactory = true.obs;
  var meterBondingSatisfactory = true.obs;

  void addAppliance() => applianceDetails.add(ApplianceDetail());
  void removeAppliance(int index) => applianceDetails.removeAt(index);

  // ── Step 2 – Job / Customer selection ────────────────────────────────────────
  var isManualEntry = false.obs;
  var selectedJobIndex = (-1).obs;
  var selectedEngineerIndex = (-1).obs;
  var activeJobId = ''.obs;
  var activeCustomerId = ''.obs;
  var engineerName = ''.obs;

  // Manual entry controllers
  final nameController = TextEditingController();
  final addressController = TextEditingController();
  final postcodeController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();

  void setManualEntry(bool manual) => isManualEntry.value = manual;

  // ── PHASE 1: CREATE (Draft) ──────────────────────────────────────────────────

  bool get canProceedToStep3 {
    if (isManualEntry.value) {
      return nameController.text.trim().isNotEmpty &&
          addressController.text.trim().isNotEmpty &&
          emailController.text.trim().isNotEmpty &&
          postcodeController.text.trim().isNotEmpty &&
          phoneController.text.trim().isNotEmpty &&
          engineers.isNotEmpty &&
          selectedEngineerIndex.value >= 0 &&
          selectedEngineerIndex.value < engineers.length;
    } else {
      return jobs.isNotEmpty &&
          selectedJobIndex.value >= 0 &&
          selectedJobIndex.value < jobs.length &&
          engineers.isNotEmpty &&
          selectedEngineerIndex.value >= 0 &&
          selectedEngineerIndex.value < engineers.length;
    }
  }

  Future<bool> checkCustomerExists(String email) async {
    if (email.trim().isEmpty) return false;

    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return false;

    isLoading.value = true;
    try {
      final snapshot = await _firestore
          .collection('customers')
          .where('tenantId', isEqualTo: tenantId)
          .where('email', isEqualTo: email.trim().toLowerCase())
          .limit(1)
          .get();

      return snapshot.docs.isNotEmpty;
    } catch (e) {
      debugPrint("Error checking customer email: $e");
      return false;
    } finally {
      isLoading.value = false;
    }
  }

  Future<String?> createCertificateFromFlow() async {
    final typeKey = selectedTypeKey.value;

    String customerId = '';
    String customerName = '';
    String customerAddress = '';
    String customerPostcode = '';
    String customerPhone = '';
    String customerEmail = '';
    String? jobId;

    if (isManualEntry.value) {
      customerName = nameController.text;
      customerAddress = addressController.text;
      customerPostcode = postcodeController.text;
      customerPhone = phoneController.text;
      customerEmail = emailController.text;
    } else {
      final job = jobs[selectedJobIndex.value];
      customerId = job['customerId'] ?? '';
      customerName = job['customerName'] ?? '';
      customerAddress = job['location'] ?? '';
      customerPostcode = job['customerPostcode'] ?? job['postcode'] ?? '';
      customerPhone = job['customerPhone'] ?? job['phone'] ?? '';
      customerEmail = job['email'] ?? '';
      jobId = job['jobId'];

      // Populate controllers so autosave and saveDraft do not clear them
      nameController.text = customerName;
      addressController.text = customerAddress;
      postcodeController.text = customerPostcode;
      phoneController.text = customerPhone;
      emailController.text = customerEmail;
    }

    final engineer = engineers[selectedEngineerIndex.value];

    final certNumber =
        "DD-${typeKey.toUpperCase()}-${DateTime.now().year}-${(totalCertificates + 1).toString().padLeft(5, '0')}";

    if (typeKey == 'cp12') {
      formData['hasLandlord'] = true;
      formData['landlordName'] = customerName;
      formData['landlordAddress'] = customerAddress;
      formData['landlordContactNumber'] = customerPhone;
      formData['tenantName'] = '';
    }

    final certId = await createCertificate(
      certificateType: typeKey,
      certificateNumber: certNumber,
      customerId: customerId,
      customerName: customerName,
      customerAddress: customerAddress,
      customerPostcode: customerPostcode,
      customerPhone: customerPhone,
      customerEmail: customerEmail,
      jobId: jobId,
      engineerId: engineer['id'],
      engineerName: engineer['name'],
      engineerRegNumber: engineer['regNumber'] ?? '',
      engineerEmail: engineer['email'] ?? '',
    );

    activeCertificateId.value = certId;
    return certId;
  }

  // ── Lifecycle ─────────────────────────────────────────────────────────────────
  @override
  void onInit() {
    super.onInit();
    _fetchTenantFeatures();
    listenToCertificates();
    _listenToJobs();
    _listenToEngineers();

    // Add listeners for validation
    nameController.addListener(_onTextChanged);
    addressController.addListener(_onTextChanged);
    postcodeController.addListener(_onTextChanged);
    phoneController.addListener(_onTextChanged);
    emailController.addListener(_onTextChanged);

    // Auto-save listeners for deep updates
    ever(formData, (_) => _triggerAutoSave());
    ever(applianceDetails, (_) => _triggerAutoSave());
    ever(hazardDetails, (_) => _triggerAutoSave());
    ever(serviceCheckDetails, (_) => _triggerAutoSave());
    ever(safetyCheckDetails, (_) => _triggerAutoSave());
    ever(circuitDetails, (_) => _triggerAutoSave());
    ever(distributionBoardDetails, (_) => _triggerAutoSave());
  }

  void _onTextChanged() {
    update();
    selectedTypeKey.refresh();
    isManualEntry.refresh();
  }

  StreamSubscription? _tenantFeaturesSubscription;

  @override
  void onClose() {
    _certificatesSubscription?.cancel();
    _jobsSubscription?.cancel();
    _engineersSubscription?.cancel();
    _tenantFeaturesSubscription?.cancel();
    super.onClose();
  }

  void _fetchTenantFeatures() {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return;

    _tenantFeaturesSubscription = _firestore
        .collection('tenants')
        .doc(tenantId)
        .snapshots()
        .listen(
          (doc) {
            if (doc.exists && doc.data() != null) {
              final data = doc.data()!;
              isTrial.value = (data['planType']?.toString().toLowerCase() == 'trial') ||
                  (data['plan']?.toString().toLowerCase() == 'trial');
              final featuresInfo = data['features'] is Map
                  ? data['features']
                  : {};
              certificatesEnabled.value =
                  featuresInfo['certificatesEnabled'] ?? false;
              wasteManagementEnabled.value =
                  featuresInfo['wasteManagementEnabled'] ?? false;
              wasteManagementPackEnabled.value =
                  featuresInfo['wasteManagementPackEnabled'] ?? false;
            }
          },
          onError: (e) {
            debugPrint("Error listening to tenant features: $e");
          },
        );
  }

  void listenToCertificates() {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return;

    isLoading.value = true;
    _certificatesSubscription = _firestore
        .collection('certificates')
        .where('tenantId', isEqualTo: tenantId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen(
          (snapshot) {
            certificateRequests.value = snapshot.docs
                .map((doc) => CertificateRequest.fromFirestore(doc))
                .toList();
            isLoading.value = false;
          },
          onError: (e) {
            debugPrint("Error listening to certificates: $e");
            isLoading.value = false;
          },
        );
  }

  void _listenToJobs() {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return;

    _jobsSubscription = _firestore
        .collection('jobs')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen((snapshot) {
          jobs.value = snapshot.docs.map((doc) {
            final data = doc.data();
            return {
              'jobId': doc.id,
              'title': data['title'] ?? data['jobId'] ?? 'No Title',
              'customerId': data['customerId'] ?? '',
              'customerName': data['customerName'] ?? '',
              'location': data['customerAddress'] ?? '',
              'customerPostcode':
                  data['customerPostcode'] ?? data['postcode'] ?? '',
              'customerPhone': data['customerPhone'] ?? data['phone'] ?? '',
              'email': data['email'] ?? data['customerEmail'] ?? '',
            };
          }).toList();
        });
  }

  void _listenToEngineers() {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return;

    _engineersSubscription = _firestore
        .collection('users')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen(
          (snapshot) {
            engineers.value = snapshot.docs
                .map((doc) {
                  final data = doc.data();
                  return {
                    'id': doc.id,
                    'name': data['fullName'] ?? data['name'] ?? '',
                    'email': data['email'] ?? '',
                    'role': data['role'] ?? '',
                    'regNumber': data['regNumber'] ?? '',
                    'gasSafeNumber': data['gasSafeNumber'] ?? '',
                  };
                })
                .where((u) {
                  final role = u['role'].toString().toLowerCase();
                  return role == 'owner' || role == 'employee';
                })
                .toList();
          },
          onError: (e) {
            debugPrint("Error listening to engineers: $e");
          },
        );
  }

  void selectJob(int index) => selectedJobIndex.value = index;
  void selectEngineer(int index) => selectedEngineerIndex.value = index;
  void updateSearchQuery(String query) => searchQuery.value = query;
  void updateJobSearchQuery(String query) => jobSearchQuery.value = query;

  List getRepeaterItems(String id) {
    switch (id) {
      case 'appliances':
        return applianceDetails;
      case 'hazards':
        return hazardDetails;
      case 'circuits':
        return circuitDetails;
      case 'serviceChecks':
        return serviceCheckDetails;
      case 'safetyChecks':
        return safetyCheckDetails;
      case 'distributionBoards':
        return distributionBoardDetails;
      default:
        return [];
    }
  }

  Map<String, dynamic> buildSanitizedFormData() {
    final typeKey = selectedTypeKey.value;
    final schema = CertificateSchemaProvider.getSchema(typeKey);

    final Map<String, dynamic> cleanData = {};

    // 1. Collect all schema fields across regular, conditional, and post-repeater sections
    final List<CertificateField> allFields = [];
    if (schema.sections != null) {
      for (final s in schema.sections!) {
        allFields.addAll(s.fields);
      }
    }
    if (schema.conditionalSections != null) {
      for (final cs in schema.conditionalSections!) {
        allFields.addAll(cs.fields);
      }
    }
    if (schema.sectionsAfterRepeaters != null) {
      for (final s in schema.sectionsAfterRepeaters!) {
        allFields.addAll(s.fields);
      }
    }

    // 2. Normalize and sanitize each field based on its FieldType
    for (final field in allFields) {
      final val = formData[field.id];
      switch (field.type) {
        case FieldType.toggle:
          if (val is bool) {
            cleanData[field.id] = val;
          } else if (val != null) {
            final s = val.toString().toLowerCase().trim();
            cleanData[field.id] = (s == 'true' || s == 'yes' || s == '1');
          } else if (field.id == 'hasLandlord') {
            final lName = formData['landlordName']?.toString().trim();
            cleanData[field.id] = (lName != null && lName.isNotEmpty);
          } else if (field.defaultValue != null) {
            final d = field.defaultValue.toString().toLowerCase().trim();
            cleanData[field.id] =
                (field.defaultValue == true ||
                d == 'true' ||
                d == 'yes' ||
                d == '1');
          } else {
            cleanData[field.id] = false;
          }
          break;

        case FieldType.number:
          if (val is num) {
            cleanData[field.id] = val;
          } else if (val != null && val.toString().trim().isNotEmpty) {
            final s = val.toString().trim();
            final parsed = num.tryParse(s);
            cleanData[field.id] = parsed ?? s;
          } else {
            cleanData[field.id] = null;
          }
          break;

        case FieldType.date:
          if (val is DateTime) {
            cleanData[field.id] = _formatDate(val);
          } else if (val != null && val.toString().trim().isNotEmpty) {
            cleanData[field.id] = val.toString().trim();
          } else if (field.id == 'nextInspectionDate') {
            cleanData[field.id] = _formatDate(nextInspectionDue.value);
          } else if (field.id == 'inspectionDate') {
            cleanData[field.id] = _formatDate(inspectionDate.value);
          } else {
            cleanData[field.id] = '';
          }
          break;

        case FieldType.checkboxGroup:
          if (val is List) {
            cleanData[field.id] = val.map((e) => e.toString()).toList();
          } else if (val != null) {
            cleanData[field.id] = [val.toString()];
          } else {
            cleanData[field.id] = <String>[];
          }
          break;

        default:
          cleanData[field.id] = val?.toString().trim() ?? '';
          break;
      }
    }

    // 3. Preserve any extra keys from formData that weren't in schema directly
    formData.forEach((k, v) {
      if (!cleanData.containsKey(k)) {
        if (v is bool || v is num || v is List) {
          cleanData[k] = v;
        } else {
          cleanData[k] = v?.toString() ?? '';
        }
      }
    });

    // 4. Denormalize customer snapshot & engineer fields into formData (matching web contract)
    cleanData['customerName'] = nameController.text.trim();
    cleanData['customerAddress'] = addressController.text.trim();
    cleanData['customerPostcode'] = postcodeController.text.trim();
    cleanData['customerPhone'] = phoneController.text.trim();
    cleanData['customerEmail'] = emailController.text.trim();

    cleanData['inspectionDate'] = _formatDate(inspectionDate.value);
    cleanData['nextInspectionDate'] = _formatDate(nextInspectionDue.value);

    // Engineer info
    final user = _auth.currentUser;
    if (selectedEngineerIndex.value >= 0 &&
        selectedEngineerIndex.value < engineers.length) {
      final eng = engineers[selectedEngineerIndex.value];
      cleanData['engineerName'] = eng['name'] ?? '';
      cleanData['engineerRegNumber'] = eng['regNumber'] ?? '';
      cleanData['engineerEmail'] = eng['email'] ?? '';
      cleanData['gasSafeNumber'] =
          eng['gasSafeNumber'] ?? eng['regNumber'] ?? '';
    } else {
      cleanData['engineerName'] =
          cleanData['engineerName']?.toString().isNotEmpty == true
          ? cleanData['engineerName']
          : (user?.displayName ?? '');
      cleanData['engineerRegNumber'] = cleanData['engineerRegNumber'] ?? '';
      cleanData['engineerEmail'] =
          cleanData['engineerEmail']?.toString().isNotEmpty == true
          ? cleanData['engineerEmail']
          : (user?.email ?? '');
      cleanData['gasSafeNumber'] = cleanData['gasSafeNumber'] ?? '';
    }

    return cleanData;
  }

  Map<String, dynamic> buildCertificatePayload({
    required String status,
    String? completionScenario,
    Map<String, dynamic>? signatures,
    bool isCreate = false,
    String? certificateNumberOverride,
    String? certificateTypeOverride,
  }) {
    final tenantId = AppPreferences.getTenantId() ?? '';
    final user = _auth.currentUser;
    final typeKey = certificateTypeOverride ?? selectedTypeKey.value;
    final currentCert = certificateRequests.firstWhereOrNull(
      (c) => c.id == activeCertificateId.value,
    );

    String engId = user?.uid ?? '';
    String engName = user?.displayName ?? '';
    String engReg = '';
    String engEmail = user?.email ?? '';
    String gasSafe = '';

    if (selectedEngineerIndex.value >= 0 &&
        selectedEngineerIndex.value < engineers.length) {
      final eng = engineers[selectedEngineerIndex.value];
      engId = eng['id'] ?? engId;
      engName = eng['name'] ?? engName;
      engReg = eng['regNumber'] ?? '';
      engEmail = eng['email'] ?? engEmail;
      gasSafe = eng['gasSafeNumber'] ?? eng['regNumber'] ?? '';
    } else if (currentCert != null) {
      engId = currentCert.engineerId.isNotEmpty
          ? currentCert.engineerId
          : engId;
      engName = currentCert.engineerName.isNotEmpty
          ? currentCert.engineerName
          : engName;
      engReg = currentCert.engineerRegNumber;
      engEmail = currentCert.engineerEmail;
      gasSafe = currentCert.gasSafeNumber;
    }

    final sanitizedFormData = buildSanitizedFormData();

    final String? cId = activeCustomerId.value.isNotEmpty
        ? activeCustomerId.value
        : (currentCert?.customerId?.isNotEmpty == true
              ? currentCert!.customerId
              : null);
    final String? jId = activeJobId.value.isNotEmpty
        ? activeJobId.value
        : (currentCert?.jobId?.isNotEmpty == true ? currentCert!.jobId : null);

    final String certNum =
        certificateNumberOverride ??
        currentCert?.certificateNumber ??
        "DD-${typeKey.toUpperCase()}-${DateTime.now().year}-${(totalCertificates + 1).toString().padLeft(5, '0')}";

    final payload = <String, dynamic>{
      'tenantId': tenantId,
      'certificateType': typeKey,
      'certificateNumber': certNum,
      'status': status,
      'customerId': cId,
      'jobId': jId,
      'customerName': nameController.text.trim(),
      'customerAddress': addressController.text.trim(),
      'customerPostcode': postcodeController.text.trim(),
      'customerPhone': phoneController.text.trim(),
      'customerEmail': emailController.text.trim(),
      'engineerId': engId,
      'engineerName': engName,
      'engineerRegNumber': engReg,
      'engineerEmail': engEmail,
      'gasSafeNumber': gasSafe,
      'formData': sanitizedFormData,
      'appliances': applianceDetails.map((a) => a.toMap()).toList(),
      'hazards': hazardDetails.toList(),
      'serviceChecks': serviceCheckDetails.toList(),
      'safetyChecks': safetyCheckDetails.toList(),
      'circuits': circuitDetails.toList(),
      'distributionBoards': distributionBoardDetails.toList(),
      'inspectionDate': _formatDate(inspectionDate.value),
      'nextInspectionDate': _formatDate(nextInspectionDue.value),
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (completionScenario != null) {
      payload['completionScenario'] = completionScenario;
    }

    if (signatures != null) {
      payload['signatures'] = signatures;
    }

    if (status == CertificateStatus.completed) {
      payload['completedAt'] = FieldValue.serverTimestamp();
    }

    if (isCreate) {
      payload['pdfUrl'] = null;
      payload['pdfGenerated'] = false;
      payload['emailSent'] = false;
      payload['emailSentAt'] = null;
      payload['createdAt'] = FieldValue.serverTimestamp();
      payload['signatures'] = {'engineer': null, 'customer': null};
    }

    return payload;
  }

  bool _evaluateShowIf(dynamic showIf, Map<String, dynamic> data) {
    if (showIf == null) return true;
    if (showIf is! Map<String, dynamic>) return true;

    if (showIf.containsKey('conditions')) {
      final conditions = showIf['conditions'] as List;
      final op = (showIf['operator']?.toString() ?? 'AND').toUpperCase();
      if (op == 'OR') {
        return conditions.any((c) => _evaluateShowIf(c, data));
      } else {
        return conditions.every((c) => _evaluateShowIf(c, data));
      }
    }

    if (showIf.containsKey('notIn')) {
      final fieldVal = data[showIf['field']]?.toString();
      final notInList =
          (showIf['notIn'] as List).map((e) => e.toString()).toList();
      return !notInList.contains(fieldVal);
    }

    if (showIf.containsKey('field') && showIf.containsKey('value')) {
      final raw = data[showIf['field']];
      final expected = showIf['value'];
      if (expected is bool) {
        final rawBool =
            raw == true ||
            raw?.toString().toLowerCase() == 'true' ||
            raw?.toString().toLowerCase() == 'yes';
        return rawBool == expected;
      }
      return raw?.toString().toLowerCase() ==
          expected?.toString().toLowerCase();
    }

    return true;
  }

  ({bool isValid, String? errorMessage}) validateCertificateForm([
    String? typeOverride,
  ]) {
    final typeKey = typeOverride ?? selectedTypeKey.value;
    final schema = CertificateSchemaProvider.getSchema(typeKey);

    // 1. Customer Details (Must have name and address)
    if (nameController.text.trim().isEmpty) {
      return (isValid: false, errorMessage: 'Customer name is required.');
    }
    if (addressController.text.trim().isEmpty) {
      return (isValid: false, errorMessage: 'Customer address is required.');
    }

    // 2. Initial Sections (Testing details, etc.)
    if (schema.sections != null) {
      for (final s in schema.sections!) {
        for (final f in s.fields) {
          if (f.required && f.type != FieldType.toggle) {
            if (f.showIf != null && !_evaluateShowIf(f.showIf, formData)) {
              continue;
            }
            final v = formData[f.id];
            if (v == null || v.toString().trim().isEmpty) {
              return (isValid: false, errorMessage: '${f.label} is required.');
            }
          }
        }
      }
    }

    // 3. Validate Repeaters (minItems and required item fields)
    if (schema.repeaters != null) {
      for (final repeater in schema.repeaters!) {
        final List items = getRepeaterItems(repeater.id);
        if (repeater.minItems > 0 && items.length < repeater.minItems) {
          return (
            isValid: false,
            errorMessage:
                'Please add at least ${repeater.minItems} ${repeater.title.toLowerCase()}.',
          );
        }

        // A. Repeaters with flat fields (e.g. PAT tested appliances, circuits, hazards):
        if (repeater.fields != null && repeater.subsections == null) {
          for (int i = 0; i < items.length; i++) {
            final item = items[i];
            final itemNum = i + 1;
            for (final f in repeater.fields!) {
              if (!f.required || f.type == FieldType.toggle) continue;

              // Check showIf if specified
              if (f.showIf != null) {
                final bool isVisible;
                if (item is ApplianceDetail) {
                  isVisible = _evaluateShowIf(
                    f.showIf,
                    item.values.map((k, v) => MapEntry(k, v.value)),
                  );
                } else if (item is Map<String, dynamic>) {
                  isVisible = _evaluateShowIf(f.showIf, item);
                } else {
                  isVisible = true;
                }
                if (!isVisible) continue;
              }

              String val = '';
              if (item is ApplianceDetail) {
                val = item.values[f.id]?.value ?? '';
                if (val.trim().isEmpty) {
                  if (f.id == 'equipmentType' || f.id == 'applianceType') {
                    val = item.values['equipmentType']?.value ??
                        item.values['applianceType']?.value ??
                        item.applianceType.value;
                  } else if (f.id == 'location') {
                    val = item.location.value;
                  }
                }
              } else if (item is Map<String, dynamic>) {
                val = item[f.id]?.toString() ?? '';
              }

              if (val.trim().isEmpty) {
                return (
                  isValid: false,
                  errorMessage:
                      '${repeater.title} #$itemNum ${f.label.toLowerCase()} is required.',
                );
              }
            }
          }
        } else if (repeater.id == 'appliances' && repeater.subsections != null) {
          // B. Multi-section appliances (Gas Safety / CP12):
          for (int i = 0; i < applianceDetails.length; i++) {
            final app = applianceDetails[i];
            final appNum = i + 1;
            final aType =
                app.values['applianceType']?.value ??
                app.values['equipmentType']?.value ??
                app.applianceType.value;
            if (aType.trim().isEmpty) {
              return (
                isValid: false,
                errorMessage: 'Appliance #$appNum type is required.',
              );
            }
            final aLoc = app.values['location']?.value ?? app.location.value;
            if (aLoc.trim().isEmpty) {
              return (
                isValid: false,
                errorMessage: 'Appliance #$appNum location is required.',
              );
            }
            final aMake = app.values['make']?.value ?? app.make.value;
            if (aMake.trim().isEmpty) {
              return (
                isValid: false,
                errorMessage: 'Appliance #$appNum make is required.',
              );
            }

            // If unsafe, must have defects & action
            final safe = app.getBool('applianceSafeToUse', true);
            if (!safe) {
              final defects =
                  app.values['defectsIdentified']?.value ??
                  app.defectsIdentified.value;
              if (defects.trim().isEmpty) {
                return (
                  isValid: false,
                  errorMessage:
                      'Defects must be identified for unsafe Appliance #$appNum.',
                );
              }
              final action =
                  app.values['actionTaken']?.value ?? app.actionTaken.value;
              if (action.trim().isEmpty) {
                return (
                  isValid: false,
                  errorMessage:
                      'Remedial action must be specified for unsafe Appliance #$appNum.',
                );
              }
            }
          }
        } else if (repeater.subsections != null) {
          for (int i = 0; i < items.length; i++) {
            final item = items[i];
            final itemNum = i + 1;
            for (final sub in repeater.subsections!) {
              for (final f in sub.fields) {
                if (!f.required || f.type == FieldType.toggle) continue;
                String val = '';
                if (item is Map<String, dynamic>) {
                  val = item[f.id]?.toString() ?? '';
                }
                if (val.trim().isEmpty) {
                  return (
                    isValid: false,
                    errorMessage:
                        '${repeater.title} #$itemNum ${f.label.toLowerCase()} is required.',
                  );
                }
              }
            }
          }
        }
      }
    }

    // 4. Conditional Sections
    if (schema.conditionalSections != null) {
      for (final cs in schema.conditionalSections!) {
        final triggerVal = formData[cs.triggeredBy];
        bool isTriggered = false;
        if (cs.triggerValue is bool) {
          if (triggerVal is bool) {
            isTriggered = triggerVal == cs.triggerValue;
          } else if (triggerVal != null) {
            isTriggered =
                (triggerVal.toString().toLowerCase() == 'true') ==
                cs.triggerValue;
          } else if (cs.triggeredBy == 'hasLandlord') {
            final lName = formData['landlordName']?.toString().trim();
            isTriggered = (lName != null && lName.isNotEmpty);
          }
        } else {
          isTriggered =
              triggerVal?.toString().trim() ==
              cs.triggerValue?.toString().trim();
        }

        if (isTriggered) {
          for (final f in cs.fields) {
            if (f.required) {
              final v = formData[f.id];
              if (f.type == FieldType.toggle) {
                // Toggles are valid whether true or false!
                continue;
              }
              if (v == null || v.toString().trim().isEmpty) {
                return (
                  isValid: false,
                  errorMessage: '${f.label} is required.',
                );
              }
            }
          }
        }
      }
    }

    // 5. Type-specific critical fields (e.g. CP12 gas safety checks)
    if (typeKey == 'cp12') {
      final gasTightness =
          formData['gasTightnessTestValue']?.toString().trim() ?? '';
      final ttFinal = formData['ttFinalValue']?.toString().trim() ?? '';
      if (gasTightness.isEmpty || ttFinal.isEmpty) {
        return (
          isValid: false,
          errorMessage:
              'Please enter Gas tightness test value and TT Final Value.',
        );
      }
    }

    // 6. Sections after repeaters (e.g. Gas safety checks, General, Further Work)
    if (schema.sectionsAfterRepeaters != null) {
      for (final s in schema.sectionsAfterRepeaters!) {
        for (final f in s.fields) {
          if (f.required && f.type != FieldType.toggle) {
            if (f.showIf != null && !_evaluateShowIf(f.showIf, formData)) {
              continue;
            }
            final v = formData[f.id];
            if (v == null || v.toString().trim().isEmpty) {
              return (isValid: false, errorMessage: '${f.label} is required.');
            }
          }
        }
      }
    }

    return (isValid: true, errorMessage: null);
  }

  Future<String?> createCertificate({
    required String certificateType,
    required String certificateNumber,
    required String customerId,
    required String customerName,
    required String customerAddress,
    required String customerPostcode,
    required String customerPhone,
    required String customerEmail,
    String? jobId,
    String? engineerId,
    String? engineerName,
    String? engineerRegNumber,
    String? engineerEmail,
  }) async {
    try {
      final tenantId = AppPreferences.getTenantId();
      final user = _auth.currentUser;
      if (tenantId == null || user == null) return null;

      activeCustomerId.value = customerId;
      activeJobId.value = jobId ?? '';

      final docRef = _firestore.collection('certificates').doc();
      final payload = buildCertificatePayload(
        status: CertificateStatus.draft,
        isCreate: true,
        certificateNumberOverride: certificateNumber,
        certificateTypeOverride: certificateType,
      );

      await docRef.set(payload);

      return docRef.id;
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to create certificate: $e',
        type: SnackType.error,
      );
      return null;
    }
  }

  Future<void> updateCertificate(
    String certId,
    Map<String, dynamic> data,
  ) async {
    try {
      await _firestore.collection('certificates').doc(certId).update({
        ...data,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint("Error updating certificate: $e");
      rethrow;
    }
  }

  Future<void> saveCertificateData(String certId) async {
    _autoSaveTimer?.cancel();
    final payload = buildCertificatePayload(status: CertificateStatus.draft);
    await updateCertificate(certId, payload);
  }

  Future<void> saveCertificateDraft(String certId) async {
    try {
      isLoading.value = true;
      await saveCertificateData(certId);
      AppSnackbar().show(
        title: 'Success',
        message: 'Draft saved successfully',
        type: SnackType.success,
      );
      if (Get.context != null) {
        Navigator.of(Get.context!).pop();
      }
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to save draft: $e',
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> completeCertificateOnSite({
    required String certId,
    required String engineerSigBase64,
    required String customerSigBase64,
  }) async {
    _autoSaveTimer?.cancel();
    final todayStr = _formatDate(DateTime.now());
    final cert = certificateRequests.firstWhereOrNull((c) => c.id == certId);

    final engSigClean = engineerSigBase64.startsWith('data:')
        ? engineerSigBase64
        : (engineerSigBase64.isNotEmpty
              ? 'data:image/png;base64,$engineerSigBase64'
              : '');
    final custSigClean = customerSigBase64.startsWith('data:')
        ? customerSigBase64
        : (customerSigBase64.isNotEmpty
              ? 'data:image/png;base64,$customerSigBase64'
              : '');

    final signatures = {
      'engineer': {
        'signature': engSigClean,
        'name': cert?.engineerSignature?.name.isNotEmpty == true
            ? cert!.engineerSignature!.name
            : (cert?.engineerName.isNotEmpty == true
                  ? cert!.engineerName
                  : 'Engineer'),
        'date': cert?.engineerSignature?.date.isNotEmpty == true
            ? cert!.engineerSignature!.date
            : todayStr,
        'timestamp': FieldValue.serverTimestamp(),
      },
      'customer': {
        'signature': custSigClean,
        'name': nameController.text.trim().isNotEmpty
            ? nameController.text.trim()
            : (cert?.customerName.isNotEmpty == true
                  ? cert!.customerName
                  : 'Customer'),
        'date': todayStr,
        'timestamp': FieldValue.serverTimestamp(),
      },
    };

    final payload = buildCertificatePayload(
      status: CertificateStatus.completed,
      completionScenario: CompletionScenario.bothOnSite,
      signatures: signatures,
    );

    await _firestore.collection('certificates').doc(certId).update(payload);
  }

  Future<void> completeCertificate(String certId) async {
    try {
      final cert = certificateRequests.firstWhereOrNull((c) => c.id == certId);
      final payload = buildCertificatePayload(
        status: CertificateStatus.completed,
        completionScenario: CompletionScenario.bothOnSite,
        signatures: {
          'engineer': cert?.engineerSignature?.toMap(),
          'customer': cert?.customerSignature?.toMap(),
        },
      );
      await _firestore.collection('certificates').doc(certId).update(payload);
      AppSnackbar().show(
        title: 'Success',
        message: 'Certificate marked as completed',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to update certificate: $e',
        type: SnackType.error,
      );
    }
  }

  void showSignatureSheet(String certId) {
    activeCertificateId.value = certId;
    Get.bottomSheet(
      const SignatureConfirmationSheet(),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  void viewDetails(String certId) {
    activeCertificateId.value = certId;
    final cert = certificateRequests.firstWhereOrNull((c) => c.id == certId);
    if (cert == null) return;

    loadCertificateData(cert);
    Get.toNamed(Routes.certificateForm);
  }

  Future<void> updateCustomerDetails({
    required String name,
    required String address,
    required String postcode,
    required String phone,
    required String email,
  }) async {
    nameController.text = name;
    addressController.text = address;
    postcodeController.text = postcode;
    phoneController.text = phone;
    emailController.text = email;

    final certId = activeCertificateId.value;
    if (certId != null) {
      final webFormData = Map<String, dynamic>.from(formData);
      webFormData['customerName'] = name;
      webFormData['customerAddress'] = address;
      webFormData['customerPhone'] = phone;
      webFormData['customerEmail'] = email;

      await updateCertificate(certId, {
        'customerName': name,
        'customerAddress': address,
        'customerPostcode': postcode,
        'customerPhone': phone,
        'customerEmail': email,
        'formData': webFormData,
      });
    }
  }

  void loadCertificateData(CertificateRequest cert) {
    formData.clear();
    applianceDetails.clear();
    hazardDetails.clear();
    serviceCheckDetails.clear();
    safetyCheckDetails.clear();
    circuitDetails.clear();
    distributionBoardDetails.clear();

    activeCertificateId.value = cert.id;
    activeJobId.value = cert.jobId ?? '';
    activeCustomerId.value = cert.customerId ?? '';
    engineerName.value = cert.engineerName;

    formData.assignAll(cert.formData);

    // Populate controllers for editing
    nameController.text = cert.customerName;
    addressController.text = cert.customerAddress;
    postcodeController.text = cert.customerPostcode;
    phoneController.text = cert.customerPhone;
    emailController.text = cert.customerEmail;

    // Auto-fill CP12 landlord details at creation time if not already filled
    if (cert.status == 'draft' && cert.certificateType == 'cp12') {
      final landlordName = formData['landlordName'];
      if (landlordName == null || landlordName.toString().trim().isEmpty) {
        formData['hasLandlord'] = true;
        formData['landlordName'] = cert.customerName;
        formData['landlordAddress'] = cert.customerAddress;
        formData['landlordContactNumber'] = cert.customerPhone;
        formData['tenantName'] = '';
      }
    }

    formDataVersion.value++;

    for (var appMap in cert.appliances) {
      applianceDetails.add(ApplianceDetail.fromMap(appMap));
    }

    hazardDetails.assignAll(cert.hazards);
    serviceCheckDetails.assignAll(cert.serviceChecks);
    safetyCheckDetails.assignAll(cert.safetyChecks);
    circuitDetails.assignAll(cert.circuits);
    distributionBoardDetails.assignAll(cert.distributionBoards);

    if (cert.inspectionDate.isNotEmpty) {
      try {
        inspectionDate.value = DateTime.parse(cert.inspectionDate);
      } catch (_) {}
    }

    selectedTypeKey.value = cert.certificateType;

    formData.refresh();
  }

  Future<void> deleteCertificate(String certId) async {
    try {
      final bool? confirm = await Get.dialog<bool>(
        const DeleteCertificateDialog(),
        barrierDismissible: true,
      );

      if (confirm == true) {
        await _firestore.collection('certificates').doc(certId).delete();
        AppSnackbar().show(
          title: 'Success',
          message: 'Certificate deleted successfully',
          type: SnackType.success,
        );
      }
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to delete certificate: $e',
        type: SnackType.error,
      );
    }
  }

  String _formatDate(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> generateCertificatePDF(
    String certId, {
    bool forView = false,
    bool forDownload = false,
  }) async {
    if (generatingPdfIds.contains(certId)) return;
    generatingPdfIds.add(certId);
    if (forView) viewingPdfIds.add(certId);
    if (forDownload) downloadingPdfIds.add(certId);

    try {
      CertificateRequest? cert = certificateRequests.firstWhereOrNull(
        (c) => c.id == certId,
      );
      if (cert == null) {
        final doc = await _firestore
            .collection('certificates')
            .doc(certId)
            .get();
        if (doc.exists) {
          cert = CertificateRequest.fromFirestore(doc);
        }
      }

      if (cert == null) {
        AppSnackbar().show(
          title: 'Error',
          message: 'Certificate not found',
          type: SnackType.error,
        );
        return;
      }

      String? pdfUrl = cert.pdfUrl;
      File? localFile;
      Uint8List? pdfBytes;

      // 1. Try Cloud Function first if not already generated
      if (pdfUrl == null || pdfUrl.isEmpty) {
        try {
          final callable = FirebaseFunctions.instanceFor(
            region: 'us-central1',
          ).httpsCallable('generateCertificatePDF');
          await callable.call({
            'certificateId': certId,
            'tenantId': cert.tenantId.isNotEmpty
                ? cert.tenantId
                : (AppPreferences.getTenantId() ?? ''),
          });

          // Check if document was updated with pdfUrl
          final updatedDoc = await _firestore
              .collection('certificates')
              .doc(certId)
              .get();
          if (updatedDoc.exists) {
            final updatedCert = CertificateRequest.fromFirestore(updatedDoc);
            _syncCertificate(updatedCert);
            pdfUrl = updatedCert.pdfUrl;
            cert = updatedCert;
          }
        } catch (cloudErr) {
          debugPrint(
            "Cloud function generateCertificatePDF error: $cloudErr. Falling back to local generation.",
          );
        }
      }

      // 2. Fallback: generate PDF locally if Cloud Function didn't set pdfUrl
      if (pdfUrl == null || pdfUrl.isEmpty) {
        final result = await CertificatePdfService.generateCertificatePdf(
          cert!,
        );
        localFile = result.file;
        pdfBytes = result.bytes;
        pdfUrl = result.downloadUrl;

        // Re-fetch or update local state
        final updatedDoc = await _firestore
            .collection('certificates')
            .doc(certId)
            .get();
        if (updatedDoc.exists) {
          final updatedCert = CertificateRequest.fromFirestore(updatedDoc);
          _syncCertificate(updatedCert);
          cert = updatedCert;
        }
      }

      AppSnackbar().show(
        title: 'Success',
        message: 'PDF generated successfully!',
        type: SnackType.success,
      );

      // 3. Handle forView / forDownload
      final currentCert = cert!;
      if (forView) {
        if (pdfUrl != null && pdfUrl.isNotEmpty) {
          await openPdfUrl(pdfUrl);
        } else if (localFile != null) {
          await Share.shareXFiles([
            XFile(localFile.path, mimeType: 'application/pdf'),
          ], subject: '${currentCert.certificateNumber}.pdf');
        }
      } else if (forDownload) {
        await downloadCertificatePdf(currentCert, preloadedBytes: pdfBytes);
      }
    } catch (e) {
      debugPrint("Error generating PDF: $e");
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to generate PDF. Please try again.',
        type: SnackType.error,
      );
    } finally {
      generatingPdfIds.remove(certId);
      viewingPdfIds.remove(certId);
      downloadingPdfIds.remove(certId);
    }
  }

  void _syncCertificate(CertificateRequest updated) {
    final idx = certificateRequests.indexWhere((c) => c.id == updated.id);
    if (idx != -1) {
      certificateRequests[idx] = updated;
    } else {
      certificateRequests.add(updated);
    }
  }

  Future<void> downloadCertificatePdf(
    CertificateRequest cert, {
    Uint8List? preloadedBytes,
  }) async {
    final alreadyDownloading = downloadingPdfIds.contains(cert.id);
    if (alreadyDownloading && preloadedBytes == null) return;
    if (!alreadyDownloading) {
      downloadingPdfIds.add(cert.id);
    }
    try {
      Uint8List? bytes = preloadedBytes;
      if (bytes == null && cert.pdfUrl != null && cert.pdfUrl!.isNotEmpty) {
        try {
          final res = await http.get(Uri.parse(cert.pdfUrl!));
          if (res.statusCode == 200) {
            bytes = res.bodyBytes;
          }
        } catch (e) {
          debugPrint("Failed to download PDF bytes from URL: $e");
        }
      }

      File? localFile;
      if (bytes == null) {
        final result = await CertificatePdfService.generateCertificatePdf(cert);
        bytes = result.bytes;
        localFile = result.file;
      }

      final fileName =
          '${cert.certificateNumber.replaceAll(RegExp(r'[^\w\-]'), '_')}.pdf';

      bool saved = false;
      try {
        final resultPath = await FilePicker.platform.saveFile(
          fileName: fileName,
          type: FileType.custom,
          allowedExtensions: ['pdf'],
          bytes: bytes,
        );
        if (resultPath != null) {
          saved = true;
        }
      } catch (pickerErr) {
        debugPrint("FilePicker saveFile error: $pickerErr");
      }

      if (!saved) {
        if (localFile == null) {
          final tempDir = await getTemporaryDirectory();
          localFile = File('${tempDir.path}/$fileName');
          await localFile.writeAsBytes(bytes, flush: true);
        }
        await Share.shareXFiles([
          XFile(localFile.path, mimeType: 'application/pdf'),
        ], subject: fileName);
      } else {
        AppSnackbar().show(
          title: 'Success',
          message: 'Certificate downloaded successfully!',
          type: SnackType.success,
        );
      }
    } catch (e) {
      debugPrint("Download PDF error: $e");
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to download certificate. Please try again.',
        type: SnackType.error,
      );
    } finally {
      downloadingPdfIds.remove(cert.id);
    }
  }

  Future<void> sendCertificateEmail(String certId) async {
    final cert = certificateRequests.firstWhereOrNull((c) => c.id == certId);
    if (cert == null) return;

    if (cert.pdfUrl == null || cert.pdfUrl!.isEmpty) {
      await generateCertificatePDF(certId);
      final refreshed = certificateRequests.firstWhereOrNull(
        (c) => c.id == certId,
      );
      if (refreshed == null ||
          refreshed.pdfUrl == null ||
          refreshed.pdfUrl!.isEmpty) {
        AppSnackbar().show(
          title: 'Notice',
          message: 'Certificate PDF must be generated before sending',
          type: SnackType.warning,
        );
        return;
      }
    }

    if (!cert.isEngineerSigned || !cert.isCustomerSigned) {
      AppSnackbar().show(
        title: 'Validation Error',
        message:
            'Certificate must have both engineer and customer signatures before sending.',
        type: SnackType.error,
      );
      return;
    }

    if (sendingEmailIds.contains(certId)) return;

    // Check for missing email
    String email = cert.customerEmail;
    if (email.isEmpty && cert.customerId != null) {
      // Try to fetch from customer document if missing
      try {
        final custDoc = await _firestore
            .collection('customers')
            .doc(cert.customerId)
            .get();
        if (custDoc.exists) {
          final custData = custDoc.data() as Map<String, dynamic>;
          email = custData['email'] ?? '';
          if (email.isNotEmpty) {
            // Update certificate with recovered email
            await _firestore.collection('certificates').doc(certId).update({
              'customerEmail': email,
            });
          }
        }
      } catch (e) {
        debugPrint("Error recovering email: $e");
      }
    }

    if (email.isEmpty) {
      // Still no email, prompt user
      final TextEditingController emailController = TextEditingController();
      final bool? confirmed = await Get.dialog<bool>(
        AlertDialog(
          title: const Text('Missing Customer Email'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Please enter the email address where you want to send this certificate.',
              ),
              const SizedBox(height: 16),
              TextField(
                controller: emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email Address',
                  hintText: 'customer@example.com',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Get.back(result: false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (GetUtils.isEmail(emailController.text.trim())) {
                  Get.back(result: true);
                } else {
                  AppSnackbar().show(
                    title: 'Invalid Email',
                    message: 'Please enter a valid email address',
                    type: SnackType.error,
                  );
                }
              },
              child: const Text('Send'),
            ),
          ],
        ),
      );

      if (confirmed == true && emailController.text.trim().isNotEmpty) {
        email = emailController.text.trim();
        // Update certificate with new email
        await _firestore.collection('certificates').doc(certId).update({
          'customerEmail': email,
        });
      } else {
        return;
      }
    }

    sendingEmailIds.add(certId);
    try {
      final callable = FirebaseFunctions.instanceFor(
        region: 'us-central1',
      ).httpsCallable('sendCertificateEmail');
      await callable.call({
        'certificateId': certId,
        'tenantId': cert.tenantId.isNotEmpty
            ? cert.tenantId
            : (AppPreferences.getTenantId() ?? ''),
        'customerEmail': email,
      });
      AppSnackbar().show(
        title: 'Success',
        message: 'Certificate sent successfully!',
        type: SnackType.success,
      );
    } catch (e) {
      log(e.toString());
      debugPrint("Error sending certificate: $e");
      String cleanMessage = 'Failed to send certificate. Please try again.';
      if (e is FirebaseFunctionsException) {
        if (e.code == 'not-found') {
          cleanMessage = 'Certificate or customer email not found.';
        } else if (e.code == 'unauthenticated' ||
            e.code == 'permission-denied') {
          cleanMessage = 'Permission denied. Please log in again.';
        } else if (e.code == 'invalid-argument') {
          cleanMessage = 'Invalid email address or certificate details.';
        } else if (e.message != null &&
            e.message!.isNotEmpty &&
            !e.message!.contains('\n') &&
            e.message != 'INTERNAL') {
          cleanMessage = e.message!;
        }
      }
      AppSnackbar().show(
        title: 'Error',
        message: cleanMessage,
        type: SnackType.error,
      );
    } finally {
      sendingEmailIds.remove(certId);
    }
  }

  Future<void> openPdfUrl(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Invalid PDF URL',
        type: SnackType.error,
      );
      return;
    }
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        final launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
        if (!launched) {
          AppSnackbar().show(
            title: 'Error',
            message: 'Could not open PDF viewer',
            type: SnackType.error,
          );
        }
      }
    } catch (e) {
      debugPrint("Error launching URL: $e");
      try {
        await launchUrl(uri, mode: LaunchMode.platformDefault);
      } catch (_) {
        AppSnackbar().show(
          title: 'Error',
          message: 'Could not open PDF viewer. Please try again.',
          type: SnackType.error,
        );
      }
    }
  }
}
