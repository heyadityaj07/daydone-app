import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/routes/routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../model/customer_model.dart';
import '../../../views/user-customer/dialog/customer_details_dialog.dart';

class CustomersController extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  var customers = <Customer>[].obs;
  var filteredCustomers = <Customer>[].obs;
  var searchController = TextEditingController();
  var selectedFilter = 'All'.obs;
  var isLoading = false.obs;
  var activeTab = 'Customers'.obs;

  final RxSet<String> activeMaintenanceCustomerIds = <String>{}.obs;

  StreamSubscription? _customersSub;
  StreamSubscription? _jobsSub;
  StreamSubscription? _maintenanceSub;

  @override
  void onInit() {
    super.onInit();
    loadCustomers();
    searchController.addListener(_filterCustomers);
  }

  void loadCustomers() {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) {
      isLoading.value = false;
      return;
    }

    isLoading.value = true;

    // First listen to customers
    _customersSub?.cancel();
    _customersSub = _db
        .collection('customers')
        .where('tenantId', isEqualTo: tenantId)
        .snapshots()
        .listen(
          (customerSnap) {
            final List<Customer> baseCustomers = customerSnap.docs
                .map((doc) => Customer.fromFirestore(doc))
                .toList();

            customers.value = baseCustomers;
            _filterCustomers();
            isLoading.value = false;
          },
          onError: (e) {
            debugPrint("Customers listen error: $e");
            isLoading.value = false;
          },
        );

    _listenMaintenanceConfigurations(tenantId);
  }

  void _listenMaintenanceConfigurations(String tenantId) {
    _maintenanceSub?.cancel();
    try {
      _maintenanceSub = _db
          .collection('maintenanceConfigurations')
          .where('tenantId', isEqualTo: tenantId)
          .snapshots()
          .listen(
            (snap) {
              final Set<String> activeIds = snap.docs
                  .where((d) => d.data()['enabled'] == true)
                  .map((d) => d.data()['customerId']?.toString() ?? '')
                  .where((id) => id.isNotEmpty)
                  .toSet();

              activeMaintenanceCustomerIds.assignAll(activeIds);
              filteredCustomers.refresh();
            },
            onError: (e) {
              debugPrint("maintenanceConfigurations listen error: $e");
            },
          );
    } catch (e) {
      debugPrint("Error setting up maintenanceConfigurations listener: $e");
    }
  }

  bool hasActiveMaintenanceReminder(dynamic customer) {
    if (customer == null) return false;
    final String id = customer is Customer ? customer.id : customer.toString();
    return activeMaintenanceCustomerIds.contains(id);
  }

  void _filterCustomers() {
    var query = searchController.text.toLowerCase().trim();
    var temp = customers.where((customer) {
      bool matchesSearch =
          customer.name.toLowerCase().contains(query) ||
          customer.email.toLowerCase().contains(query) ||
          customer.phone.contains(query);

      bool matchesFilter =
          selectedFilter.value == 'All' ||
          customer.status == selectedFilter.value;

      return matchesSearch && matchesFilter;
    }).toList();

    // Sort alphabetically by name (case-insensitive)
    temp.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

    filteredCustomers.value = temp;
  }

  void setFilter(String filter) {
    selectedFilter.value = filter;
    _filterCustomers();
  }

  void viewDetails(Customer customer) {
    Get.dialog(
      CustomerDetailsDialog(customer: customer),
      barrierDismissible: true,
    );
  }

  void customerPortalViewDetails(Customer customer) {
    Get.toNamed(Routes.customerJobDeatils, arguments: customer);
  }

  void editCustomer(Customer customer) {
    AppSnackbar().show(
      title: 'Info',
      message: 'Edit ${customer.name}',
      position: SnackPosition.BOTTOM,
      type: SnackType.info,
    );
  }

  void deleteCustomer(Customer customer) async {
    try {
      await _db.collection('customers').doc(customer.id).delete();
      AppSnackbar().show(
        title: 'Success',
        message: '${customer.name} deleted',
        position: SnackPosition.BOTTOM,
        type: SnackType.success,
      );
      if (Get.context != null) {
        Navigator.of(Get.context!).pop();
      }
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to delete customer',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
    }
  }

  void archiveCustomer(Customer customer) async {
    try {
      await _db.collection('customers').doc(customer.id).update({
        'status': 'Archived',
      });
      AppSnackbar().show(
        title: 'Success',
        message: '${customer.name} archived',
        position: SnackPosition.BOTTOM,
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to archive customer',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
    }
  }

  void unarchiveCustomer(Customer customer) async {
    try {
      await _db.collection('customers').doc(customer.id).update({
        'status': 'Active',
      });
      AppSnackbar().show(
        title: 'Success',
        message: '${customer.name} unarchived',
        position: SnackPosition.BOTTOM,
        type: SnackType.success,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to unarchive customer',
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
    }
  }

  @override
  void onClose() {
    _customersSub?.cancel();
    _jobsSub?.cancel();
    _maintenanceSub?.cancel();
    searchController.dispose();
    super.onClose();
  }
}
