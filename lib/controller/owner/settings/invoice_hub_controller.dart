import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:day_done/configure/api_config.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/controller/owner/settings/settings_controller.dart';
import 'package:day_done/model/invoice_model.dart';
import 'package:day_done/model/xero_sync_state.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/services/secure_storage_service.dart';
import 'package:day_done/services/xero_service.dart';
import 'package:day_done/views/job/widget/dialogs/sending_invoice_progress_dialog.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

class CustomerJobGroup {
  final String customerId;
  final String customerName;
  final String email;
  final String phone;
  final List<Map<String, dynamic>> pendingJobs;
  final List<Map<String, dynamic>> sentJobs;
  final double
  totalUnpaid; // Sum of unpaid amounts for ALL jobs (pending + sent but unpaid)
  final double totalPending;
  final double totalSent;
  final RxBool isExpanded;

  CustomerJobGroup({
    required this.customerId,
    required this.customerName,
    required this.email,
    required this.phone,
    required this.pendingJobs,
    required this.sentJobs,
    required this.totalUnpaid,
    this.totalPending = 0.0,
    this.totalSent = 0.0,
    bool initiallyExpanded = false,
  }) : isExpanded = initiallyExpanded.obs;

  double get totalPendingAmount => totalPending > 0
      ? totalPending
      : pendingJobs.fold(
          0.0,
          (total, item) => total + (item['renderAmount'] ?? 0.0).toDouble(),
        );

  double get totalSentAmount => totalSent > 0
      ? totalSent
      : sentJobs.fold(
          0.0,
          (total, item) => total + (item['renderAmount'] ?? 0.0).toDouble(),
        );

  String get subtext {
    if (pendingJobs.isEmpty && sentJobs.isEmpty) {
      return "0 pending invoices";
    }
    final depositCount = pendingJobs
        .where((j) => j['renderType'] == 'deposit')
        .length;
    if (depositCount > 0) {
      return "$depositCount pending deposit(s)";
    }
    if (pendingJobs.isNotEmpty) {
      return "${pendingJobs.length} job(s) pending invoice";
    }
    return "${sentJobs.length} unpaid sent invoice(s)";
  }
}

class InvoiceHubController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final isLoading = true.obs;
  final customerGroups = <CustomerJobGroup>[].obs;
  final tenantInfo = <String, dynamic>{}.obs;
  final highlightJobId = RxString("");
  final highlightCustomerId = RxString("");
  final selectedJobIds = <String>{}.obs;

  // Search and Filter
  final searchTerm = "".obs;
  final activeFilter = "all".obs; // 'all', 'pending', 'sent'
  final sortOption = "mostPending".obs; // 'mostPending', 'asc', 'desc'
  final masterGroups = <CustomerJobGroup>[].obs;

  // Bulk Preview State
  final isProcessing = false.obs;
  final processingMessage = "".obs;
  final showBulkPreview = false.obs;
  final isGeneratingPdf = false.obs;
  final generatingPdfJobId = "".obs;
  final previewCustomer = Rxn<CustomerJobGroup>();
  final previewJobs = <Map<String, dynamic>>[].obs;

  StreamSubscription? _jobsSub;
  StreamSubscription? _customersSub;
  StreamSubscription? _invoicesSub;

  final RxList<Map<String, dynamic>> invoicesList =
      <Map<String, dynamic>>[].obs;
  final syncingJobIds = <String>{}.obs;

  bool get isXeroConnected {
    final integration = tenantInfo['accountingIntegration'];
    if (integration is Map) {
      return integration['connected'] == true;
    }
    return false;
  }

  bool get isXeroAutoSync {
    final integration = tenantInfo['accountingIntegration'];
    if (integration is Map) {
      return integration['autoSync'] == true;
    }
    return false;
  }

  InvoiceDocumentModel? getInvoiceForJob(String jobId) {
    final raw = invoicesList.firstWhereOrNull((inv) => inv['jobId'] == jobId);
    if (raw != null) {
      return InvoiceDocumentModel.fromMap(raw, id: raw['id']?.toString() ?? '');
    }
    return null;
  }

  Future<void> retryOrRecoverSync(String jobId) async {
    final invoice = getInvoiceForJob(jobId);
    final tenantId = AppPreferences.getTenantId() ?? '';
    if (tenantId.isEmpty) return;

    syncingJobIds.add(jobId);
    try {
      if (invoice != null) {
        final bool isRecovery = isExhaustedRecoveryEligible(invoice);
        final res = await XeroService.syncInvoice(
          tenantId: tenantId,
          jobId: jobId,
          invoiceId: invoice.id,
          recovery: isRecovery,
        );
        if (res.success) {
          AppSnackbar().show(
            title: 'Success',
            message: res.message ?? 'Invoice synced to Xero!',
            type: SnackType.success,
          );
        } else {
          AppSnackbar().show(
            title: 'Error',
            message: res.message ?? 'Sync failed',
            type: SnackType.error,
          );
        }
      } else {
        final res = await XeroService.syncJob(
          tenantId: tenantId,
          jobId: jobId,
        );
        if (res.success) {
          AppSnackbar().show(
            title: 'Success',
            message: res.message ?? 'Job synced to Xero!',
            type: SnackType.success,
          );
        } else {
          AppSnackbar().show(
            title: 'Error',
            message: res.message ?? 'Sync failed',
            type: SnackType.error,
          );
        }
      }
    } on XeroCallFailure catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: e.message,
        type: SnackType.error,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: e.toString(),
        type: SnackType.error,
      );
    } finally {
      syncingJobIds.remove(jobId);
    }
  }

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args != null && args is Map) {
      if (args['jobId'] != null) {
        highlightJobId.value = args['jobId'].toString();
      }

      if (args['customerId'] != null) {
        highlightCustomerId.value = args['customerId'].toString();
      }
    }
    _fetchData();
  }

  @override
  void onClose() {
    _jobsSub?.cancel();
    _customersSub?.cancel();
    _invoicesSub?.cancel();
    super.onClose();
  }

  void _fetchData() {
    final String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      isLoading.value = false;
      return;
    }

    isLoading.value = true;

    // Fetch tenant info
    _fetchTenantInfo(tenantId);

    // Fetch customers
    _customersSub = _db
        .collection('customers')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen(
          (customerSnap) {
            final customersData = {
              for (var doc in customerSnap.docs)
                doc.id: {
                  'id': doc.id,
                  'fullName':
                      doc.data()['fullName'] ??
                      doc.data()['name'] ??
                      'Unknown Customer',
                  'email': doc.data()['email'] ?? '',
                  'phone':
                      doc.data()['phoneNumber'] ?? doc.data()['phone'] ?? '',
                },
            };

            // Fetch invoices (needed for deposit check)
            _invoicesSub?.cancel();
            _invoicesSub = _db
                .collection('invoices')
                .where('tenantId', isEqualTo: tenantId)
                .snapshots()
                .listen((invSnap) {
                  invoicesList.value = invSnap.docs
                      .map((d) => {'id': d.id, ...d.data()})
                      .toList();

                  // Fetch jobs
                  _jobsSub?.cancel();
                  _jobsSub = _db
                      .collection('jobs')
                      .where('tenantId', isEqualTo: tenantId)
                      .snapshots()
                      .listen(
                        (jobSnap) {
                          _processJobs(jobSnap.docs, customersData);
                          isLoading.value = false;
                        },
                        onError: (e) {
                          debugPrint("Error fetching jobs: $e");
                          isLoading.value = false;
                        },
                      );
                });
          },
          onError: (e) {
            debugPrint("Error fetching customers: $e");
            isLoading.value = false;
          },
        );
  }

  Future<void> _fetchTenantInfo(String tenantId) async {
    try {
      final doc = await _db.collection('tenants').doc(tenantId).get();
      if (doc.exists) tenantInfo.value = doc.data() ?? {};
    } catch (e) {
      debugPrint("Error fetching tenant info: $e");
    }
  }

  /// Resolves the canonical or provisional invoice number matching web's resolveHubInvoiceNumber.
  String resolveInvoiceNumber(Map<String, dynamic> job) {
    // 1. Direct invoiceNumber property on job if already assigned
    final directNum = job['invoiceNumber']?.toString().trim();
    if (directNum != null && directNum.isNotEmpty) {
      return directNum;
    }

    final jobId = (job['id'] ?? '').toString().trim();

    // 2. Check loaded persisted invoices for this jobId
    if (invoicesList.isNotEmpty && jobId.isNotEmpty) {
      final persisted = invoicesList.firstWhereOrNull((inv) {
        if (inv['jobId'] == jobId) return true;
        final jobIds = inv['jobIds'];
        if (jobIds is List && jobIds.contains(jobId)) return true;
        return false;
      });

      if (persisted != null) {
        final invNum = persisted['invoiceNumber']?.toString().trim();
        if (invNum != null && invNum.isNotEmpty) {
          return invNum;
        }
      }
    }

    // 3. Fallback to provisional number based on tenant invoice numbering settings
    final dynamic invoiceNumSettings =
        tenantInfo['invoiceNumbering'] ??
        tenantInfo['customInvoiceReference'] ??
        tenantInfo['invoiceReference'] ??
        tenantInfo['invoiceSettings'];

    if (invoiceNumSettings is Map) {
      return SettingsController.formatInvoiceNumber(
        invoiceNumSettings['prefix'],
        invoiceNumSettings['nextNumber'],
      );
    }

    // 4. Default prefix with 001 if nothing configured yet
    return SettingsController.formatInvoiceNumber('INV', 1);
  }

  /// Resolves invoice number for bulk/combined job selection matching web
  String resolveBulkInvoiceNumber(
    List<Map<String, dynamic>> jobs,
    String customerId,
  ) {
    if (jobs.isEmpty) return SettingsController.formatInvoiceNumber('INV', 1);
    if (jobs.length == 1) return resolveInvoiceNumber(jobs.first);

    // Look for persisted combined invoice matching these exact jobIds
    final targetJobIds = jobs.map((j) => (j['id'] ?? '').toString()).toSet();
    final persisted = invoicesList.firstWhereOrNull((inv) {
      final jids = inv['jobIds'];
      if (jids is List && jids.length == targetJobIds.length) {
        final set = jids.map((e) => e.toString()).toSet();
        return set.containsAll(targetJobIds);
      }
      return false;
    });

    if (persisted != null) {
      final invNum = persisted['invoiceNumber']?.toString().trim();
      if (invNum != null && invNum.isNotEmpty) {
        return invNum;
      }
    }

    // Provisional number from settings
    final dynamic invoiceNumSettings =
        tenantInfo['invoiceNumbering'] ??
        tenantInfo['customInvoiceReference'] ??
        tenantInfo['invoiceReference'] ??
        tenantInfo['invoiceSettings'];

    if (invoiceNumSettings is Map) {
      return SettingsController.formatInvoiceNumber(
        invoiceNumSettings['prefix'],
        invoiceNumSettings['nextNumber'],
      );
    }

    final custFrag = customerId.length > 8
        ? customerId.substring(0, 8)
        : customerId;
    return "INV-BULK-$custFrag-${jobs.length}";
  }

  void _processJobs(
    List<QueryDocumentSnapshot> jobDocs,
    Map<String, dynamic> customersData,
  ) {
    final Map<String, Map<String, dynamic>> customerMap = {};

    // Initialize map with all active customers (Matches React web: customers.forEach(customer => if (customer.status === 'Active') customerMap.set(...)))
    customersData.forEach((cId, cData) {
      final status = (cData['status'] ?? 'Active')
          .toString()
          .trim()
          .toLowerCase();
      if (status == 'active') {
        customerMap[cId] = {
          'customerId': cId,
          'customerName': cData['fullName'] ?? 'Unknown Customer',
          'email': cData['email'] ?? '',
          'phone': cData['phone'] ?? '',
          'totalPending': 0.0,
          'totalSent': 0.0,
          'totalUnpaid': 0.0,
          'pendingJobs': <Map<String, dynamic>>[],
          'sentJobs': <Map<String, dynamic>>[],
          'jobs': <Map<String, dynamic>>[],
        };
      }
    });

    for (var doc in jobDocs) {
      final data = doc.data() as Map<String, dynamic>;
      data['id'] = doc.id;

      if ((data['status'] ?? '').toString().trim().toLowerCase() ==
          "cancelled") {
        continue;
      }

      final double depositPercent = getDepositPercentage(
        data['paymentTerms'],
        data['depositPercentage'],
      );
      final bool isCompleted =
          (data['status'] ?? '').toString().trim().toLowerCase() == "completed";
      final bool isDepositJob = depositPercent > 0;

      // Only care about completed jobs OR non-completed deposit jobs
      if (!isCompleted && !isDepositJob) continue;

      final double depositPercentage = depositPercent / 100.0;
      final double totalAmt = _toDouble(data['totalAmount']);
      final double depositAmount = totalAmt * depositPercentage;

      final List paymentRecords = data['paymentRecords'] is List
          ? data['paymentRecords']
          : [];
      final double paidAmt = paymentRecords
          .where(
            (r) =>
                r is Map &&
                (r['status'] == 'verified' || r['status'] == 'succeeded'),
          )
          .fold(0.0, (s, r) => s + _toDouble(r['amount']));

      bool shouldShow = false;
      bool isPending = false;
      double amountPending = 0.0;
      double amountSent = 0.0;

      if (isCompleted) {
        shouldShow = true;
        if (data['invoiceSent'] != true) {
          isPending = true;
          amountPending = totalAmt;
        } else {
          amountSent = totalAmt;
        }
      } else if (isDepositJob) {
        // If the deposit has not been paid, consider it pending
        if (paidAmt < depositAmount) {
          shouldShow = true;
          isPending = true;
          amountPending = depositAmount;
        }
      }

      if (!shouldShow) continue;

      final String? customerId = data['customerId'];
      if (customerId == null ||
          customerId.isEmpty ||
          !customersData.containsKey(customerId)) {
        continue;
      }

      final customer = customersData[customerId]!;
      if (!customerMap.containsKey(customerId)) {
        customerMap[customerId] = {
          'customerId': customerId,
          'customerName': customer['fullName'] ?? 'Unknown Customer',
          'email': customer['email'] ?? '',
          'phone': customer['phone'] ?? '',
          'totalPending': 0.0,
          'totalSent': 0.0,
          'totalUnpaid': 0.0,
          'pendingJobs': <Map<String, dynamic>>[],
          'sentJobs': <Map<String, dynamic>>[],
          'jobs': <Map<String, dynamic>>[],
        };
      }

      final entry = customerMap[customerId]!;
      final double renderAmount = isCompleted ? totalAmt : depositAmount;
      final String renderType = isCompleted ? 'full' : 'deposit';

      data['renderAmount'] = renderAmount;
      data['renderType'] = renderType;
      data['paidAmount'] = paidAmt;

      final double targetAmount = isCompleted ? totalAmt : depositAmount;
      final bool isPaid = targetAmount <= 0 || paidAmt >= targetAmount;
      data['calculatedPaymentStatus'] = isPaid ? 'Paid' : 'Not Paid';

      final renderedJob = Map<String, dynamic>.from(data);
      (entry['jobs'] as List<Map<String, dynamic>>).add(renderedJob);

      final double unpaidAmt =
          (isCompleted ? totalAmt : depositAmount) - paidAmt;
      final double clampedUnpaid = unpaidAmt > 0 ? unpaidAmt : 0.0;
      entry['totalUnpaid'] = (entry['totalUnpaid'] as double) + clampedUnpaid;

      if (isPending) {
        entry['totalPending'] =
            (entry['totalPending'] as double) + amountPending;
        (entry['pendingJobs'] as List<Map<String, dynamic>>).add(renderedJob);
      } else {
        entry['totalSent'] = (entry['totalSent'] as double) + amountSent;
        (entry['sentJobs'] as List<Map<String, dynamic>>).add(renderedJob);
      }
    }

    final List<CustomerJobGroup> allGroups = customerMap.values.map((entry) {
      return CustomerJobGroup(
        customerId: entry['customerId'],
        customerName: entry['customerName'],
        email: entry['email'],
        phone: entry['phone'],
        pendingJobs: List<Map<String, dynamic>>.from(entry['pendingJobs']),
        sentJobs: List<Map<String, dynamic>>.from(entry['sentJobs']),
        totalUnpaid: (entry['totalUnpaid'] as num).toDouble(),
        totalPending: (entry['totalPending'] as num).toDouble(),
        totalSent: (entry['totalSent'] as num).toDouble(),
      );
    }).toList();

    // Sort by sortOption (Matches React web: allGroups.sort(...))
    _sortGroupList(allGroups, sortOption.value);

    masterGroups.clear();
    masterGroups.addAll(allGroups);
    _applyFilters();

    // Auto-highlight logic
    if (highlightJobId.value.isNotEmpty) {
      checkHighlight();
    }
  }

  void setSearchTerm(String value) {
    searchTerm.value = value;
    _applyFilters();
  }

  void setActiveFilter(String value) {
    activeFilter.value = value;
    _applyFilters();
  }

  void setSortOption(String value) {
    sortOption.value = value;
    _applyFilters();
  }

  void _sortGroupList(List<CustomerJobGroup> list, String option) {
    list.sort((a, b) {
      if (option == 'mostPending') {
        final cmp = b.totalPending.compareTo(a.totalPending);
        if (cmp != 0) return cmp;
        return a.customerName.toLowerCase().compareTo(
          b.customerName.toLowerCase(),
        );
      } else if (option == 'asc') {
        return a.customerName.toLowerCase().compareTo(
          b.customerName.toLowerCase(),
        );
      } else if (option == 'desc') {
        return b.customerName.toLowerCase().compareTo(
          a.customerName.toLowerCase(),
        );
      }
      return 0;
    });
  }

  void _applyFilters() {
    var filtered = List<CustomerJobGroup>.from(masterGroups);

    // Filter by Customer ID if highlighted
    if (highlightCustomerId.value.isNotEmpty) {
      filtered = filtered
          .where((g) => g.customerId == highlightCustomerId.value)
          .toList();
    }

    // Filter by Search Term
    if (searchTerm.value.isNotEmpty) {
      final term = searchTerm.value.toLowerCase();
      filtered = filtered
          .where(
            (g) =>
                g.customerName.toLowerCase().contains(term) ||
                g.pendingJobs.any(
                  (j) =>
                      (j['title'] ?? '').toString().toLowerCase().contains(
                        term,
                      ) ||
                      (j['jobNumber'] ?? '').toString().toLowerCase().contains(
                        term,
                      ) ||
                      (j['id'] ?? '').toString().toLowerCase().contains(term),
                ) ||
                g.sentJobs.any(
                  (j) =>
                      (j['title'] ?? '').toString().toLowerCase().contains(
                        term,
                      ) ||
                      (j['jobNumber'] ?? '').toString().toLowerCase().contains(
                        term,
                      ) ||
                      (j['id'] ?? '').toString().toLowerCase().contains(term),
                ),
          )
          .toList();
    }

    // Filter by Active Filter (all, pending, sent)
    if (activeFilter.value == 'pending') {
      filtered = filtered.where((g) => g.pendingJobs.isNotEmpty).toList();
    } else if (activeFilter.value == 'sent') {
      filtered = filtered.where((g) => g.sentJobs.isNotEmpty).toList();
    }

    // Sort according to sortOption (Matches React: allGroups.sort(...))
    _sortGroupList(filtered, sortOption.value);

    customerGroups.value = filtered;
  }

  void checkHighlight() {
    final jobId = highlightJobId.value;
    if (jobId.isEmpty) return;

    for (var group in customerGroups) {
      final hasJob =
          group.pendingJobs.any((j) => j['id'] == jobId) ||
          group.sentJobs.any((j) => j['id'] == jobId);
      if (hasJob) {
        group.isExpanded.value = true;
        // The UI will handle scrolling via GlobalKey or similar if needed,
        // but expanding the group is the first step.
        break;
      }
    }
  }

  // Matches React: groupedPending.reduce((sum, c) => sum + c.totalUnpaid, 0)
  double get totalOverallPending {
    final list = highlightCustomerId.value.isNotEmpty
        ? customerGroups
        : masterGroups;
    return list.fold(0.0, (total, group) => total + group.totalUnpaid);
  }

  double get totalOverallSent {
    final list = highlightCustomerId.value.isNotEmpty
        ? customerGroups
        : masterGroups;
    return list.fold(0.0, (total, group) => total + group.totalSentAmount);
  }

  double get totalOverallOutstanding => totalOverallPending + totalOverallSent;

  void toggleJobSelection(String jobId) {
    if (selectedJobIds.contains(jobId)) {
      selectedJobIds.remove(jobId);
    } else {
      selectedJobIds.add(jobId);
    }
  }

  void toggleCustomerSelectAll(
    CustomerJobGroup group,
    List<Map<String, dynamic>> jobs,
  ) {
    bool allSelected = jobs.every((j) => selectedJobIds.contains(j['id']));
    for (var j in jobs) {
      if (allSelected) {
        selectedJobIds.remove(j['id']);
      } else {
        selectedJobIds.add(j['id']);
      }
    }
  }

  Future<void> openBulkPreview(
    CustomerJobGroup group,
    List<Map<String, dynamic>> jobs,
  ) async {
    final selected = jobs
        .where((j) => selectedJobIds.contains(j['id']))
        .toList();
    if (selected.isEmpty) {
      AppSnackbar().show(
        title: "Info",
        message: "Please select jobs first",
        type: SnackType.info,
      );
      return;
    }

    isProcessing.value = true;
    try {
      final tasks = await fetchTasksForJobs(
        selected.map((j) => j['id'] as String).toList(),
      );
      // Attach tasks to preview jobs
      for (var job in selected) {
        job['tasks'] = getJobTasks(job, allFetchedTasks: tasks);
      }
      previewCustomer.value = group;
      previewJobs.value = selected;
      showBulkPreview.value = true;
    } catch (e) {
      debugPrint("Error opening bulk preview: $e");
    } finally {
      isProcessing.value = false;
    }
  }

  void clearSelection() => selectedJobIds.clear();

  // --- HELPERS ---

  double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    if (value is String) {
      final cleaned = value.replaceAll(RegExp(r'[^0-9.-]'), '');
      return double.tryParse(cleaned) ?? 0.0;
    }
    return 0.0;
  }

  double getDepositPercentage(dynamic terms, [dynamic fallback]) {
    if (terms != null) {
      if (terms is num) return terms.toDouble();
      final termsStr = terms.toString().trim().toLowerCase();
      if (termsStr.isNotEmpty &&
          termsStr != 'total' &&
          termsStr != 'due_on_completion' &&
          termsStr != 'on_completion') {
        if (termsStr.startsWith('deposit_')) {
          final valStr = termsStr.replaceFirst('deposit_', '');
          final cleaned = valStr.replaceAll(RegExp(r'[^0-9.-]'), '');
          final val = double.tryParse(cleaned);
          if (val != null) return val;
        }
        final match = RegExp(r'(\d+(\.\d+)?)').firstMatch(termsStr);
        if (match != null) {
          final val = double.tryParse(match.group(1)!);
          if (val != null) return val;
        }
      }
    }
    if (fallback != null) {
      if (fallback is num) return fallback.toDouble();
      final cleaned = fallback.toString().replaceAll(RegExp(r'[^0-9.-]'), '');
      final val = double.tryParse(cleaned);
      if (val != null) return val;
    }
    return 0.0;
  }

  dynamic _makeJsonSerializable(dynamic value) {
    if (value is Map) {
      return value.map((k, v) => MapEntry(k, _makeJsonSerializable(v)));
    } else if (value is Iterable) {
      return value.map((e) => _makeJsonSerializable(e)).toList();
    } else if (value is Timestamp) {
      return value.toDate().toIso8601String();
    } else {
      return value;
    }
  }

  Future<Map<String, String>> _getAuthHeaders() async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    try {
      var user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        try {
          final creds = await SecureStorageService.getCredentials();
          final email = creds['email'];
          final password = creds['password'];
          if (email != null && password != null) {
            final userCred = await FirebaseAuth.instance
                .signInWithEmailAndPassword(email: email, password: password);
            user = userCred.user;
          }
        } catch (e) {
          debugPrint(
            "[InvoiceHub] Failed to re-authenticate for auth headers: $e",
          );
        }
      }
      if (user != null) {
        final token = await user.getIdToken(true);
        if (token != null && token.isNotEmpty) {
          headers['Authorization'] = 'Bearer $token';
        } else {
          debugPrint("[InvoiceHub] Warning: Retrieved empty ID token");
        }
      } else {
        debugPrint(
          "[InvoiceHub] Warning: No authenticated Firebase user found",
        );
      }
    } catch (e) {
      debugPrint("Error retrieving Firebase Auth token: $e");
    }
    return headers;
  }

  // --- ACTIONS ---

  List<Map<String, dynamic>> deduplicateTasks(
    List<Map<String, dynamic>> tasks,
  ) {
    final List<Map<String, dynamic>> result = [];
    final Set<String> seenIds = {};
    final Set<String> seenContentKeys = {};

    for (var task in tasks) {
      if ((task['status'] ?? '').toString().toLowerCase() == 'deleted') {
        continue;
      }

      final id = (task['id'] ?? '').toString().trim();
      if (id.isNotEmpty && seenIds.contains(id)) {
        continue;
      }

      final name = (task['name'] ?? task['title'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      if (name.isEmpty) {
        result.add(task);
        continue;
      }

      final price = (task['price'] is num)
          ? (task['price'] as num).toDouble()
          : (double.tryParse(task['price']?.toString() ?? '') ?? 0.0);
      final qty = ((task['quantity'] ?? task['qty']) is num)
          ? ((task['quantity'] ?? task['qty']) as num).toDouble()
          : (double.tryParse(
                  (task['quantity'] ?? task['qty'])?.toString() ?? '',
                ) ??
                1.0);
      final desc = (task['description'] ?? '').toString().trim().toLowerCase();
      final cat = (task['category'] ?? '').toString().trim().toLowerCase();
      final contentKey = '$name|$desc|$cat|$price|$qty';
      if (seenContentKeys.contains(contentKey)) {
        continue;
      }

      if (id.isNotEmpty) seenIds.add(id);
      seenContentKeys.add(contentKey);
      result.add(task);
    }

    final bool allHaveOrder =
        result.isNotEmpty && result.every((t) => t['order'] is num);
    if (allHaveOrder) {
      result.sort((a, b) {
        final aOrder = a['order'] as num;
        final bOrder = b['order'] as num;
        return aOrder.compareTo(bOrder);
      });
    }

    return result;
  }

  List<Map<String, dynamic>> getJobTasks(
    Map<String, dynamic> job, {
    List<Map<String, dynamic>>? allFetchedTasks,
  }) {
    List<Map<String, dynamic>> raw = [];
    if (job['employeeTasks'] != null &&
        (job['employeeTasks'] is List) &&
        (job['employeeTasks'] as List).isNotEmpty &&
        (job['employeeTasks'] as List).any((t) => t is Map)) {
      raw = (job['employeeTasks'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } else if (job['tasks'] != null &&
        (job['tasks'] is List) &&
        (job['tasks'] as List).isNotEmpty &&
        (job['tasks'] as List).any((t) => t is Map)) {
      raw = (job['tasks'] as List)
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } else if (allFetchedTasks != null && allFetchedTasks.isNotEmpty) {
      final jId = (job['id'] ?? '').toString();
      raw = allFetchedTasks
          .where((t) => (t['jobId'] ?? '').toString() == jId)
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    }
    return deduplicateTasks(raw);
  }

  Future<List<Map<String, dynamic>>> fetchTasksForJobs(
    List<String> jobIds,
  ) async {
    final List<Map<String, dynamic>> allTasks = [];
    if (jobIds.isEmpty) return allTasks;
    try {
      for (var i = 0; i < jobIds.length; i += 30) {
        final end = (i + 30 < jobIds.length) ? i + 30 : jobIds.length;
        final chunk = jobIds.sublist(i, end);
        final querySnapshot = await _db
            .collection('tasks')
            .where('jobId', whereIn: chunk)
            .get();

        for (var doc in querySnapshot.docs) {
          final data = doc.data();
          data['id'] = doc.id;
          if ((data['status'] ?? '').toString().toLowerCase() != 'deleted') {
            allTasks.add(data);
          }
        }
      }
      allTasks.sort((a, b) {
        final aOrder = a['order'];
        final bOrder = b['order'];
        if (aOrder is num && bOrder is num && aOrder != bOrder) {
          return aOrder.compareTo(bOrder);
        }
        final aTime = a['createdAt'];
        final bTime = b['createdAt'];
        if (aTime is Timestamp && bTime is Timestamp) {
          return aTime.compareTo(bTime);
        }
        return 0;
      });
    } catch (e) {
      debugPrint("Error fetching tasks: $e");
    }
    return deduplicateTasks(allTasks);
  }

  Future<String?> _createPaymentLink({
    required String tenantId,
    required double amount,
    required String description,
    required String recordId,
    required String recordType,
  }) async {
    final double cleanAmount = double.parse(
      amount.clamp(0.0, 9999999.0).toStringAsFixed(2),
    );
    if (cleanAmount < 0.50) return null;

    final String effectiveTenantId = tenantId.trim();
    final String cleanRecordId = recordId.trim();
    if (effectiveTenantId.isEmpty || cleanRecordId.isEmpty) return null;

    if (tenantInfo.isEmpty) {
      await _fetchTenantInfo(effectiveTenantId);
    }

    final stripe = tenantInfo['stripe'] as Map<String, dynamic>?;
    final bool isStripeEnabled =
        (stripe != null &&
            (stripe['payoutsEnabled'] == true ||
                stripe['chargesEnabled'] == true ||
                (stripe['accountId'] != null &&
                    stripe['accountId'].toString().isNotEmpty))) ||
        tenantInfo['isStripeConnected'] == true;

    if (!isStripeEnabled) {
      debugPrint(
        "[InvoiceHub] Stripe not enabled for tenant $effectiveTenantId",
      );
      return null;
    }

    final Map<String, dynamic> paymentLinkPayload = {
      'tenantId': effectiveTenantId,
      'amount': cleanAmount,
      'description': description.trim().isNotEmpty
          ? description.trim()
          : 'Payment for Job: $cleanRecordId',
      'recordId': cleanRecordId,
      'recordType': recordType.trim().isNotEmpty ? recordType.trim() : 'job',
    };

    String? paymentLink;

    // 1. Try Firebase Functions callable first (native SDK handles auth and active project)
    try {
      debugPrint(
        "[InvoiceHub] Invoking createConnectPaymentLink callable with payload: $paymentLinkPayload",
      );
      final callable = FirebaseFunctions.instance.httpsCallable(
        'createConnectPaymentLink',
      );
      final res = await callable.call(paymentLinkPayload);

      debugPrint(
        "[InvoiceHub] createConnectPaymentLink callable response: ${res.data}",
      );
      if (res.data != null) {
        if (res.data is Map) {
          final map = res.data as Map;
          paymentLink =
              (map['url'] ??
                      map['paymentLink'] ??
                      map['data']?['url'] ??
                      map['result']?['url'])
                  ?.toString();
        } else if (res.data is String &&
            res.data.toString().startsWith('http')) {
          paymentLink = res.data.toString();
        }
      }
    } catch (e) {
      debugPrint("[InvoiceHub] Callable createConnectPaymentLink error: $e");
    }

    // 2. HTTP POST fallback
    if (paymentLink == null || paymentLink.isEmpty) {
      try {
        final authHeaders = await _getAuthHeaders();
        final resp = await http.post(
          Uri.parse(ApiConfig.createConnectPaymentLinkUrl),
          headers: authHeaders,
          body: jsonEncode({'data': paymentLinkPayload}),
        );
        debugPrint(
          "[InvoiceHub] createConnectPaymentLink HTTP status: ${resp.statusCode}, body: ${resp.body}",
        );
        if (resp.statusCode == 200) {
          final linkData = jsonDecode(resp.body);
          if (linkData is Map) {
            final resultObj =
                linkData['result'] ?? linkData['data'] ?? linkData;
            if (resultObj is Map) {
              paymentLink =
                  (resultObj['url'] ??
                          resultObj['paymentLink'] ??
                          resultObj['data']?['url'])
                      ?.toString();
            } else if (resultObj is String && resultObj.startsWith('http')) {
              paymentLink = resultObj;
            }
          }
        }
      } catch (e) {
        debugPrint(
          "[InvoiceHub] HTTP createConnectPaymentLink fallback error: $e",
        );
      }
    }

    debugPrint("[InvoiceHub] Final resolved paymentLink: $paymentLink");
    return paymentLink;
  }

  Future<void> sendInvoice({
    required String jobId,
    required String customerId,
    required String customerName,
    required String customerEmail,
    required String customerPhone,
    required double amount,
    required String jobTitle,
  }) async {
    isProcessing.value = true;
    processingMessage.value = "Sending invoice to $customerName...";
    SendingInvoiceProgressDialog.show(
      title: "Sending Invoice",
      message:
          "Please wait, sending invoice to $customerName. This may take a few moments...",
    );

    try {
      final tenantId = AppPreferences.getTenantId();
      if (tenantId == null) return;

      // 1. Fetch job document and check allowed payment methods
      final jobDoc = await _db.collection('jobs').doc(jobId).get();
      final jobData = jobDoc.data() ?? {};
      jobData['id'] = jobDoc.id;

      final dynamic rawAllowed = jobData['allowedPaymentMethods'];
      final List<String> allowedMethods = (rawAllowed is List)
          ? rawAllowed.map((e) => e.toString().toLowerCase()).toList()
          : ['cash', 'bank_transfer', 'online_payment'];

      final bool isOnlinePaymentAllowed =
          allowedMethods.contains('online_payment') ||
          allowedMethods.contains('card_payment');

      // 2. Create Payment Link (if online payment is allowed and Stripe enabled)
      String? paymentLink;
      if (isOnlinePaymentAllowed) {
        paymentLink = await _createPaymentLink(
          tenantId: tenantId,
          amount: amount,
          description: 'Invoice for Job: $jobTitle',
          recordId: jobId,
          recordType: 'job',
        );
      }
      if (paymentLink != null && paymentLink.isNotEmpty) {
        jobData['paymentLink'] = paymentLink;
      }

      final fetched = await fetchTasksForJobs([jobId]);
      final tasks = getJobTasks(jobData, allFetchedTasks: fetched);
      jobData['tasks'] = tasks;

      final customerData = {
        'id': customerId,
        'fullName': customerName,
        'email': customerEmail,
        'phoneNumber': customerPhone,
        'phone': customerPhone,
      };

      if (tenantInfo.isEmpty) {
        await _fetchTenantInfo(tenantId);
      }
      final tenantData = {'id': tenantId, 'tenantId': tenantId, ...tenantInfo};

      final String renderType = jobData['renderType'] ?? "full";

      final payload = {
        'data': {
          'job': jobData,
          'tasks': tasks,
          'tenantData': tenantData,
          'customerData': customerData,
          'paymentLink': paymentLink,
          'frontendUrl': ApiConfig.webUrl,
          'invoiceType': renderType,
        },
      };

      final serializedPayload = _makeJsonSerializable(payload);

      bool emailSuccess = false;
      if (customerEmail.isNotEmpty) {
        try {
          final authHeaders = await _getAuthHeaders();
          var response = await http.post(
            Uri.parse('${ApiConfig.baseUrl}/sendInvoiceEmail'),
            headers: authHeaders,
            body: jsonEncode(serializedPayload),
          );

          if (response.statusCode == 401) {
            final freshHeaders = await _getAuthHeaders();
            response = await http.post(
              Uri.parse('${ApiConfig.baseUrl}/sendInvoiceEmail'),
              headers: freshHeaders,
              body: jsonEncode(serializedPayload),
            );
          }

          if (response.statusCode == 200) {
            emailSuccess = true;
          } else {
            // Fallback to callable for sendInvoiceEmail
            try {
              final directPayload = _makeJsonSerializable(
                payload['data'] ?? payload,
              );
              await FirebaseFunctions.instanceFor(
                region: 'us-central1',
              ).httpsCallable('sendInvoiceEmail').call(directPayload);
              emailSuccess = true;
            } catch (e) {
              debugPrint("Fallback callable sendInvoiceEmail error: $e");
            }
          }
        } catch (e) {
          debugPrint("Error sending single invoice email: $e");
        }
      }

      // Handle SMS via callable (sendInvoiceSMS is single-job callable only)
      bool sendSMS = tenantInfo['invoicingAutomation']?['sendSMS'] == true;
      bool smsSuccess = false;
      if (sendSMS && customerPhone.isNotEmpty) {
        try {
          final smsPayload = _makeJsonSerializable({
            'job': jobData,
            'tenantData': {
              'id': tenantId,
              'tenantId': tenantId,
              'businessName':
                  tenantInfo['businessName'] ?? tenantInfo['name'] ?? '',
            },
            'customerData': {
              'id': customerId,
              'fullName': customerName,
              'phoneNumber': customerPhone,
              'phone': customerPhone,
            },
            'invoiceType': jobData['renderType'] ?? 'full',
            if (paymentLink != null && paymentLink.isNotEmpty)
              'paymentLink': paymentLink,
            'frontendUrl': ApiConfig.webUrl,
          });

          await FirebaseFunctions.instanceFor(
            region: 'us-central1',
          ).httpsCallable('sendInvoiceSMS').call(smsPayload);
          smsSuccess = true;
        } catch (e) {
          debugPrint("Error calling sendInvoiceSMS callable: $e");
        }
      }

      if (customerEmail.isEmpty && (!sendSMS || customerPhone.isEmpty)) {
        AppSnackbar().show(
          title: "Error",
          message: "No contact details or automation disabled",
          type: SnackType.error,
        );
        return;
      }

      final success = emailSuccess || smsSuccess;

      if (success) {
        final String renderType = jobData['renderType'] ?? "full";

        if (renderType == "full") {
          // Update Firestore for full invoice
          final updateMap = <String, dynamic>{
            'invoiceSent': true,
            'invoiceSentAt': FieldValue.serverTimestamp(),
            'paymentStatus': 'pending',
          };
          if (paymentLink != null && paymentLink.isNotEmpty) {
            updateMap['paymentLink'] = paymentLink;
          }
          await _db.collection('jobs').doc(jobId).update(updateMap);
        } else {
          // It's a deposit invoice. Create an invoice doc to track it
          final depPct = getDepositPercentage(
            jobData['paymentTerms'],
            jobData['depositPercentage'],
          );
          await _db.collection('invoices').add({
            'jobId': jobId,
            'tenantId': tenantId,
            'customerId': customerId,
            'customerName': customerName,
            'amount': amount,
            'originalAmount': _toDouble(jobData['totalAmount']),
            'type': 'deposit',
            'depositPercentage': depPct,
            'status': 'pending',
            if (paymentLink != null && paymentLink.isNotEmpty)
              'paymentLink': paymentLink,
            'createdAt': FieldValue.serverTimestamp(),
            'dueDate': Timestamp.fromDate(
              DateTime.now().add(const Duration(days: 7)),
            ),
          });
        }

        SendingInvoiceProgressDialog.hide();
        isProcessing.value = false;
        processingMessage.value = "";

        AppSnackbar().show(
          title: "Success",
          message: "${renderType.capitalize} invoice sent successfully",
          type: SnackType.success,
        );
      } else {
        throw Exception("Server returned error");
      }
    } catch (e) {
      SendingInvoiceProgressDialog.hide();
      isProcessing.value = false;
      processingMessage.value = "";
      AppSnackbar().show(
        title: "Error",
        message: "Failed to send invoice: $e",
        type: SnackType.error,
      );
    } finally {
      SendingInvoiceProgressDialog.hide();
      isProcessing.value = false;
      processingMessage.value = "";
    }
  }

  Future<void> sendReminder(Map<String, dynamic> job) async {
    final customerId = job['customerId'];
    final customerGroup = customerGroups.firstWhereOrNull(
      (g) => g.customerId == customerId,
    );
    if (customerGroup == null) return;

    final double amount = _toDouble(job['renderAmount'] ?? job['totalAmount']);
    final double paid = _toDouble(job['paidAmount']);
    final double remaining = (amount - paid).clamp(0, double.infinity);

    if (remaining <= 0) {
      AppSnackbar().show(
        title: "Info",
        message: "Job is already paid",
        type: SnackType.info,
      );
      return;
    }

    isProcessing.value = true;
    processingMessage.value =
        "Sending reminder to ${customerGroup.customerName}...";
    SendingInvoiceProgressDialog.show(
      title: "Sending Reminder",
      message:
          "Please wait, sending payment reminder to ${customerGroup.customerName}...",
    );

    try {
      final tenantId = AppPreferences.getTenantId();
      if (tenantId == null) return;

      // 1. Create Payment Link
      final String? paymentLink = await _createPaymentLink(
        tenantId: tenantId,
        amount: remaining,
        description: 'Payment Reminder: ${job['title']}',
        recordId: job['id'],
        recordType: 'job',
      );
      if (paymentLink != null && paymentLink.isNotEmpty) {
        await _db.collection('jobs').doc(job['id']).update({
          'paymentLink': paymentLink,
        });
      }

      final reminderData = {
        'tenantId': tenantId,
        'jobId': job['id'],
        'customerId': customerId,
        'customerName': customerGroup.customerName,
        'customerPhone': customerGroup.phone,
        'customerEmail': customerGroup.email,
        'amountDue': remaining,
        'paymentLink': paymentLink,
        'jobReference': job['jobNumber'] ?? job['id'],
        'jobName': job['title'] ?? "Service",
        'communicationMethod': {
          'email': true,
          'sms': tenantInfo['invoicingAutomation']?['sendSMS'] == true,
        },
      };

      final serialized = _makeJsonSerializable({'data': reminderData});

      final authHeaders = await _getAuthHeaders();
      bool emailSent = false;
      try {
        final emailResp = await http.post(
          Uri.parse('${ApiConfig.baseUrl}/sendPaymentReminderEmail'),
          headers: authHeaders,
          body: jsonEncode(serialized),
        );
        if (emailResp.statusCode == 200) {
          emailSent = true;
        }
      } catch (_) {}

      if (!emailSent) {
        try {
          await FirebaseFunctions.instance
              .httpsCallable('sendPaymentReminderEmail')
              .call(serialized);
        } catch (_) {}
      }

      if (reminderData['communicationMethod']['sms'] == true &&
          customerGroup.phone.isNotEmpty) {
        bool smsSent = false;
        try {
          final smsResp = await http.post(
            Uri.parse('${ApiConfig.baseUrl}/sendPaymentReminderSMS'),
            headers: authHeaders,
            body: jsonEncode(serialized),
          );
          if (smsResp.statusCode == 200) {
            smsSent = true;
          }
        } catch (_) {}

        if (!smsSent) {
          try {
            await FirebaseFunctions.instance
                .httpsCallable('sendPaymentReminderSMS')
                .call(serialized);
          } catch (_) {}
        }
      }

      SendingInvoiceProgressDialog.hide();
      isProcessing.value = false;
      processingMessage.value = "";

      AppSnackbar().show(
        title: "Sent",
        message: "Reminder sent to ${customerGroup.customerName}",
        type: SnackType.success,
      );
    } catch (e) {
      SendingInvoiceProgressDialog.hide();
      isProcessing.value = false;
      processingMessage.value = "";
      AppSnackbar().show(
        title: "Error",
        message: "Failed to send reminder: $e",
        type: SnackType.error,
      );
    } finally {
      SendingInvoiceProgressDialog.hide();
      isProcessing.value = false;
      processingMessage.value = "";
    }
  }

  Future<void> generatePDF(Map<String, dynamic> job) async {
    await generateBulkPDF([job]);
  }

  Future<void> generateBulkPDF(List<Map<String, dynamic>> jobs) async {
    if (jobs.isEmpty) return;
    if (isGeneratingPdf.value) return;

    isGeneratingPdf.value = true;
    if (jobs.length == 1 && jobs.first['id'] != null) {
      generatingPdfJobId.value = jobs.first['id'].toString();
    } else {
      generatingPdfJobId.value = "bulk";
    }
    try {
      final pdf = pw.Document();
      final bool isBulk = jobs.length > 1;
      // Fetch tasks for all jobs and ensure job data is perfectly fresh
      final List<Map<String, dynamic>> freshJobs = [];
      for (var j in jobs) {
        try {
          final doc = await FirebaseFirestore.instance
              .collection('jobs')
              .doc(j['id'])
              .get();
          if (doc.exists) {
            final freshData = doc.data() as Map<String, dynamic>;
            freshData['id'] = doc.id;
            // preserve render fields
            freshData['renderAmount'] = j['renderAmount'];
            freshData['renderType'] = j['renderType'];
            freshData['paidAmount'] = j['paidAmount'];
            freshJobs.add(freshData);
          } else {
            freshJobs.add(j);
          }
        } catch (e) {
          freshJobs.add(j);
        }
      }
      jobs = freshJobs;
      final String tenantId = AppPreferences.getTenantId() ?? "";
      final String firstJobId = jobs[0]['id'];

      if (tenantId.isNotEmpty) {
        try {
          final tenantDoc = await FirebaseFirestore.instance
              .collection('tenants')
              .doc(tenantId)
              .get();
          if (tenantDoc.exists && tenantDoc.data() != null) {
            tenantInfo.value = tenantDoc.data()!;
          }
        } catch (_) {}
      }

      // Fetch tasks for all jobs
      final allTasks = await fetchTasksForJobs(
        jobs.map((j) => j['id'] as String).toList(),
      );

      // Business Info
      final String businessName =
          tenantInfo['businessName'] ?? "DayDone Business";
      final String businessEmail = tenantInfo['email'] ?? "";
      final String businessPhone =
          tenantInfo['phoneNumber'] ?? tenantInfo['phone'] ?? "";
      final String businessAddress = tenantInfo['address'] ?? "";

      // Customer Info
      final String customerId = jobs[0]['customerId'] ?? "unknown";
      final customerGroup = customerGroups.firstWhere(
        (g) => g.customerId == customerId,
      );

      final String invoiceRef = isBulk
          ? resolveBulkInvoiceNumber(jobs, customerId)
          : resolveInvoiceNumber(jobs[0]);

      final directory = await getTemporaryDirectory();
      final String fileName =
          "${businessName.replaceAll(" ", "-")}-Invoice-$invoiceRef.pdf";
      final file = File("${directory.path}/$fileName");

      // Always generate a fresh PDF to ensure the latest data (like terms) is included.
      if (await file.exists()) {
        try {
          await file.delete();
        } catch (_) {}
      }

      double totalSubtotal = 0;
      double totalVat = 0;
      double totalDiscount = 0;
      double totalPaid = 0;

      for (var job in jobs) {
        totalPaid += _toDouble(job['paidAmount']);
        final Map<String, dynamic> snapshot = job['vatSnapshot'] ?? {};
        final Map<String, dynamic> tenantVat = tenantInfo['vatSettings'] ?? {};

        final bool vatEnabled =
            job['vatEnabled'] ??
            snapshot['enabled'] ??
            tenantVat['enabled'] ??
            false;
        final bool isVatExempt =
            job['customerVatExempt'] == true || job['vatExempt'] == true;
        final bool pricesIncludeVAT =
            job['pricesIncludeVAT'] ??
            snapshot['pricesIncludeVAT'] ??
            tenantVat['pricesIncludeVAT'] ??
            false;
        final double defaultRate = _toDouble(
          job['vatRate'] ??
              snapshot['defaultRate'] ??
              tenantVat['defaultRate'] ??
              20.0,
        );

        final double discountVal = _toDouble(job['discountValue']);
        final String discountType = job['discountType'] == 'percent'
            ? 'percentage'
            : (job['discountType'] ?? 'fixed');

        double jobSubtotal = 0;
        double jobVat = 0;

        List<Map<String, dynamic>> jobTasks = getJobTasks(
          job,
          allFetchedTasks: allTasks,
        );

        if (jobTasks.isEmpty) {
          // Fallback for jobs without tasks in the 'tasks' collection
          final double jobPrice = _toDouble(
            job['renderAmount'] ?? job['totalAmount'] ?? job['amount'],
          );
          if (vatEnabled && !isVatExempt) {
            if (pricesIncludeVAT) {
              final double net = jobPrice / (1 + defaultRate / 100);
              jobVat += (jobPrice - net);
              jobSubtotal += net;
            } else {
              jobVat += (jobPrice * defaultRate / 100);
              jobSubtotal += jobPrice;
            }
          } else {
            jobSubtotal += jobPrice;
          }
        } else {
          for (var task in jobTasks) {
            final double qty = _toDouble(task['qty'] ?? task['quantity'] ?? 1);
            final double price = _toDouble(task['price']);
            final double lineTotal = qty * price;
            final double taskRate = _toDouble(task['vatRate'] ?? defaultRate);

            if (vatEnabled && !isVatExempt) {
              if (pricesIncludeVAT) {
                final double net = lineTotal / (1 + taskRate / 100);
                jobVat += (lineTotal - net);
                jobSubtotal += net;
              } else {
                jobVat += (lineTotal * taskRate / 100);
                jobSubtotal += lineTotal;
              }
            } else {
              jobSubtotal += lineTotal;
            }
          }
        }

        totalSubtotal += jobSubtotal;
        totalVat += jobVat;

        if (discountVal > 0) {
          final double jobWithVat = jobSubtotal + jobVat;
          if (discountType == 'percentage') {
            totalDiscount += jobWithVat * (discountVal / 100);
          } else {
            totalDiscount += discountVal;
          }
        }
      }

      final double totalAmount = (totalSubtotal + totalVat - totalDiscount)
          .clamp(0, double.infinity);
      final double remainingAmount = (totalAmount - totalPaid).clamp(
        0,
        double.infinity,
      );

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          header: (context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                "Powered by DayDone",
                style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey),
              ),
              pw.SizedBox(height: 8),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        businessName,
                        style: pw.TextStyle(
                          fontSize: 18,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      if (businessAddress.isNotEmpty)
                        pw.Text(
                          businessAddress,
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      if (businessPhone.isNotEmpty)
                        pw.Text(
                          "Phone: $businessPhone",
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                      if (businessEmail.isNotEmpty)
                        pw.Text(
                          "Email: $businessEmail",
                          style: const pw.TextStyle(fontSize: 9),
                        ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        isBulk ? "COMBINED INVOICE" : "INVOICE",
                        style: pw.TextStyle(
                          fontSize: 20,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromInt(0xFF4285F4),
                        ),
                      ),
                      pw.SizedBox(height: 8),
                      _pdfInfoRow("Invoice #:", invoiceRef),
                      _pdfInfoRow(
                        "Date:",
                        DateFormat('dd/MM/yyyy').format(DateTime.now()),
                      ),
                    ],
                  ),
                ],
              ),
              pw.SizedBox(height: 20),
            ],
          ),
          footer: (context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Divider(thickness: 0.5, color: PdfColors.grey300),
              pw.SizedBox(height: 4),
              pw.Text(
                "Page ${context.pageNumber} of ${context.pagesCount}",
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.grey500,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                "Generated by DayDone - Business Management Software",
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.grey500,
                ),
              ),
            ],
          ),
          build: (context) {
            final List<pw.TableRow> tableRows = [];

            // Table Header
            tableRows.add(
              pw.TableRow(
                decoration: const pw.BoxDecoration(
                  color: PdfColor.fromInt(0xFF2563EB),
                ),
                children: [
                  _pdfHeaderCell("Item", align: pw.Alignment.centerLeft),
                  _pdfHeaderCell("Qty", align: pw.Alignment.center),
                  _pdfHeaderCell("Unit Price", align: pw.Alignment.centerRight),
                  _pdfHeaderCell("Line Total", align: pw.Alignment.centerRight),
                ],
              ),
            );

            for (var job in jobs) {
              if (isBulk) {
                tableRows.add(
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(
                      color: PdfColor.fromInt(0xFFF1F5F9),
                    ),
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        child: pw.Text(
                          "Job: ${job['jobNumber'] ?? job['title'] ?? (job['id']?.toString().substring(0, 8).toUpperCase() ?? 'Service')}",
                          style: pw.TextStyle(
                            fontSize: 9,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blueGrey800,
                          ),
                        ),
                      ),
                      pw.Text(""),
                      pw.Text(""),
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 6,
                        ),
                        child: pw.Align(
                          alignment: pw.Alignment.centerRight,
                          child: pw.Text(
                            "£${_toDouble(job['totalAmount'] ?? job['renderAmount'] ?? job['amount']).toStringAsFixed(2)}",
                            style: pw.TextStyle(
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.blueGrey800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }

              List<Map<String, dynamic>> jobTasks = getJobTasks(
                job,
                allFetchedTasks: allTasks,
              );

              final groupMap = <String, String>{};
              final rawLineItemGroups = job['lineItemGroups'];
              if (rawLineItemGroups is List) {
                for (var g in rawLineItemGroups) {
                  if (g is Map) {
                    final gid = (g['id'] ?? '').toString().trim();
                    final gname = (g['name'] ?? '').toString().trim();
                    if (gid.isNotEmpty && gname.isNotEmpty) {
                      groupMap[gid] = gname;
                    }
                  }
                }
              }

              final List<Map<String, dynamic>> displayTasks = [];
              if (groupMap.isNotEmpty && rawLineItemGroups is List) {
                final Set<int> addedIndices = {};
                for (var group in rawLineItemGroups) {
                  if (group is! Map) continue;
                  final gid = (group['id'] ?? '').toString().trim();
                  final gname = (group['name'] ?? '').toString().trim();
                  for (int i = 0; i < jobTasks.length; i++) {
                    if (addedIndices.contains(i)) continue;
                    final t = jobTasks[i];
                    final tGid = (t['groupId'] ?? '').toString().trim();
                    final tCat = (t['category'] ?? '').toString().trim();
                    if ((gid.isNotEmpty && tGid == gid) ||
                        (gname.isNotEmpty &&
                            (tGid.toLowerCase() == gname.toLowerCase() ||
                                tCat.toLowerCase() == gname.toLowerCase()))) {
                      displayTasks.add({...t, '_resolvedGroupName': gname});
                      addedIndices.add(i);
                    }
                  }
                }
                for (int i = 0; i < jobTasks.length; i++) {
                  if (!addedIndices.contains(i)) {
                    displayTasks.add({
                      ...jobTasks[i],
                      '_resolvedGroupName': '',
                    });
                  }
                }
              } else {
                for (var t in jobTasks) {
                  displayTasks.add({...t, '_resolvedGroupName': ''});
                }
              }

              if (displayTasks.isEmpty) {
                final double jobPrice = _toDouble(
                  job['renderAmount'] ?? job['totalAmount'] ?? job['amount'],
                );
                tableRows.add(
                  pw.TableRow(
                    decoration: const pw.BoxDecoration(
                      border: pw.Border(
                        bottom: pw.BorderSide(
                          color: PdfColors.grey200,
                          width: 0.5,
                        ),
                      ),
                    ),
                    children: [
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        child: pw.Text(
                          job['title'] ?? 'Fixed price service',
                          style: pw.TextStyle(
                            fontSize: 9,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.grey900,
                          ),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        child: pw.Align(
                          alignment: pw.Alignment.center,
                          child: pw.Text(
                            "1",
                            style: const pw.TextStyle(fontSize: 9),
                          ),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        child: pw.Align(
                          alignment: pw.Alignment.centerRight,
                          child: pw.Text(
                            "£${jobPrice.toStringAsFixed(2)}",
                            style: const pw.TextStyle(fontSize: 9),
                          ),
                        ),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 8,
                        ),
                        child: pw.Align(
                          alignment: pw.Alignment.centerRight,
                          child: pw.Text(
                            "£${jobPrice.toStringAsFixed(2)}",
                            style: pw.TextStyle(
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.grey900,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              } else {
                String? currentGroup;
                for (var task in displayTasks) {
                  final groupName = (task['_resolvedGroupName'] ?? '')
                      .toString();

                  if (groupName.isNotEmpty && groupName != currentGroup) {
                    currentGroup = groupName;
                    tableRows.add(
                      pw.TableRow(
                        decoration: const pw.BoxDecoration(
                          color: PdfColor.fromInt(0xFFF3F4F6),
                          border: pw.Border(
                            top: pw.BorderSide(
                              color: PdfColors.grey300,
                              width: 0.5,
                            ),
                            bottom: pw.BorderSide(
                              color: PdfColors.grey300,
                              width: 0.5,
                            ),
                          ),
                        ),
                        children: [
                          pw.Padding(
                            padding: const pw.EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                            child: pw.Text(
                              groupName.toUpperCase(),
                              style: pw.TextStyle(
                                fontSize: 9,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColor.fromInt(0xFF475569),
                              ),
                            ),
                          ),
                          pw.Text(""),
                          pw.Text(""),
                          pw.Text(""),
                        ],
                      ),
                    );
                  } else if (groupName.isEmpty &&
                      currentGroup != null &&
                      currentGroup.isNotEmpty) {
                    currentGroup = '';
                    tableRows.add(
                      pw.TableRow(
                        decoration: const pw.BoxDecoration(
                          color: PdfColor.fromInt(0xFFF3F4F6),
                          border: pw.Border(
                            top: pw.BorderSide(
                              color: PdfColors.grey300,
                              width: 0.5,
                            ),
                            bottom: pw.BorderSide(
                              color: PdfColors.grey300,
                              width: 0.5,
                            ),
                          ),
                        ),
                        children: [
                          pw.Padding(
                            padding: const pw.EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 6,
                            ),
                            child: pw.Text(
                              "OTHER ITEMS",
                              style: pw.TextStyle(
                                fontSize: 9,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColor.fromInt(0xFF475569),
                              ),
                            ),
                          ),
                          pw.Text(""),
                          pw.Text(""),
                          pw.Text(""),
                        ],
                      ),
                    );
                  }

                  final qty = _toDouble(task['qty'] ?? task['quantity'] ?? 1);
                  final unitPrice = _toDouble(task['price']);
                  final lineTotal = qty * unitPrice;
                  final name = (task['name'] ?? task['title'] ?? 'Item')
                      .toString();
                  final category = (task['category'] ?? '').toString().trim();
                  final description = (task['description'] ?? '')
                      .toString()
                      .trim();

                  tableRows.add(
                    pw.TableRow(
                      decoration: const pw.BoxDecoration(
                        border: pw.Border(
                          bottom: pw.BorderSide(
                            color: PdfColors.grey200,
                            width: 0.5,
                          ),
                        ),
                      ),
                      children: [
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                name,
                                style: pw.TextStyle(
                                  fontSize: 10,
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColors.grey900,
                                ),
                              ),
                              if (category.isNotEmpty) ...[
                                pw.SizedBox(height: 3),
                                pw.Container(
                                  padding: const pw.EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: pw.BoxDecoration(
                                    color: PdfColor.fromInt(0xFFF3E8FF),
                                    borderRadius: const pw.BorderRadius.all(
                                      pw.Radius.circular(4),
                                    ),
                                    border: pw.Border.all(
                                      color: PdfColor.fromInt(0xFFE9D5FF),
                                      width: 0.5,
                                    ),
                                  ),
                                  child: pw.Text(
                                    category,
                                    style: pw.TextStyle(
                                      fontSize: 8,
                                      fontWeight: pw.FontWeight.bold,
                                      color: PdfColor.fromInt(0xFF7E22CE),
                                    ),
                                  ),
                                ),
                              ],
                              if (description.isNotEmpty) ...[
                                pw.SizedBox(height: 3),
                                pw.Text(
                                  description,
                                  style: const pw.TextStyle(
                                    fontSize: 8,
                                    color: PdfColors.grey600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          child: pw.Align(
                            alignment: pw.Alignment.center,
                            child: pw.Text(
                              qty == qty.roundToDouble()
                                  ? qty.toInt().toString()
                                  : qty.toStringAsFixed(2),
                              style: const pw.TextStyle(fontSize: 9),
                            ),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          child: pw.Align(
                            alignment: pw.Alignment.centerRight,
                            child: pw.Text(
                              "£${unitPrice.toStringAsFixed(2)}",
                              style: const pw.TextStyle(fontSize: 9),
                            ),
                          ),
                        ),
                        pw.Padding(
                          padding: const pw.EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 8,
                          ),
                          child: pw.Align(
                            alignment: pw.Alignment.centerRight,
                            child: pw.Text(
                              "£${lineTotal.toStringAsFixed(2)}",
                              style: const pw.TextStyle(
                                fontSize: 9,
                                color: PdfColors.grey900,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }
              }
            }

            return [
              pw.Text(
                "Bill To:",
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Text(
                customerGroup.customerName,
                style: const pw.TextStyle(fontSize: 10),
              ),
              if (customerGroup.email.isNotEmpty)
                pw.Text(
                  customerGroup.email,
                  style: const pw.TextStyle(fontSize: 10),
                ),
              if (customerGroup.phone.isNotEmpty)
                pw.Text(
                  customerGroup.phone,
                  style: const pw.TextStyle(fontSize: 10),
                ),
              pw.SizedBox(height: 24),

              pw.Table(
                columnWidths: const {
                  0: pw.FlexColumnWidth(6),
                  1: pw.FlexColumnWidth(2),
                  2: pw.FlexColumnWidth(2),
                  3: pw.FlexColumnWidth(2),
                },
                children: tableRows,
              ),

              pw.SizedBox(height: 20),
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.end,
                children: [
                  pw.Container(
                    width: 240,
                    padding: const pw.EdgeInsets.all(12),
                    decoration: pw.BoxDecoration(
                      color: PdfColor.fromInt(0xFFF9FAFB),
                      borderRadius: const pw.BorderRadius.all(
                        pw.Radius.circular(8),
                      ),
                      border: pw.Border.all(
                        color: PdfColors.grey200,
                        width: 0.5,
                      ),
                    ),
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                      children: [
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text(
                              "Subtotal:",
                              style: const pw.TextStyle(
                                fontSize: 10,
                                color: PdfColors.grey700,
                              ),
                            ),
                            pw.Text(
                              "£${totalSubtotal.toStringAsFixed(2)}",
                              style: pw.TextStyle(
                                fontSize: 10,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.grey900,
                              ),
                            ),
                          ],
                        ),
                        if (totalVat > 0) ...[
                          pw.SizedBox(height: 6),
                          pw.Row(
                            mainAxisAlignment:
                                pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text(
                                "VAT:",
                                style: const pw.TextStyle(
                                  fontSize: 10,
                                  color: PdfColors.grey700,
                                ),
                              ),
                              pw.Text(
                                "£${totalVat.toStringAsFixed(2)}",
                                style: pw.TextStyle(
                                  fontSize: 10,
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColors.grey900,
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (totalDiscount > 0) ...[
                          pw.SizedBox(height: 6),
                          pw.Row(
                            mainAxisAlignment:
                                pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text(
                                "Discount:",
                                style: const pw.TextStyle(
                                  fontSize: 10,
                                  color: PdfColors.grey700,
                                ),
                              ),
                              pw.Text(
                                "-£${totalDiscount.toStringAsFixed(2)}",
                                style: pw.TextStyle(
                                  fontSize: 10,
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColors.red700,
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (totalPaid > 0) ...[
                          pw.SizedBox(height: 6),
                          pw.Row(
                            mainAxisAlignment:
                                pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text(
                                "Amount Paid:",
                                style: const pw.TextStyle(
                                  fontSize: 10,
                                  color: PdfColors.grey700,
                                ),
                              ),
                              pw.Text(
                                "-£${totalPaid.toStringAsFixed(2)}",
                                style: pw.TextStyle(
                                  fontSize: 10,
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColors.green700,
                                ),
                              ),
                            ],
                          ),
                        ],
                        pw.SizedBox(height: 8),
                        pw.Divider(thickness: 0.5, color: PdfColors.grey300),
                        pw.SizedBox(height: 6),
                        pw.Row(
                          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                          children: [
                            pw.Text(
                              totalPaid > 0
                                  ? "Balance Due (GBP):"
                                  : "Total Amount Due (GBP):",
                              style: pw.TextStyle(
                                fontSize: 11,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColor.fromInt(0xFF2563EB),
                              ),
                            ),
                            pw.Text(
                              "£${(totalPaid > 0 ? remainingAmount : totalAmount).toStringAsFixed(2)}",
                              style: pw.TextStyle(
                                fontSize: 11,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColor.fromInt(0xFF2563EB),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              if (tenantInfo['bankDetails'] != null) ...[
                pw.SizedBox(height: 32),
                pw.Text(
                  "Payment Information:",
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 4),
                if (tenantInfo['bankDetails']['accountName'] != null)
                  _pdfInfoRow(
                    "Account Name:",
                    tenantInfo['bankDetails']['accountName'],
                    size: 9,
                  ),
                if (tenantInfo['bankDetails']['accountNumber'] != null)
                  _pdfInfoRow(
                    "Account Number:",
                    tenantInfo['bankDetails']['accountNumber'],
                    size: 9,
                  ),
                if (tenantInfo['bankDetails']['sortCode'] != null)
                  _pdfInfoRow(
                    "Sort Code:",
                    tenantInfo['bankDetails']['sortCode'],
                    size: 9,
                  ),
                _pdfInfoRow("Reference:", invoiceRef, size: 9),
              ],

              // ── Payment Methods Accepted ──────────────────────────────────────
              ...(() {
                // Collect payment methods from all jobs in batch (deduplicated).
                final Set<String> methodSet = {};
                for (var job in jobs) {
                  final dynamic raw = job['allowedPaymentMethods'];
                  if (raw is List) {
                    for (var m in raw) methodSet.add(m.toString());
                  }
                }
                if (methodSet.isEmpty) return <pw.Widget>[];

                String methodLabel(String m) {
                  switch (m) {
                    case 'cash':
                      return 'Cash';
                    case 'bank_transfer':
                      return 'Bank Transfer';
                    case 'card_payment':
                    case 'online_payment':
                      return 'Online Payment';
                    default:
                      return m
                          .split('_')
                          .map(
                            (w) => w.isEmpty
                                ? w
                                : w[0].toUpperCase() + w.substring(1),
                          )
                          .join(' ');
                  }
                }

                return [
                  pw.SizedBox(height: 16),
                  pw.Text(
                    "Payment Methods Accepted:",
                    style: pw.TextStyle(
                      fontSize: 10,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    methodSet.map(methodLabel).join(' · '),
                    style: const pw.TextStyle(
                      fontSize: 9,
                      color: PdfColors.grey700,
                    ),
                  ),
                ];
              })(),

              pw.SizedBox(height: 20),
              pw.Text(
                "Please use the manual payment feature to mark payment as complete once paid.",
                style: const pw.TextStyle(
                  fontSize: 8,
                  color: PdfColors.grey700,
                ),
              ),
              ...(() {
                final jobWithTerms = jobs.firstWhere(
                  (j) =>
                      j['includeTerms'] == true || j['includeTerms'] == 'true',
                  orElse: () => <String, dynamic>{},
                );

                if (jobWithTerms.isNotEmpty) {
                  final termsData = tenantInfo['termsAndConditions'] ?? {};
                  final versions = termsData['versions'] as List? ?? [];
                  String? termsContent;

                  String? targetVersionId =
                      jobWithTerms['termsVersionId']?.toString() ??
                      termsData['currentVersionId']?.toString();

                  if (targetVersionId != null && targetVersionId.isNotEmpty) {
                    final version = versions.firstWhere(
                      (v) => v is Map && v['id']?.toString() == targetVersionId,
                      orElse: () => null,
                    );
                    if (version != null && version is Map) {
                      termsContent = version['content']?.toString();
                    }
                  }

                  if (termsContent == null && versions.isNotEmpty) {
                    // Fallback to latest by sorting
                    final sortedVersions = List<dynamic>.from(versions)
                      ..sort((a, b) {
                        final aTime = (a is Map && a['createdAt'] != null)
                            ? a['createdAt'].millisecondsSinceEpoch
                            : 0;
                        final bTime = (b is Map && b['createdAt'] != null)
                            ? b['createdAt'].millisecondsSinceEpoch
                            : 0;
                        return bTime.compareTo(aTime);
                      });
                    if (sortedVersions.first is Map) {
                      termsContent = sortedVersions.first['content']
                          ?.toString();
                    }
                  }

                  if (termsContent != null && termsContent.isNotEmpty) {
                    return [
                      pw.SizedBox(height: 24),
                      pw.Divider(thickness: 0.5, color: PdfColors.grey300),
                      pw.SizedBox(height: 12),
                      pw.Text(
                        "Terms & Conditions",
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColor.fromInt(0xFF4285F4),
                        ),
                      ),
                      pw.SizedBox(height: 6),
                      ..._buildMarkdownPdf(termsContent),
                    ];
                  }
                }
                return <pw.Widget>[];
              })(),
            ];
          },
        ),
      );

      await file.writeAsBytes(await pdf.save());
      // Direct download using FilePicker
      await FilePicker.platform.saveFile(
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: ['pdf'],
        bytes: await pdf.save(),
      );
      AppSnackbar().show(
        title: "Success",
        message: "Invoice PDF downloaded and ready to view",
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to generate PDF: $e",
        type: SnackType.error,
      );
    } finally {
      isGeneratingPdf.value = false;
      generatingPdfJobId.value = "";
    }
  }

  pw.Widget _pdfHeaderCell(
    String text, {
    pw.Alignment align = pw.Alignment.centerLeft,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Align(
        alignment: align,
        child: pw.Text(
          text,
          style: pw.TextStyle(
            color: PdfColors.white,
            fontWeight: pw.FontWeight.bold,
            fontSize: 10,
          ),
        ),
      ),
    );
  }

  pw.Widget _pdfCell(
    String text, {
    pw.Alignment align = pw.Alignment.centerLeft,
    bool bold = false,
    double size = 9,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.all(6),
      child: pw.Align(
        alignment: align,
        child: pw.Text(
          text,
          style: pw.TextStyle(
            fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
            fontSize: size,
          ),
        ),
      ),
    );
  }

  pw.Widget _pdfInfoRow(String label, String value, {double size = 10}) {
    return pw.Row(
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        pw.Text(
          label,
          style: pw.TextStyle(fontSize: size, color: PdfColors.grey700),
        ),
        pw.SizedBox(width: 8),
        pw.Text(
          value,
          style: pw.TextStyle(fontSize: size, fontWeight: pw.FontWeight.bold),
        ),
      ],
    );
  }

  Future<void> sendBulkInvoices() async {
    if (selectedJobIds.isEmpty) return;

    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return;

    isProcessing.value = true;
    processingMessage.value =
        "Processing invoices for ${selectedJobIds.length} jobs...";
    SendingInvoiceProgressDialog.show(
      title: "Sending Invoices",
      message:
          "Please wait, preparing and sending invoices for ${selectedJobIds.length} jobs. This may take a few moments...",
    );

    try {
      // 1. Fetch all selected jobs and their tasks
      final jobIdsList = selectedJobIds.toList();
      final List<Map<String, dynamic>> allSelectedJobs = [];
      for (var i = 0; i < jobIdsList.length; i += 30) {
        final end = (i + 30 < jobIdsList.length) ? i + 30 : jobIdsList.length;
        final chunk = jobIdsList.sublist(i, end);
        final jobsSnap = await _db
            .collection('jobs')
            .where(FieldPath.documentId, whereIn: chunk)
            .get();
        allSelectedJobs.addAll(
          jobsSnap.docs.map((d) {
            final data = d.data();
            data['id'] = d.id;
            return data;
          }).toList(),
        );
      }

      final allTasks = await fetchTasksForJobs(jobIdsList);

      // 2. Group by customer
      final Map<String, List<Map<String, dynamic>>> customerGroupsMap = {};
      for (var job in allSelectedJobs) {
        final cId = job['customerId'] ?? 'unknown';
        customerGroupsMap.putIfAbsent(cId, () => []).add(job);
      }

      // 3. For each customer, send combined invoice
      int successCount = 0;
      final authHeaders = await _getAuthHeaders();

      for (var entry in customerGroupsMap.entries) {
        final cId = entry.key;
        final customerJobs = entry.value;

        // Attach tasks to each job
        for (var job in customerJobs) {
          job['tasks'] = getJobTasks(job, allFetchedTasks: allTasks);
        }

        // Get customer data
        final customerGroup = customerGroups.firstWhereOrNull(
          (g) => g.customerId == cId,
        );
        if (customerGroup == null) continue;

        // Restore renderAmount and renderType from local state
        for (var job in customerJobs) {
          final localJob =
              customerGroup.pendingJobs.firstWhereOrNull(
                (j) => j['id'] == job['id'],
              ) ??
              customerGroup.sentJobs.firstWhereOrNull(
                (j) => j['id'] == job['id'],
              );
          if (localJob != null) {
            job['renderAmount'] = localJob['renderAmount'];
            job['renderType'] = localJob['renderType'];
          }
        }

        final customerData = {
          'id': cId,
          'fullName': customerGroup.customerName,
          'name': customerGroup.customerName,
          'email': customerGroup.email,
          'phoneNumber': customerGroup.phone,
          'phone': customerGroup.phone,
        };

        final bool sendSMS =
            tenantInfo['invoicingAutomation']?['sendSMS'] == true;

        if (customerGroup.email.isEmpty &&
            (!sendSMS || customerGroup.phone.isEmpty)) {
          debugPrint(
            "[InvoiceHub] Skipping customer ${customerGroup.customerName}: missing contact details",
          );
          continue;
        }

        // Create consolidated payment link (if applicable)
        String? paymentLink;
        final totalAmount = customerJobs.fold(
          0.0,
          (sum, j) => sum + _toDouble(j['renderAmount'] ?? j['totalAmount']),
        );
        final safeRecordId = cId.length > 5 ? cId.substring(0, 5) : cId;
        final String firstJobId =
            (customerJobs.isNotEmpty
                    ? (customerJobs.first['id'] ??
                          customerJobs.first['jobId'] ??
                          '')
                    : '')
                .toString();
        if (totalAmount > 0.5 && firstJobId.isNotEmpty) {
          paymentLink = await _createPaymentLink(
            tenantId: tenantId,
            amount: totalAmount,
            description: customerJobs.length == 1
                ? 'Invoice for Job: ${customerJobs.first['title'] ?? firstJobId}'
                : 'Combined Invoice for ${customerJobs.length} Jobs',
            recordId: firstJobId,
            recordType: 'job',
          );
        }

        // Format jobs according to backend sendCombinedInvoiceEmail specification:
        // jobs: array, required. Each: { id, title, totalAmount, tasks[], lineItemGroups[]?, worksOrder? }
        final formattedJobs = customerJobs.map((job) {
          final copy = Map<String, dynamic>.from(job);
          copy['id'] = job['id'] ?? job['jobId'];
          copy['title'] =
              job['title'] ?? job['jobTitle'] ?? 'Job #${job['id']}';
          copy['totalAmount'] = _toDouble(
            job['renderAmount'] ?? job['totalAmount'] ?? 0.0,
          );
          copy['tasks'] = (job['tasks'] as List<dynamic>?) ?? [];
          if (job['lineItemGroups'] != null) {
            copy['lineItemGroups'] = job['lineItemGroups'];
          }
          if (job['worksOrder'] != null) {
            copy['worksOrder'] = job['worksOrder'];
          }
          return copy;
        }).toList();

        final tenantData = <String, dynamic>{
          'id': tenantId,
          'tenantId': tenantId,
          'businessName':
              tenantInfo['businessName'] ?? tenantInfo['name'] ?? '',
          'logoUrl': tenantInfo['logoUrl'],
          'address': tenantInfo['address'],
          'phone': tenantInfo['phone'] ?? tenantInfo['phoneNumber'],
          'bankDetails': tenantInfo['bankDetails'],
          'ownerUid': tenantInfo['ownerUid'],
          ...tenantInfo,
        };

        final manualInvoiceId =
            'bulk_${safeRecordId}_${DateFormat('HHmmss').format(DateTime.now())}';

        // 1. sendCombinedInvoiceEmail — HTTP POST (not callable)
        // URL: …/sendCombinedInvoiceEmail, requires header Authorization: Bearer <Firebase ID token>
        bool emailSuccess = false;
        if (customerGroup.email.isNotEmpty) {
          final emailPayload = {
            'jobs': formattedJobs,
            'tenantData': tenantData,
            'customerData': customerData,
            if (paymentLink != null && paymentLink.isNotEmpty)
              'paymentLink': paymentLink,
            'frontendUrl': ApiConfig.webUrl,
            'manualInvoiceId': manualInvoiceId,
          };
          final serializedEmailPayload = _makeJsonSerializable({
            ...emailPayload,
            'data': emailPayload,
          });

          try {
            debugPrint(
              "[InvoiceHub] Sending combined email to ${customerGroup.email} via ${ApiConfig.sendCombinedInvoiceEmailUrl}",
            );
            var emailResponse = await http.post(
              Uri.parse(ApiConfig.sendCombinedInvoiceEmailUrl),
              headers: authHeaders,
              body: jsonEncode(serializedEmailPayload),
            );

            // If unauthorized (401), force-refresh token and retry once
            if (emailResponse.statusCode == 401) {
              debugPrint(
                "[InvoiceHub] 401 received from sendCombinedInvoiceEmail, refreshing token and retrying...",
              );
              final freshHeaders = await _getAuthHeaders();
              emailResponse = await http.post(
                Uri.parse(ApiConfig.sendCombinedInvoiceEmailUrl),
                headers: freshHeaders,
                body: jsonEncode(serializedEmailPayload),
              );
            }

            if (emailResponse.statusCode == 200) {
              debugPrint(
                "[InvoiceHub] sendCombinedInvoiceEmail succeeded (200) for ${customerGroup.customerName}",
              );
              emailSuccess = true;
            } else {
              debugPrint(
                "[InvoiceHub] sendCombinedInvoiceEmail failed (${emailResponse.statusCode}): ${emailResponse.body}",
              );
            }
          } catch (e) {
            debugPrint(
              "[InvoiceHub] Error calling sendCombinedInvoiceEmail: $e",
            );
          }
        }

        // 2. sendInvoiceSMS — callable (httpsCallable(functions, 'sendInvoiceSMS')), single-job only
        // Loop sendInvoiceSMS per job
        bool smsSuccess = false;
        if (sendSMS && customerGroup.phone.isNotEmpty) {
          debugPrint(
            "[InvoiceHub] Sending invoice SMS per job for ${customerGroup.customerName} (${customerJobs.length} jobs)",
          );
          final smsCallable = FirebaseFunctions.instanceFor(
            region: 'us-central1',
          ).httpsCallable('sendInvoiceSMS');

          final smsResults = await Future.wait(
            customerJobs.map((job) async {
              try {
                final jobMap = {
                  'id': job['id'],
                  'jobid': job['id'],
                  'title':
                      job['title'] ?? job['jobTitle'] ?? 'Job #${job['id']}',
                  'totalAmount': _toDouble(
                    job['renderAmount'] ?? job['totalAmount'] ?? 0.0,
                  ),
                  'paymentRecords': job['paymentRecords'] ?? [],
                  'paymentTerms': job['paymentTerms'],
                  'tenantId': tenantId,
                  'tasks': (job['tasks'] as List<dynamic>?) ?? [],
                  if (job['lineItemGroups'] != null)
                    'lineItemGroups': job['lineItemGroups'],
                  if (job['worksOrder'] != null)
                    'worksOrder': job['worksOrder'],
                };

                final smsJobData = _makeJsonSerializable({
                  'job': jobMap,
                  'tenantData': {
                    'id': tenantId,
                    'tenantId': tenantId,
                    'businessName':
                        tenantInfo['businessName'] ?? tenantInfo['name'] ?? '',
                  },
                  'customerData': {
                    'id': cId,
                    'fullName': customerGroup.customerName,
                    'phoneNumber': customerGroup.phone,
                    'phone': customerGroup.phone,
                  },
                  'invoiceType': job['renderType'] ?? 'full',
                  if (paymentLink != null && paymentLink.isNotEmpty)
                    'paymentLink': paymentLink,
                  'frontendUrl': ApiConfig.webUrl,
                });

                final res = await smsCallable.call(smsJobData);
                debugPrint(
                  "[InvoiceHub] sendInvoiceSMS callable succeeded for job ${job['id']}: ${res.data}",
                );
                return true;
              } catch (e) {
                debugPrint(
                  "[InvoiceHub] sendInvoiceSMS callable failed for job ${job['id']}: $e",
                );
                return false;
              }
            }),
          );

          smsSuccess = smsResults.any((res) => res == true);
        }

        final customerSuccess = emailSuccess || smsSuccess;

        if (customerSuccess) {
          successCount++;
          // Update jobs and create invoices for deposits
          for (var job in customerJobs) {
            final String renderType = job['renderType'] ?? "full";
            if (renderType == "full") {
              final updateData = <String, dynamic>{
                'invoiceSent': true,
                'invoiceSentAt': FieldValue.serverTimestamp(),
                'paymentStatus': 'pending',
              };
              if (paymentLink != null && paymentLink.isNotEmpty) {
                updateData['paymentLink'] = paymentLink;
              }
              await _db.collection('jobs').doc(job['id']).update(updateData);
            } else {
              // It's a deposit invoice. Create an invoice doc
              final depPct = getDepositPercentage(
                job['paymentTerms'],
                job['depositPercentage'],
              );
              await _db.collection('invoices').add({
                'jobId': job['id'],
                'tenantId': tenantId,
                'customerId': cId,
                'customerName': customerGroup.customerName,
                'amount': _toDouble(job['renderAmount']),
                'originalAmount': _toDouble(job['totalAmount']),
                'type': 'deposit',
                'depositPercentage': depPct,
                'status': 'pending',
                if (paymentLink != null && paymentLink.isNotEmpty)
                  'paymentLink': paymentLink,
                'createdAt': FieldValue.serverTimestamp(),
                'dueDate': Timestamp.fromDate(
                  DateTime.now().add(const Duration(days: 7)),
                ),
              });
            }
          }
        }
      }

      SendingInvoiceProgressDialog.hide();
      isProcessing.value = false;
      processingMessage.value = "";

      if (successCount > 0) {
        clearSelection();
        AppSnackbar().show(
          title: "Success",
          message: "Sent invoices for $successCount customers",
          type: SnackType.success,
        );
      } else {
        throw Exception("Failed to send any invoices");
      }
    } catch (e) {
      SendingInvoiceProgressDialog.hide();
      isProcessing.value = false;
      processingMessage.value = "";
      AppSnackbar().show(
        title: "Error",
        message: "Bulk action failed: $e",
        type: SnackType.error,
      );
    } finally {
      SendingInvoiceProgressDialog.hide();
      isProcessing.value = false;
      processingMessage.value = "";
    }
  }

  List<pw.Widget> _buildMarkdownPdf(String text) {
    final lines = text.split('\n');
    final List<pw.Widget> widgets = [];
    for (var line in lines) {
      if (line.trim().isEmpty) {
        widgets.add(pw.SizedBox(height: 4));
      } else if (line.startsWith('# ')) {
        widgets.add(
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 8, bottom: 4),
            child: pw.Text(
              line.substring(2),
              style: pw.TextStyle(
                fontSize: 12,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.black,
              ),
            ),
          ),
        );
      } else if (line.startsWith('## ')) {
        widgets.add(
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 6, bottom: 3),
            child: pw.Text(
              line.substring(3),
              style: pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.black,
              ),
            ),
          ),
        );
      } else if (line.startsWith('* ')) {
        widgets.add(
          pw.Padding(
            padding: const pw.EdgeInsets.only(left: 8, bottom: 2),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  '- ',
                  style: const pw.TextStyle(
                    fontSize: 8,
                    color: PdfColors.grey700,
                  ),
                ),
                pw.Expanded(child: _parseInlineMarkdown(line.substring(2))),
              ],
            ),
          ),
        );
      } else {
        widgets.add(
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 2),
            child: _parseInlineMarkdown(line),
          ),
        );
      }
    }
    return widgets;
  }

  pw.Widget _parseInlineMarkdown(String text) {
    final spans = <pw.TextSpan>[];
    final parts = text.split('**');
    for (int i = 0; i < parts.length; i++) {
      if (i % 2 == 1) {
        // Bold
        spans.add(
          pw.TextSpan(
            text: parts[i],
            style: pw.TextStyle(
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.grey900,
            ),
          ),
        );
      } else {
        spans.add(
          pw.TextSpan(
            text: parts[i],
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
          ),
        );
      }
    }
    return pw.RichText(text: pw.TextSpan(children: spans));
  }
}
