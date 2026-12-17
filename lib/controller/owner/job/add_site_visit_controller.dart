import 'package:day_done/services/private_event_service.dart';
import 'package:day_done/widget/calendar/private_event_widgets.dart';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/controller/owner/customer/customerscontroller.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:day_done/controller/owner/job/jobs_controller.dart';
import 'package:day_done/routes/routes.dart';

class AddSiteVisitController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ── Form State ──────────────────────────────────────────────────────────────
  var isLoading = false.obs;
  var showNewCustomerFields = false.obs;
  var noTimeRequired = false.obs;
  var isOpenSlot = false.obs;

  // Controllers
  final customerId = "".obs;
  TextEditingController nameController = TextEditingController();
  TextEditingController emailController = TextEditingController();
  TextEditingController phoneController = TextEditingController(text: '+44');
  TextEditingController addressController = TextEditingController();
  TextEditingController customerNotesController = TextEditingController();
  TextEditingController siteVisitNotesController = TextEditingController();

  final scheduledDate = Rxn<DateTime>();
  final scheduledTime = Rxn<TimeOfDay>();

  // ── Helpers ─────────────────────────────────────────────────────────────────
  String get tenantId => AppPreferences.getTenantId() ?? '';

  void reset() {
    isLoading.value = false;
    showNewCustomerFields.value = false;
    noTimeRequired.value = false;
    isOpenSlot.value = false;
    customerId.value = "";
    _resetControllers();
    scheduledDate.value = null;
    scheduledTime.value = null;
  }

  void _resetControllers() {
    try {
      nameController.clear();
    } catch (_) {
      nameController = TextEditingController();
    }
    try {
      emailController.clear();
    } catch (_) {
      emailController = TextEditingController();
    }
    try {
      phoneController.text = '+44';
    } catch (_) {
      phoneController = TextEditingController(text: '+44');
    }
    try {
      addressController.clear();
    } catch (_) {
      addressController = TextEditingController();
    }
    try {
      customerNotesController.clear();
    } catch (_) {
      customerNotesController = TextEditingController();
    }
    try {
      siteVisitNotesController.clear();
    } catch (_) {
      siteVisitNotesController = TextEditingController();
    }
  }


  void onCustomerSelected(String? id) {
    if (id == 'new') {
      showNewCustomerFields.value = true;
      customerId.value = "";
      _clearCustomerFields();
    } else if (id != null && id.isNotEmpty) {
      showNewCustomerFields.value = false;
      customerId.value = id;
      // Pre-fill fields for selected customer
      final customersCtrl = Get.find<CustomersController>();
      final emp = customersCtrl.customers.firstWhereOrNull((c) => c.id == id);
      if (emp != null) {
        nameController.text = emp.name;
        emailController.text = emp.email;
        phoneController.text = emp.phone;
        addressController.text = emp.location;
      }
    } else {
      showNewCustomerFields.value = false;
      customerId.value = "";
      _clearCustomerFields();
    }
  }

  void _clearCustomerFields() {
    try {
      nameController.clear();
    } catch (_) {
      nameController = TextEditingController();
    }
    try {
      emailController.clear();
    } catch (_) {
      emailController = TextEditingController();
    }
    try {
      phoneController.text = '+44';
    } catch (_) {
      phoneController = TextEditingController(text: '+44');
    }
    try {
      addressController.clear();
    } catch (_) {
      addressController = TextEditingController();
    }
  }

  // ── Submission Logic ────────────────────────────────────────────────────────
  Future<void> submit() async {
    // Validation
    if (!isOpenSlot.value) {
      if (!showNewCustomerFields.value && customerId.value.isEmpty) {
        _showError("Please select a customer.");
        return;
      }

      if (showNewCustomerFields.value) {
        if (nameController.text.trim().isEmpty ||
            addressController.text.trim().isEmpty) {
          _showError("Please fill in customer name and address.");
          return;
        }
      }
    }

    if (scheduledDate.value == null) {
      _showError("Please select a date.");
      return;
    }

    if (!noTimeRequired.value && scheduledTime.value == null) {
      _showError("Please select a time or check 'No time required'.");
      return;
    }

    if (tenantId.isEmpty) {
      _showError("Session expired. Please login again.");
      return;
    }

    if (!isOpenSlot.value) {
      final d = scheduledDate.value!;
      final t = noTimeRequired.value ? null : scheduledTime.value;
      final blocked = await PrivateEventService.siteVisitBlockReason(
        tenantId: tenantId,
        scheduledAt: DateTime(
          d.year,
          d.month,
          d.day,
          t?.hour ?? 0,
          t?.minute ?? 0,
        ),
        noTimeRequired: noTimeRequired.value,
      );
      if (blocked != null) {
        await showTimeBlockedDialog(blocked);
        return;
      }
    }

    isLoading.value = true;
    try {
      String finalCustomerId = customerId.value;

      // 1. If creating new customer, add to Firestore first
      if (!isOpenSlot.value && showNewCustomerFields.value) {
        final fullName = nameController.text.trim();
        final nameParts = fullName.split(' ');
        final firstName = nameParts.isNotEmpty ? nameParts[0] : fullName;
        final lastName = nameParts.length > 1
            ? nameParts.sublist(1).join(' ')
            : ' ';

        final customerDoc = await _db.collection('customers').add({
          'firstName': firstName,
          'lastName': lastName,
          'fullName': fullName,
          'email': emailController.text.trim().toLowerCase(),
          'phoneNumber': phoneController.text.trim() == '+44'
              ? ''
              : phoneController.text.trim(),
          'address': addressController.text.trim(),
          'status': 'Active',
          'activeJobs': 0,
          'tenantId': tenantId,
          'createdAt': FieldValue.serverTimestamp(),
        });
        finalCustomerId = customerDoc.id;

        // Update tenant customer count
        await _db.collection('tenants').doc(tenantId).update({
          'customerCount': FieldValue.increment(1),
        });
      }

      // 2. Prepare scheduledAt Timestamp
      DateTime schedAt;
      final d = scheduledDate.value!;
      if (noTimeRequired.value) {
        schedAt = DateTime(d.year, d.month, d.day);
      } else {
        final t = scheduledTime.value!;
        schedAt = DateTime(d.year, d.month, d.day, t.hour, t.minute);
      }

      // 3. Create Site Visit or Slot
      if (isOpenSlot.value) {
        if (noTimeRequired.value) {
          _showError("Time is required for an open slot.");
          isLoading.value = false;
          return;
        }
        await _db.collection('siteVisitSlots').add({
          'tenantId': tenantId,
          'startTime': Timestamp.fromDate(schedAt),
          'endTime': Timestamp.fromDate(
            schedAt.add(const Duration(minutes: 15)),
          ),
          'isAvailable': true,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
          'slotRef': '${schedAt.millisecondsSinceEpoch}',
        });
        _showSuccess("Open slot created successfully!");
      } else {
        final visitNotes = siteVisitNotesController.text.trim();
        final visitData = {
          'tenantId': tenantId,
          'customerId': finalCustomerId,
          'customerName': nameController.text.trim(),
          'customerEmail': emailController.text.trim().toLowerCase(),
          'customerPhone': phoneController.text.trim() == '+44'
              ? ''
              : phoneController.text.trim(),
          'customerAddress': addressController.text.trim(),
          'customerNotes': customerNotesController.text.trim(),
          'siteVisitNotes': visitNotes,
          'internalNotes': visitNotes,
          'notes': visitNotes, // For backward compatibility
          'scheduledAt': Timestamp.fromDate(schedAt),
          'noTimeRequired': noTimeRequired.value,
          'status': 'scheduled',
          'convertedToJobId': null,
          'createdBy': _auth.currentUser?.uid,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        };

        final svDoc = await _db.collection('siteVisits').add(visitData);

        // Also create a Job Card with SV- reference in 'jobs' collection
        const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
        final rand = math.Random();
        final svCode = List.generate(6, (i) => chars[rand.nextInt(chars.length)]).join();
        final svRef = 'SV-$svCode';

        final jobDoc = await _db.collection('jobs').add({
          'tenantId': tenantId,
          'customerId': finalCustomerId,
          'customerName': nameController.text.trim(),
          'title': svRef,
          'jobReference': svRef,
          'isSiteVisit': true,
          'jobKind': 'site_visit',
          'origin': {'siteVisitId': svDoc.id},
          'siteVisitId': svDoc.id,
          'siteVisitDate': Timestamp.fromDate(schedAt),
          'jobType': 'site_visit',
          'type': 'site_visit',
          'status': 'Site Visit',
          'paymentStatus': 'pending',
          // Like web: the visit's date lives in siteVisitDate and the
          // siteVisits record, never in scheduledAt (web would draw it twice).
          'scheduledAt': null,
          'scheduledTime': noTimeRequired.value ? '' : DateFormat('HH:mm').format(schedAt),
          'noTimeRequired': noTimeRequired.value,
          'noDateRequired': false,
          'propertyAddress': addressController.text.trim(),
          'customerAddress': addressController.text.trim(),
          'customerNotes': customerNotesController.text.trim(),
          'internalNotes': visitNotes,
          'siteVisitNotes': visitNotes,
          'totalAmount': 0.0,
          'quoteMode': 'none',
          'hasQuote': false,
          'tags': ['Site Visit'],
          'createdBy': _auth.currentUser?.uid,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Link the job Card ID in the siteVisits document
        await svDoc.update({
          'jobCardId': jobDoc.id,
          'jobId': jobDoc.id,
        });

        _showSuccess("Site visit created successfully!");

        // Select 'Site Visits' filter so when user returns to jobs list, the site visit is visible
        if (Get.isRegistered<JobsController>()) {
          Get.find<JobsController>().selectedFilter.value = 'Site Visits';
        }

        isLoading.value = false;
        if (Get.isBottomSheetOpen == true || Get.isDialogOpen == true) {
          Get.back();
        } else if (Get.context != null && Navigator.of(Get.context!).canPop()) {
          Navigator.of(Get.context!).pop();
        }

        // Automatically navigate to the newly created Job Card
        Get.toNamed(Routes.jobDetails, arguments: jobDoc.id);
        return;
      }

      isLoading.value = false;
      if (Get.isBottomSheetOpen == true || Get.isDialogOpen == true) {
        Get.back();
      } else if (Get.context != null && Navigator.of(Get.context!).canPop()) {
        Navigator.of(Get.context!).pop();
      }
    } catch (e) {
      debugPrint("Error creating site visit: $e");
      _showError("Failed to create site visit: $e");
      isLoading.value = false;
    }
  }

  void _showError(String msg) => AppSnackbar().show(
    title: 'Error',
    message: msg,
    type: SnackType.error,
    position: SnackPosition.BOTTOM,
  );

  void _showSuccess(String msg) => AppSnackbar().show(
    title: 'Success',
    message: msg,
    type: SnackType.success,
    position: SnackPosition.BOTTOM,
  );
}
