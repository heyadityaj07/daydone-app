import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/model/customer_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';

class EditCustomerController extends GetxController {
  final Customer customer;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  var nameController = TextEditingController();
  var emailController = TextEditingController();
  var phoneController = TextEditingController();
  var addressController = TextEditingController();
  var notesController = TextEditingController();
  var isVATExempt = false.obs;
  var status = 'Active'.obs;
  var isLoading = false.obs;

  // Properties management
  var properties = <CustomerProperty>[].obs;
  var isAddingProperty = false.obs;
  var editingPropertyId = "".obs;
  var propertyAddressController = TextEditingController();
  var propertyNotesController = TextEditingController();

  EditCustomerController({required this.customer});

  @override
  void onInit() {
    super.onInit();
    _initializeForm();
  }

  void _initializeForm() {
    String fName = customer.firstName;
    String lName = customer.lastName;
    nameController.text = customer.name.isNotEmpty
        ? customer.name
        : (lName.isEmpty ? fName : '$fName $lName');
    emailController.text = customer.email;
    phoneController.text = customer.phone.isEmpty ? '+44' : customer.phone;
    addressController.text = customer.location;
    notesController.text = customer.notes;
    isVATExempt.value = customer.vatExempt;
    status.value = customer.status;
    properties.assignAll(customer.properties);
  }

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

  void toggleStatus() {
    status.value = status.value == 'Active' ? 'Archived' : 'Active';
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
      if (!hasPrimary && properties.isNotEmpty) {
        properties[0] = CustomerProperty(
          id: properties[0].id,
          address: properties[0].address,
          notes: properties[0].notes,
          isPrimary: true,
        );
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

  Future<void> updateCustomer(bool navigation) async {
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
        'status': status.value,
        'updatedAt': FieldValue.serverTimestamp(),
        'properties': properties.map((p) => p.toMap()).toList(),
      };

      await _db.collection('customers').doc(customer.id).update(customerData);

      AppSnackbar().show(
        title: 'Success',
        message: 'Customer updated successfully',
        position: SnackPosition.BOTTOM,
        type: SnackType.success,
      );
      if (Get.context != null) {
        Navigator.of(Get.context!).pop();
        if (navigation == true) {
          Navigator.of(Get.context!).pop();
        }
      }
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to update customer: $e',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  void cancel() {
    if (Get.context != null) {
      Navigator.of(Get.context!).pop();
    }
  }
}
