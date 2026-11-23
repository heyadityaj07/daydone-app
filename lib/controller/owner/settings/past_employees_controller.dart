import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/model/past_employee_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class PastEmployeesController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  RxList<PastEmployeeModel> pastEmployees = <PastEmployeeModel>[].obs;
  RxBool isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();
    listenToPastEmployees();
  }

  void listenToPastEmployees() {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) {
      isLoading.value = false;
      return;
    }
    _firestore
        .collection('pastEmployees')
        .where('tenantId', isEqualTo: tenantId)
        .orderBy('removedAt', descending: true)
        .snapshots()
        .listen(
          (QuerySnapshot snapshot) {
            final List<PastEmployeeModel> loadedEmployees = snapshot.docs
                .map((doc) => PastEmployeeModel.fromFirestore(doc))
                .toList();

            pastEmployees.assignAll(loadedEmployees);
            isLoading.value = false;
          },
          onError: (error) {
            debugPrint("Error listening to past employees: $error");
            isLoading.value = false;
          },
        );
  }
}
