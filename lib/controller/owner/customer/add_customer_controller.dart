import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/model/customer_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';

class AddCustomerController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  var nameController = TextEditingController();
  var emailController = TextEditingController();
  var phoneController = TextEditingController(text: '+44');
  var addressController = TextEditingController();
  var notesController = TextEditingController();
  var isVATExempt = false.obs;
  var isLoading = false.obs;

  // Properties management
  var properties = <CustomerProperty>[].obs;
  var isAddingProperty = false.obs;
  var editingPropertyId = "".obs;
  var propertyAddressController = TextEditingController();
  var propertyNotesController = TextEditingController();

  @override
  void onClose() {
    nameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    addressController.dispose();
    notesController.dispose();
    propertyAddressController.dispose();
    propertyNotesController.dispose();
    super.onClose();
  }

  void startAddingProperty() {
    isAddingProperty.value = true;
    editingPropertyId.value = "";
    propertyAddressController.clear();
    propertyNotesController.clear();
  }

  void startEditingProperty(CustomerProperty prop) {
    isAddingProperty.value = false;
    editingPropertyId.value = prop.id;
    propertyAddressController.text = prop.address;
    propertyNotesController.text = prop.notes;
  }

  void cancelPropertyEdit() {
    isAddingProperty.value = false;
    editingPropertyId.value = "";
    propertyAddressController.clear();
    propertyNotesController.clear();
  }

  void saveProperty() {
    if (propertyAddressController.text.trim().isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Property address is required',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
      return;
    }

    if (editingPropertyId.value.isNotEmpty) {
      // Update
      int index = properties.indexWhere((p) => p.id == editingPropertyId.value);
      if (index != -1) {
        properties[index] = CustomerProperty(
          id: editingPropertyId.value,
          address: propertyAddressController.text.trim(),
          notes: propertyNotesController.text.trim(),
          isPrimary: properties[index].isPrimary,
        );
      }
    } else {
      // Add
      properties.add(
        CustomerProperty(
          id: const Uuid().v4(),
          address: propertyAddressController.text.trim(),
          notes: propertyNotesController.text.trim(),
          isPrimary: properties.isEmpty,
        ),
      );
    }
    cancelPropertyEdit();
  }

  void deleteProperty(String id) {
    properties.removeWhere((p) => p.id == id);
    if (properties.isNotEmpty) {
      bool hasPrimary = properties.any((p) => p.isPrimary);
      if (!hasPrimary) {
        // Assign primary to first one? Or maybe logic should be different.
        // In the React code, the first one added is primary.
      }
    }
  }

  bool isValidEmail(String email) {
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    return emailRegex.hasMatch(email);
  }

  bool isValidUKPhone(String phone) {
    // Remove all non-digit characters
    String cleanPhone = phone.replaceAll(RegExp(r'[^\d]'), '');
    // UK numbers have 44 followed by 10 digits
    return cleanPhone.length == 12 && cleanPhone.startsWith('44');
  }

  void toggleVATExempt() {
    isVATExempt.value = !isVATExempt.value;
  }

  Future<void> addCustomer() async {
    if (nameController.text.trim().isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Please enter name',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
      return;
    }

    if (emailController.text.trim().isEmpty &&
        (phoneController.text.trim() == '+44' ||
            phoneController.text.trim().isEmpty)) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Please provide either an Email Address or Phone Number',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
      return;
    }

    if (emailController.text.trim().isNotEmpty &&
        !isValidEmail(emailController.text.trim())) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Please enter a valid email address',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
      return;
    }

    if (phoneController.text.trim() != '+44' &&
        !isValidUKPhone(phoneController.text.trim())) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Enter valid UK number starting with +44',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
      return;
    }
    if (addressController.text.trim().isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Please enter address',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
      return;
    }

    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Session expired. Please login again.',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
      return;
    }

    isLoading.value = true;
    try {
      String rawName = nameController.text.trim();
      List<String> nameParts = rawName.split(' ');
      String fName = nameParts.first;
      String lName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '';

      if (fName.isNotEmpty) {
        fName = fName[0].toUpperCase() + fName.substring(1);
      }
      if (lName.isNotEmpty) {
        lName = lName[0].toUpperCase() + lName.substring(1);
      }
      String fullName = rawName;

      final customerData = {
        'firstName': fName,
        'lastName': lName,
        'fullName': fullName,
        'email': emailController.text.trim().toLowerCase(),
        'phoneNumber': phoneController.text.trim() == '+44'
            ? ''
            : phoneController.text.trim(),
        'address': addressController.text.trim(),
        'notes': notesController.text.trim(),
        'vatExempt': isVATExempt.value,
        'tenantId': tenantId,
        'status': 'Active',
        'createdAt': FieldValue.serverTimestamp(),
        'activeJobs': 0,
        'quickbooksCustomerId': '',
        'quickbooksLastSynced': null,
        'properties': properties.map((p) => p.toMap()).toList(),
      };

      await _db.collection('customers').add(customerData);

      await _db.collection('tenants').doc(tenantId).update({
        'customerCount': FieldValue.increment(1),
      });
      AppSnackbar().show(
        title: 'Success',
        message: 'Customer added successfully',
        position: SnackPosition.BOTTOM,
        type: SnackType.success,
      );
      clearForm();
      if (Get.context != null) {
        Navigator.of(Get.context!).pop();
      }
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to add customer: $e',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void clearForm() {
    nameController.clear();
    emailController.clear();
    phoneController.text = '+44';
    addressController.clear();
    notesController.clear();
    isVATExempt.value = false;
    properties.clear();
    cancelPropertyEdit();
  }

  void cancel() {
    clearForm();
    if (Get.context != null) {
      Navigator.of(Get.context!).pop();
    }
  }
}
