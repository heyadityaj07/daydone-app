import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/api_config.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/model/enquiry_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import 'dart:math' as math;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:day_done/controller/owner/job/jobs_controller.dart';
import 'package:day_done/model/customer_model.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/views/user-customer/dialog/customer_details_dialog.dart';

class EnquiriesController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  RxList<EnquiryModel> enquiries = <EnquiryModel>[].obs;
  RxBool isLoading = true.obs;
  RxBool isCreatingJob = false.obs;

  // New variables for Settings
  RxBool isSavingSettings = false.obs;
  RxBool sendEmail = true.obs;
  RxBool sendSMS = false.obs;
  RxList<String> reminderIntervals = <String>[].obs;

  RxInt selectedTab = 0.obs;
  RxString enquiryLink = "".obs;
  RxString activeFilter = 'all'.obs;

  String getLifecycleStage(EnquiryModel e) {
    final infoState = e.infoRequest.isNotEmpty
        ? e.infoRequest
        : (e.status == 'info_requested' ? 'requested' : 'none');
    if (e.status == 'converted') return 'converted';
    if (infoState == 'requested') return 'info_requested';
    if (e.status == 'contacted') return 'contacted';
    return 'new';
  }

  List<EnquiryModel> get filteredEnquiries {
    return enquiries.where((e) {
      if (activeFilter.value == 'all') return true;
      final lifecycleStage = getLifecycleStage(e);
      return activeFilter.value == lifecycleStage;
    }).toList();
  }

  int countForFilter(String filter) {
    if (filter == 'all') return enquiries.length;
    return enquiries.where((e) => getLifecycleStage(e) == filter).length;
  }

  @override
  void onInit() {
    super.onInit();
    _setupEnquiryLink();
    listenToEnquiries();
    fetchTenantSettings();
  }

  void _setupEnquiryLink() {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId != null && tenantId.isNotEmpty) {
      enquiryLink.value = '${ApiConfig.webUrl}enquiry/$tenantId';
    }
  }

  Future<void> previewEnquiryForm() async {
    if (enquiryLink.value.isEmpty) return;

    final uri = Uri.parse(enquiryLink.value);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);

    if (!launched) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Could not open the preview link.',
        position: SnackPosition.TOP,
        type: SnackType.error,
      );
    }
  }

  void fetchTenantSettings() async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return;
    try {
      final docSnap = await _firestore
          .collection('tenants')
          .doc(tenantId)
          .get();
      if (docSnap.exists) {
        final data = docSnap.data();
        if (data != null && data['siteVisitSettings'] != null) {
          final settings = data['siteVisitSettings'];
          sendEmail.value = settings['sendEmail'] ?? true;
          sendSMS.value = settings['sendSMS'] ?? false;
          if (settings['reminderIntervals'] != null) {
            reminderIntervals.assignAll(
              List<String>.from(settings['reminderIntervals']),
            );
          }
        }
      }
    } catch (e) {
      debugPrint("Error fetching tenant settings: $e");
    }
  }

  Future<void> saveReminderSettings() async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return;

    isSavingSettings.value = true;
    try {
      await _firestore.collection('tenants').doc(tenantId).update({
        'siteVisitSettings': {
          'sendEmail': sendEmail.value,
          'sendSMS': sendSMS.value,
          'reminderIntervals': reminderIntervals.toList(),
        },
      });
      AppSnackbar().show(
        title: 'Success',
        message: 'Settings saved!',
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint("Error saving settings: $e");
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to save settings',
        type: SnackType.error,
      );
    } finally {
      isSavingSettings.value = false;
    }
  }

  void toggleReminderInterval(String interval) {
    if (reminderIntervals.contains(interval)) {
      reminderIntervals.remove(interval);
    } else {
      reminderIntervals.add(interval);
    }
    saveReminderSettings();
  }

  void listenToEnquiries() {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return;
    _firestore
        .collection('enquiries')
        .where('tenantId', isEqualTo: tenantId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen(
          (QuerySnapshot snapshot) {
            final List<EnquiryModel> loadedEnquiries = snapshot.docs
                .map((doc) => EnquiryModel.fromFirestore(doc))
                .toList();

            enquiries.assignAll(loadedEnquiries);
            isLoading.value = false;
          },
          onError: (error) {
            debugPrint("Error listening to enquiries: $error");
            isLoading.value = false;
          },
        );
  }

  void updateStatus(String id, String newStatus) async {
    // Optimistic UI update
    final index = enquiries.indexWhere((e) => e.id == id);
    if (index != -1) {
      final enq = enquiries[index];
      if (newStatus.toLowerCase() == 'info_requested') {
        enquiries[index] = enq.copyWith(
          infoRequest: 'requested',
          infoRequestSentAt: DateTime.now(),
        );
      } else {
        enquiries[index] = enq.copyWith(
          status: newStatus.toLowerCase(),
          infoRequest:
              'none', // clear info request so it doesn't override status
        );
      }
    }

    try {
      final Map<String, dynamic> updates = {};

      if (newStatus.toLowerCase() == 'info_requested') {
        // Info Requested: set infoRequest field + timestamp (same as web)
        updates['infoRequest'] = 'requested';
        updates['infoRequestSentAt'] = FieldValue.serverTimestamp();
        updates['updatedAt'] = FieldValue.serverTimestamp();
      } else {
        updates['status'] = newStatus.toLowerCase();
        updates['infoRequest'] =
            'none'; // clear info request so it doesn't override status
        updates['updatedAt'] = FieldValue.serverTimestamp();
      }

      await _firestore.collection('enquiries').doc(id).update(updates);
      AppSnackbar().show(
        title: 'Success',
        message: 'Status updated to $newStatus',
        type: SnackType.success,
      );
    } catch (e) {
      debugPrint('updateStatus error: $e');
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to update status',
        type: SnackType.error,
      );
    }
  }

  Future<void> emailCustomerDirectly(String email) async {
    if (email.isEmpty) return;
    final emailUri = Uri(
      scheme: 'mailto',
      path: email,
      queryParameters: <String, String>{'subject': 'Regarding your enquiry'},
    );

    try {
      final launched = await launchUrl(
        emailUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        throw 'Could not launch URL';
      }
    } catch (e) {
      await Clipboard.setData(ClipboardData(text: email));
      AppSnackbar().show(
        title: 'Copied',
        message: 'Email copied to clipboard (No email client available).',
        type: SnackType.info,
      );
    }
  }

  Future<void> callCustomerDirectly(String phone) async {
    if (phone.isEmpty) return;
    final phoneUri = Uri(scheme: 'tel', path: phone);

    try {
      final launched = await launchUrl(
        phoneUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        throw 'Could not launch URL';
      }
    } catch (e) {
      await Clipboard.setData(ClipboardData(text: phone));
      AppSnackbar().show(
        title: 'Copied',
        message: 'Phone number copied to clipboard (No dialer app available).',
        type: SnackType.info,
      );
    }
  }

  Future<void> deleteEnquiry(String id) async {
    try {
      await _firestore.collection('enquiries').doc(id).delete();

      // Pop the details screen only if there's something to pop
      if (Get.currentRoute != '/home') {
        Get.back();
      }

      // Let navigation fully complete before showing snackbar
      await Future.delayed(const Duration(milliseconds: 300));

      AppSnackbar().show(
        title: 'Success',
        message: 'Enquiry deleted successfully',
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to delete enquiry',
        type: SnackType.error,
      );
    }
  }

  Future<void> copyInfoRequestLink(EnquiryModel enquiry) async {
    final url = '${ApiConfig.webUrl}request-info/${enquiry.id}';

    await Clipboard.setData(ClipboardData(text: url));

    if (enquiry.status != 'converted') {
      try {
        await _firestore.collection('enquiries').doc(enquiry.id).update({
          'infoRequest': 'requested',
          'status': 'info_requested',
          'infoRequestSentAt': FieldValue.serverTimestamp(),
        });
      } catch (e) {
        debugPrint("Error updating infoRequest state: $e");
      }
    }

    AppSnackbar().show(
      title: 'Success',
      message: 'Link copied to clipboard',
      type: SnackType.success,
    );
  }

  RxSet<String> creatingJobIds = <String>{}.obs;
  RxSet<String> convertingVisitIds = <String>{}.obs;

  // ─────────────────────────────────────────
  //  CREATE JOB FROM ENQUIRY
  // ─────────────────────────────────────────
  Future<void> createJobFromEnquiry(EnquiryModel enquiry) async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Session expired. Please login again.',
        type: SnackType.error,
      );
      return;
    }

    creatingJobIds.add(enquiry.id); // was: isCreatingJob.value = true;

    isCreatingJob.value = true;

    try {
      // ── 1. Resolve display name ──
      String firstName = enquiry.firstName.isNotEmpty
          ? enquiry.firstName
          : (enquiry.name.trim().split(' ').firstOrNull ?? '');
      String lastName = enquiry.lastName.isNotEmpty
          ? enquiry.lastName
          : (enquiry.name.trim().split(' ').length > 1
                ? enquiry.name.trim().split(' ').sublist(1).join(' ')
                : '');
      final String fullName =
          '${firstName.trim()} ${lastName.trim()}'.trim().isNotEmpty
          ? '${firstName.trim()} ${lastName.trim()}'.trim()
          : enquiry.name.trim();

      // ── 2. Check if customer already exists (by email) ──
      String customerId;
      Map<String, dynamic> customerData;

      final existingSnap = await _firestore
          .collection('customers')
          .where('tenantId', isEqualTo: tenantId)
          .where('email', isEqualTo: enquiry.email.toLowerCase().trim())
          .get();

      if (existingSnap.docs.isNotEmpty) {
        // Use existing customer
        final doc = existingSnap.docs.first;
        customerId = doc.id;
        customerData = {'id': customerId, ...doc.data()};
      } else {
        // Create new customer from enquiry
        final newCustomerData = <String, dynamic>{
          'fullName': fullName,
          'firstName': firstName,
          'lastName': lastName,
          'email': enquiry.email.toLowerCase().trim(),
          'phoneNumber': enquiry.phone,
          'address': enquiry.address,
          'notes': enquiry.message,
          'status': 'Active',
          'tenantId': tenantId,
          'activeJobs': 0,
          'completedJobs': 0,
          'vatExempt': false,
          'quickbooksCustomerId': '',
          'quickbooksLastSynced': null,
          'createdAt': FieldValue.serverTimestamp(),
          'properties': [
            {
              'id': const Uuid().v4(),
              'address': enquiry.address,
              'notes': '',
              'isPrimary': true,
            },
          ],
        };

        final newRef = await _firestore
            .collection('customers')
            .add(newCustomerData);
        customerId = newRef.id;
        customerData = {'id': customerId, ...newCustomerData};

        // Update tenant customer count
        await _firestore.collection('tenants').doc(tenantId).update({
          'customerCount': FieldValue.increment(1),
        });

        AppSnackbar().show(
          title: 'Customer Created',
          message: 'New customer created from enquiry.',
          type: SnackType.success,
        );
      }

      // ── 3. Generate job reference ──
      final jobReference = await _generateJobReference(
        lastName.isNotEmpty ? lastName : fullName,
        tenantId,
      );

      // Close any open bottom sheets before navigating
      if (Get.isBottomSheetOpen == true) {
        Get.back();
        await Future.delayed(const Duration(milliseconds: 200));
      }

      // ── 4. Navigate to AddJobsScreen with pre-filled data ──
      Get.toNamed(
        '/addJob',
        arguments: {
          'fromEnquiry': true,
          'enquiryId': enquiry.id,
          'customerId': customerId,
          'customerFullName': customerData['fullName'] ?? fullName,
          'customerVatExempt': customerData['vatExempt'] ?? false,
          'jobReference': jobReference,
          'customerNotes': enquiry.message,
        },
      );
    } catch (e) {
      debugPrint('createJobFromEnquiry error: $e');
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to create job: $e',
        type: SnackType.error,
      );
    } finally {
      isCreatingJob.value = false;
      creatingJobIds.remove(enquiry.id);
    }
  }

  Future<String> _generateJobReference(
    String nameForPrefix,
    String tenantId,
  ) async {
    if (nameForPrefix.trim().isEmpty) return 'JOB001';

    final nameParts = nameForPrefix.trim().split(' ');
    final baseName = nameParts.last;
    final prefix = baseName.length >= 4
        ? baseName.substring(0, 4).toUpperCase()
        : baseName.toUpperCase().padRight(4, 'X');

    try {
      final snap = await _firestore
          .collection('jobs')
          .where('tenantId', isEqualTo: tenantId)
          .get();

      int maxNumber = 0;
      for (var doc in snap.docs) {
        final ref = doc.data()['jobReference'] ?? '';
        final match = RegExp('^$prefix-?(\\d+)\$').firstMatch(ref);
        if (match != null) {
          final num = int.tryParse(match.group(1) ?? '0') ?? 0;
          if (num > maxNumber) maxNumber = num;
        }
      }

      return '$prefix-${(maxNumber + 1).toString().padLeft(3, '0')}';
    } catch (e) {
      return '$prefix-001';
    }
  }

  // Called by AddJobController after job is successfully created to mark enquiry converted
  Future<void> markEnquiryConverted(String enquiryId) async {
    try {
      await _firestore.collection('enquiries').doc(enquiryId).update({
        'status': 'converted',
      });
    } catch (e) {
      debugPrint('markEnquiryConverted error: $e');
    }
  }

  Future<bool> checkCustomerExists(String email) async {
    if (email.isEmpty) return false;
    try {
      final tenantId = AppPreferences.getTenantId();
      if (tenantId == null || tenantId.isEmpty) return false;
      
      final snap = await _firestore
          .collection('customers')
          .where('tenantId', isEqualTo: tenantId)
          .where('email', isEqualTo: email.toLowerCase().trim())
          .get();
          
      return snap.docs.isNotEmpty;
    } catch (e) {
      debugPrint('checkCustomerExists error: $e');
      return false;
    }
  }

  // ─────────────────────────────────────────
  //  CONVERT ENQUIRY TO SITE VISIT
  // ─────────────────────────────────────────
  Future<void> convertToSiteVisit(EnquiryModel enquiry) async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Session expired. Please login again.',
        type: SnackType.error,
      );
      return;
    }

    if (convertingVisitIds.contains(enquiry.id)) return;
    convertingVisitIds.add(enquiry.id);

    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;

      // 1. Resolve display name
      String firstName = enquiry.firstName.isNotEmpty
          ? enquiry.firstName
          : (enquiry.name.trim().split(' ').firstOrNull ?? '');
      String lastName = enquiry.lastName.isNotEmpty
          ? enquiry.lastName
          : (enquiry.name.trim().split(' ').length > 1
                ? enquiry.name.trim().split(' ').sublist(1).join(' ')
                : '');
      final String fullName =
          '${firstName.trim()} ${lastName.trim()}'.trim().isNotEmpty
          ? '${firstName.trim()} ${lastName.trim()}'.trim()
          : enquiry.name.trim();

      // 2. Check if customer already exists (by email)
      String customerId;
      Map<String, dynamic> customerData;

      final existingSnap = await _firestore
          .collection('customers')
          .where('tenantId', isEqualTo: tenantId)
          .where('email', isEqualTo: enquiry.email.toLowerCase().trim())
          .get();

      if (existingSnap.docs.isNotEmpty) {
        final doc = existingSnap.docs.first;
        customerId = doc.id;
        customerData = {'id': customerId, ...doc.data()};
      } else {
        final newCustomerData = <String, dynamic>{
          'fullName': fullName,
          'firstName': firstName,
          'lastName': lastName,
          'email': enquiry.email.toLowerCase().trim(),
          'phoneNumber': enquiry.phone,
          'address': enquiry.address,
          'notes': enquiry.message,
          'status': 'Active',
          'tenantId': tenantId,
          'activeJobs': 0,
          'completedJobs': 0,
          'vatExempt': false,
          'quickbooksCustomerId': '',
          'quickbooksLastSynced': null,
          'createdAt': FieldValue.serverTimestamp(),
          'properties': [
            {
              'id': const Uuid().v4(),
              'address': enquiry.address,
              'notes': '',
              'isPrimary': true,
            },
          ],
        };

        final newRef = await _firestore
            .collection('customers')
            .add(newCustomerData);
        customerId = newRef.id;
        customerData = {'id': customerId, ...newCustomerData};

        await _firestore.collection('tenants').doc(tenantId).update({
          'customerCount': FieldValue.increment(1),
        });
      }

      final customerDisplayName = (customerData['fullName'] as String?)?.trim() ?? fullName;

      // 3. Check if linked site visit already exists (idempotency)
      final existingVisits = await _firestore
          .collection('siteVisits')
          .where('tenantId', isEqualTo: tenantId)
          .where('enquiryId', isEqualTo: enquiry.id)
          .limit(1)
          .get();

      String siteVisitId = '';
      String jobCardId = '';

      if (existingVisits.docs.isNotEmpty) {
        final svDoc = existingVisits.docs.first;
        siteVisitId = svDoc.id;
        jobCardId = (svDoc.data()['jobCardId'] ?? svDoc.data()['jobId'] ?? '').toString();
      }

      if (siteVisitId.isEmpty || jobCardId.isEmpty) {
        // Create Site Visit record
        final visitData = <String, dynamic>{
          'tenantId': tenantId,
          'customerId': customerId,
          'customerName': customerDisplayName,
          'customerEmail': enquiry.email.toLowerCase().trim(),
          'customerPhone': enquiry.phone,
          'customerAddress': enquiry.address,
          'customerNotes': enquiry.message,
          'siteVisitNotes': enquiry.message,
          'notes': enquiry.message,
          'enquiryId': enquiry.id,
          'scheduledAt': null,
          'noTimeRequired': true,
          'status': 'scheduled',
          'convertedToJobId': null,
          'createdBy': uid,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        };

        final svDoc = siteVisitId.isNotEmpty
            ? _firestore.collection('siteVisits').doc(siteVisitId)
            : await _firestore.collection('siteVisits').add(visitData);
        siteVisitId = svDoc.id;

        // Generate SV- reference
        const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
        final rand = math.Random();
        final svCode = List.generate(6, (i) => chars[rand.nextInt(chars.length)]).join();
        final svRef = 'SV-$svCode';

        // Create linked Job Card
        final jobDoc = await _firestore.collection('jobs').add({
          'tenantId': tenantId,
          'customerId': customerId,
          'customerName': customerDisplayName,
          'title': svRef,
          'jobReference': svRef,
          'isSiteVisit': true,
          'jobKind': 'site_visit',
          'origin': {
            'siteVisitId': siteVisitId,
            'enquiryId': enquiry.id,
          },
          'siteVisitId': siteVisitId,
          'enquiryId': enquiry.id,
          'siteVisitDate': FieldValue.serverTimestamp(),
          'jobType': 'site_visit',
          'type': 'site_visit',
          'status': 'Site Visit',
          'paymentStatus': 'pending',
          'scheduledAt': null,
          'scheduledTime': '',
          'noTimeRequired': true,
          'noDateRequired': true,
          'propertyAddress': enquiry.address,
          'customerAddress': enquiry.address,
          'customerNotes': enquiry.message,
          'siteVisitNotes': enquiry.message,
          'totalAmount': 0.0,
          'quoteMode': 'none',
          'hasQuote': false,
          'tags': ['Site Visit', 'From Enquiry'],
          'createdBy': uid,
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
        jobCardId = jobDoc.id;

        // Link jobCardId back to siteVisits
        await svDoc.update({
          'jobCardId': jobCardId,
          'jobId': jobCardId,
        });
      }

      // 4. Update enquiry doc to converted
      await _firestore.collection('enquiries').doc(enquiry.id).update({
        'status': 'converted',
        'siteVisitId': siteVisitId,
        'jobCardId': jobCardId,
        'convertedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      // Update local state
      final idx = enquiries.indexWhere((e) => e.id == enquiry.id);
      if (idx != -1) {
        enquiries[idx] = enquiries[idx].copyWith(status: 'converted');
      }

      AppSnackbar().show(
        title: 'Success',
        message: 'Site visit created from enquiry!',
        type: SnackType.success,
      );

      // Select 'Site Visits' filter on JobsController
      if (Get.isRegistered<JobsController>()) {
        Get.find<JobsController>().selectedFilter.value = 'Site Visits';
      }

      // Close bottom sheet if open
      if (Get.isBottomSheetOpen == true) {
        Get.back();
        await Future.delayed(const Duration(milliseconds: 200));
      }

      // Navigate to the Job Card
      Get.toNamed(Routes.jobDetails, arguments: jobCardId);
    } catch (e) {
      debugPrint('convertToSiteVisit error: $e');
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to convert enquiry to site visit: $e',
        type: SnackType.error,
      );
    } finally {
      convertingVisitIds.remove(enquiry.id);
    }
  }

  Future<void> viewCustomer(EnquiryModel enquiry) async {
    await showCustomerDetailsDialog(enquiry);
  }

  Future<void> showCustomerDetailsDialog(EnquiryModel enquiry) async {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Session expired. Please login again.',
        type: SnackType.error,
      );
      return;
    }

    try {
      Customer? customer;

      // 1. Query customer by email
      if (enquiry.email.trim().isNotEmpty) {
        final snap = await _firestore
            .collection('customers')
            .where('tenantId', isEqualTo: tenantId)
            .where('email', isEqualTo: enquiry.email.toLowerCase().trim())
            .limit(1)
            .get();

        if (snap.docs.isNotEmpty) {
          customer = Customer.fromFirestore(snap.docs.first);
        }
      }

      // 2. Query customer by phone if not found
      if (customer == null && enquiry.phone.trim().isNotEmpty) {
        final snap = await _firestore
            .collection('customers')
            .where('tenantId', isEqualTo: tenantId)
            .where('phoneNumber', isEqualTo: enquiry.phone.trim())
            .limit(1)
            .get();

        if (snap.docs.isNotEmpty) {
          customer = Customer.fromFirestore(snap.docs.first);
        }
      }

      // 3. Fallback: construct Customer object from enquiry fields
      customer ??= Customer(
        id: enquiry.id,
        name: enquiry.name.trim().isNotEmpty ? enquiry.name.trim() : 'Customer',
        email: enquiry.email.trim(),
        phone: enquiry.phone.trim(),
        location: enquiry.address.trim(),
        jobType: 'General',
        activeJobs: 0,
        status: 'Active',
        vatExempt: false,
        notes: enquiry.message.trim(),
      );

      // Close bottom sheet if open
      if (Get.isBottomSheetOpen == true) {
        Get.back();
        await Future.delayed(const Duration(milliseconds: 150));
      }

      // Show the Customer Details Dialog
      Get.dialog(
        CustomerDetailsDialog(
          customer: customer,
          enquiry: enquiry,
        ),
        barrierDismissible: true,
      );
    } catch (e) {
      debugPrint('Error showing customer details: $e');
      AppSnackbar().show(
        title: 'Error',
        message: 'Could not load customer details: $e',
        type: SnackType.error,
      );
    }
  }
}

