import 'package:day_done/services/private_event_service.dart';
import 'package:day_done/widget/calendar/private_event_widgets.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class PublicEnquiryController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final String tenantId;
  PublicEnquiryController(this.tenantId);

  var step = 'type_selection'.obs; // type_selection, date_selection, details
  var enquiryType = 'message'.obs; // message, visit
  var isLoading = false.obs;
  var isSubmitting = false.obs;
  
  // Tenant Info
  var businessName = "".obs;
  var logoUrl = "".obs;
  var siteVisitSettings = {}.obs;

  // Form Controllers
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController();
  final addressController = TextEditingController();
  final messageController = TextEditingController();

  // Slots for Site Visit
  var availableSlots = <Map<String, dynamic>>[].obs;
  var selectedSlot = Rxn<Map<String, dynamic>>();
  var currentWeekStart = DateTime.now().obs;

  @override
  void onInit() {
    super.onInit();
    _zeroOutTime();
    fetchTenantInfo();
    fetchAvailableSlots();
  }

  void _zeroOutTime() {
    final now = DateTime.now();
    currentWeekStart.value = DateTime(now.year, now.month, now.day);
  }

  Future<void> fetchTenantInfo() async {
    isLoading.value = true;
    try {
      final doc = await _firestore.collection('tenants').doc(tenantId).get();
      if (doc.exists) {
        final data = doc.data()!;
        businessName.value = data['businessName'] ?? "Business";
        logoUrl.value = data['logoUrl'] ?? "";
        siteVisitSettings.value = data['siteVisitSettings'] ?? {};
      }
    } catch (e) {
      debugPrint("Error fetching tenant info: $e");
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchAvailableSlots() async {
    try {
      final start = currentWeekStart.value;
      final end = start.add(const Duration(days: 7));

      final snapshot = await _firestore
          .collection('siteVisitSlots')
          .where('tenantId', isEqualTo: tenantId)
          .where('isAvailable', isEqualTo: true)
          .get();

      final allSlots = snapshot.docs.map((doc) => {'id': doc.id, ...doc.data()}).toList();
      
      // Filter by date range client-side if needed, but the query should be efficient enough
      availableSlots.assignAll(allSlots.where((s) {
        final st = (s['startTime'] as Timestamp).toDate();
        return st.isAfter(start.subtract(const Duration(seconds: 1))) && 
               st.isBefore(end.add(const Duration(seconds: 1)));
      }).toList());
    } catch (e) {
      debugPrint("Error fetching slots: $e");
    }
  }

  void selectType(String type) {
    enquiryType.value = type;
    if (type == 'visit') {
      step.value = 'date_selection';
    } else {
      step.value = 'details';
    }
  }

  void selectSlot(Map<String, dynamic> slot) {
    selectedSlot.value = slot;
    step.value = 'details';
  }

  void navigateWeek(int days) {
    final newDate = currentWeekStart.value.add(Duration(days: days));
    final today = DateTime.now();
    final limit = today.add(const Duration(days: 35));

    if (newDate.isBefore(DateTime(today.year, today.month, today.day))) return;
    if (newDate.isAfter(limit)) return;

    currentWeekStart.value = newDate;
    fetchAvailableSlots();
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
        .hasMatch(email.trim());
  }

  bool _isValidPhone(String phone) {
    // Allow any phone with 7+ digits (strips spaces, dashes, brackets, +)
    final digits = phone.replaceAll(RegExp(r'[^\d]'), '');
    return digits.length >= 7;
  }

  Future<void> submitEnquiry() async {
    final rawName = nameController.text.trim();
    List<String> nameParts = rawName.split(' ');
    String firstName = nameParts.first;
    String lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';
    final email = emailController.text.trim();
    final phone = phoneController.text.trim();
    final address = addressController.text.trim();

    if (rawName.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Please enter your name',
        type: SnackType.error,
      );
      return;
    }

    if (email.isEmpty && phone.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Please provide an email address or phone number',
        type: SnackType.error,
      );
      return;
    }

    if (email.isNotEmpty && !_isValidEmail(email)) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Please enter a valid email address',
        type: SnackType.error,
      );
      return;
    }

    if (phone.isNotEmpty && !_isValidPhone(phone)) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Please enter a valid phone number',
        type: SnackType.error,
      );
      return;
    }

    if (address.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Please enter your service address',
        type: SnackType.error,
      );
      return;
    }

    if (enquiryType.value == 'visit' && selectedSlot.value != null) {
      final blocked = await PrivateEventService.siteVisitBlockReason(
        tenantId: tenantId,
        scheduledAt: (selectedSlot.value!['startTime'] as Timestamp).toDate(),
        noTimeRequired: false,
      );
      if (blocked != null) {
        await showTimeBlockedDialog(blocked);
        return;
      }
    }

    isSubmitting.value = true;
    try {
      final fullName = rawName;
      
      // 1. Create Enquiry
      final enquiryRef = await _firestore.collection('enquiries').add({
        'name': fullName,
        'firstName': firstName,
        'lastName': lastName,
        'email': emailController.text.toLowerCase().trim(),
        'phone': phoneController.text.trim(),
        'address': addressController.text.trim(),
        'message': messageController.text.trim(),
        'type': enquiryType.value,
        'tenantId': tenantId,
        'status': "new",
        'createdAt': FieldValue.serverTimestamp(),
        'source': "flutter_app_preview",
        'siteVisitSlotId': selectedSlot.value?['id']
      });

      // 2. If Visit, Create Site Visit & Mark Slot
      if (enquiryType.value == 'visit' && selectedSlot.value != null) {
        final slot = selectedSlot.value!;
        final startTime = (slot['startTime'] as Timestamp).toDate();
        final endTime = (slot['endTime'] as Timestamp).toDate();

        await _firestore.collection('siteVisits').add({
          'tenantId': tenantId,
          'enquiryId': enquiryRef.id,
          'customerName': fullName,
          'customerEmail': emailController.text.trim(),
          'customerPhone': phoneController.text.trim(),
          'customerAddress': addressController.text.trim(),
          'notes': messageController.text.trim(),
          'scheduledAt': Timestamp.fromDate(startTime),
          'endTime': Timestamp.fromDate(endTime),
          'status': "scheduled",
          'createdAt': FieldValue.serverTimestamp(),
          'source': "booking"
        });

        await _firestore.collection('siteVisitSlots').doc(slot['id']).update({
          'isAvailable': false,
          'bookedBy': fullName,
          'enquiryId': enquiryRef.id
        });
        
        // Add Notification
        await _firestore.collection('notifications').add({
          'tenantId': tenantId,
          'type': "site_visit_booked",
          'title': "New Site Visit Booked (Preview)",
          'message': "$fullName booked a site visit for \${startTime.toString()}",
          'createdAt': FieldValue.serverTimestamp(),
          'isRead': false,
          'link': "/enquiries"
        });
      }

      step.value = 'success'; // Show confirmation screen
    } catch (e) {
      debugPrint("Error submitting enquiry: $e");
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to submit. Please try again.',
        type: SnackType.error,
      );
    } finally {
      isSubmitting.value = false;
    }
  }

  @override
  void onClose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    addressController.dispose();
    messageController.dispose();
    super.onClose();
  }
}
