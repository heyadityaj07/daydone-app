import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/model/home_job_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/routes/routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CreateJobReportingCardController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── Mode ────────────────────────────────────────────────────────────────
  final String? editCardId;
  CreateJobReportingCardController({this.editCardId});

  // ── Form key ─────────────────────────────────────────────────────────────
  final formKey = GlobalKey<FormState>();

  // ── Form fields ──────────────────────────────────────────────────────────
  final uniqueJobNumberCtrl = TextEditingController();
  final customerNameCtrl = TextEditingController();
  final clientNameCtrl = TextEditingController();
  final clientsJobNumberCtrl = TextEditingController();
  final clientsReferenceNumberCtrl = TextEditingController();
  final jobTypeCtrl = TextEditingController();
  final jobPostcodeCtrl = TextEditingController();
  final vehicleRegistrationCtrl = TextEditingController();
  final vehicleMakeCtrl = TextEditingController();
  final vehicleModelCtrl = TextEditingController();
  final poNumberCtrl = TextEditingController();
  final invoiceNumberCtrl = TextEditingController();
  final jobProofCodeCtrl = TextEditingController();
  final deviceSerialNumberCtrl = TextEditingController();
  final deviceImeiNumberCtrl = TextEditingController();
  final jobPriceCtrl = TextEditingController();

  final Rxn<DateTime> jobDate = Rxn<DateTime>();
  final RxBool didTheJobComplete = false.obs;
  final RxBool didTheJobGetCancelled = false.obs;
  final RxBool didTheJobGetInvoiced = false.obs;

  // Passed from wizard
  HomeJobModel? initialJob;
  List<String> engineerIds = [];
  List<String> engineerNames = [];

  final RxBool isSaving = false.obs;

  @override
  void onInit() {
    super.onInit();
    
    // Check arguments from Wizard
    if (Get.arguments != null) {
      final args = Get.arguments as Map<String, dynamic>;
      initialJob = args['initialJob'] as HomeJobModel?;
      engineerIds = (args['engineerIds'] as List<dynamic>?)?.cast<String>() ?? [];
      engineerNames = (args['engineerNames'] as List<dynamic>?)?.cast<String>() ?? [];
    }

    if (editCardId != null) {
      _loadExistingCard(editCardId!);
    } else if (initialJob != null) {
      _prefillFromWizard();
    }
  }

  @override
  void onClose() {
    uniqueJobNumberCtrl.dispose();
    customerNameCtrl.dispose();
    clientNameCtrl.dispose();
    clientsJobNumberCtrl.dispose();
    clientsReferenceNumberCtrl.dispose();
    jobTypeCtrl.dispose();
    jobPostcodeCtrl.dispose();
    vehicleRegistrationCtrl.dispose();
    vehicleMakeCtrl.dispose();
    vehicleModelCtrl.dispose();
    poNumberCtrl.dispose();
    invoiceNumberCtrl.dispose();
    jobProofCodeCtrl.dispose();
    deviceSerialNumberCtrl.dispose();
    deviceImeiNumberCtrl.dispose();
    jobPriceCtrl.dispose();
    super.onClose();
  }

  void _prefillFromWizard() {
    final job = initialJob!;
    uniqueJobNumberCtrl.text = job.jobReference.isNotEmpty ? job.jobReference : job.jobid;
    customerNameCtrl.text = job.customerName;
    jobDate.value = job.scheduledAt ?? DateTime.now();
    jobPriceCtrl.text = job.totalAmount > 0 ? job.totalAmount.toStringAsFixed(2) : '';
  }

  Future<void> _loadExistingCard(String id) async {
    try {
      final doc = await _db.collection('jobReportingCards').doc(id).get();
      if (!doc.exists) return;
      final data = doc.data()!;
      final formData = data['formData'] as Map<String, dynamic>? ?? {};

      uniqueJobNumberCtrl.text = formData['uniqueJobNumber'] ?? '';
      customerNameCtrl.text = formData['customerName'] ?? data['customerName'] ?? '';
      clientNameCtrl.text = formData['clientsCustomer'] ?? formData['clientName'] ?? '';
      clientsJobNumberCtrl.text = formData['clientsJobNumber'] ?? '';
      clientsReferenceNumberCtrl.text = formData['clientsReferenceNumber'] ?? formData['clientsRefNumber'] ?? '';
      jobTypeCtrl.text = formData['jobType'] ?? '';
      jobPostcodeCtrl.text = formData['jobPostcode'] ?? '';
      vehicleRegistrationCtrl.text = formData['vehicleRegistration'] ?? '';
      vehicleMakeCtrl.text = formData['vehicleMake'] ?? '';
      vehicleModelCtrl.text = formData['vehicleModel'] ?? '';
      poNumberCtrl.text = formData['poNumber'] ?? '';
      invoiceNumberCtrl.text = formData['invoiceNumber'] ?? '';
      jobProofCodeCtrl.text = formData['jobProofCode'] ?? '';
      deviceSerialNumberCtrl.text = formData['deviceSerialNumber'] ?? '';
      deviceImeiNumberCtrl.text = formData['deviceImeiNumber'] ?? '';
      jobPriceCtrl.text = formData['jobPrice'] ?? '';

      final rawDate = formData['jobDate'] ?? data['createdAt'];
      if (rawDate is Timestamp) jobDate.value = rawDate.toDate();

      didTheJobComplete.value = formData['didTheJobComplete'] == true;
      didTheJobGetCancelled.value = formData['didTheJobGetCancelled'] == true;
      didTheJobGetInvoiced.value = formData['didTheJobGetInvoiced'] == true;

      engineerIds = (data['engineerIds'] as List?)?.cast<String>() ?? [];
      engineerNames = (data['engineerNames'] as List?)?.cast<String>() ?? [];

    } catch (e) {
      debugPrint('Error loading card: $e');
    }
  }

  Future<void> pickJobDate(BuildContext context) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: jobDate.value ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) jobDate.value = picked;
  }

  Future<void> saveCard({required bool asDraft}) async {
    if (!formKey.currentState!.validate()) return;

    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) {
      AppSnackbar().show(title: 'Error', message: 'Session expired.', type: SnackType.error);
      return;
    }

    isSaving.value = true;
    try {
      final payload = <String, dynamic>{
        'tenantId': tenantId,
        'customerName': customerNameCtrl.text.trim(),
        'customerAddress': initialJob?.customerAddress ?? '', // from wizard
        'engineerIds': engineerIds,
        'engineerNames': engineerNames,
        'engineerName': engineerNames.firstOrNull ?? '',
        'engineerId': engineerIds.firstOrNull ?? '',
        'isDraft': asDraft,
        'formData': {
          'uniqueJobNumber': uniqueJobNumberCtrl.text.trim(),
          'customerName': customerNameCtrl.text.trim(),
          'clientName': clientNameCtrl.text.trim(), // keeping for backward compatibility
          'clientsCustomer': clientNameCtrl.text.trim(),
          'clientsJobNumber': clientsJobNumberCtrl.text.trim(),
          'clientsReferenceNumber': clientsReferenceNumberCtrl.text.trim(),
          'jobType': jobTypeCtrl.text.trim(),
          'jobPostcode': jobPostcodeCtrl.text.trim(),
          'vehicleRegistration': vehicleRegistrationCtrl.text.trim(),
          'vehicleMake': vehicleMakeCtrl.text.trim(),
          'vehicleModel': vehicleModelCtrl.text.trim(),
          'poNumber': poNumberCtrl.text.trim(),
          'invoiceNumber': invoiceNumberCtrl.text.trim(),
          'jobProofCode': jobProofCodeCtrl.text.trim(),
          'deviceSerialNumber': deviceSerialNumberCtrl.text.trim(),
          'deviceImeiNumber': deviceImeiNumberCtrl.text.trim(),
          'jobPrice': jobPriceCtrl.text.trim(),
          'jobDate': jobDate.value != null ? Timestamp.fromDate(jobDate.value!) : null,
          'status': 'pending',
          'jobRef': uniqueJobNumberCtrl.text.trim(), // fallback 
          'didTheJobComplete': didTheJobComplete.value,
          'didTheJobGetCancelled': didTheJobGetCancelled.value,
          'didTheJobGetInvoiced': didTheJobGetInvoiced.value,
        },
      };

      if (editCardId != null) {
        payload['updatedAt'] = FieldValue.serverTimestamp();
        await _db.collection('jobReportingCards').doc(editCardId).update(payload);
      } else {
        payload['createdAt'] = FieldValue.serverTimestamp();
        await _db.collection('jobReportingCards').add(payload);
      }

      AppSnackbar().show(
        title: asDraft ? 'Saved as Draft' : 'Card Submitted',
        message: asDraft ? 'Card saved as draft.' : 'Card submitted successfully.',
        type: SnackType.success,
      );
      
      // Go back twice: dismiss Details form, then dismiss Wizard
      Get.until((route) => route.settings.name == Routes.jobReportingCards || route.isFirst);
    } catch (e) {
      AppSnackbar().show(title: 'Error', message: 'Failed to save card: $e', type: SnackType.error);
    } finally {
      isSaving.value = false;
    }
  }
}
