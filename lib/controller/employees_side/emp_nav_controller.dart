import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:get/get.dart';

class EmoNavController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  var currentIndex = 0.obs;

  // Feature Flags
  var certificatesEnabled = false.obs;
  var wasteManagementEnabled = false.obs;

  StreamSubscription? _tenantSubscription;

  @override
  void onInit() {
    super.onInit();
    _listenToTenantFeatures();
  }

  @override
  void onClose() {
    _tenantSubscription?.cancel();
    super.onClose();
  }

  void _listenToTenantFeatures() {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) return;

    _tenantSubscription = _firestore
        .collection('tenants')
        .doc(tenantId)
        .snapshots()
        .listen((snap) {
      if (snap.exists) {
        final data = snap.data();
        certificatesEnabled.value =
            data?['features']?['certificatesEnabled'] ?? false;
        wasteManagementEnabled.value =
            data?['features']?['wasteManagementEnabled'] ?? false;
      }
    });
  }

  bool get showCertificatesTab =>
      certificatesEnabled.value || wasteManagementEnabled.value;

  void changeIndex(int index) {
    currentIndex.value = index;
  }
}
