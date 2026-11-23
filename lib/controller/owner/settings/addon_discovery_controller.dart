import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/controller/profile/editprofilecontroller.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/routes/routes.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

class AddonDiscoveryController extends GetxController {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  // Loading & State
  final RxBool isLoading = true.obs;
  final RxBool isTrial = false.obs;

  // Features enabled
  final RxBool certificatesEnabled = false.obs;
  final RxBool wasteManagementEnabled = false.obs;
  final RxBool wasteManagementPackEnabled = false.obs;

  // Requesting & Requested state
  final RxnString requestingAddon = RxnString(); // 'certificates' or 'waste'
  final RxBool requestedCertificates = false.obs;
  final RxBool requestedWaste = false.obs;

  // Pricing (fallback mirrors PlanConfigPage & AddonDiscoveryPage)
  final RxDouble certMonthlyPrice = 9.99.obs;
  final RxDouble certYearlyPrice = 96.0.obs;
  final RxDouble wasteMonthlyPrice = 6.99.obs;
  final RxDouble wasteYearlyPrice = 67.0.obs;

  StreamSubscription<DocumentSnapshot>? _tenantSubscription;

  @override
  void onInit() {
    super.onInit();
    _initData();
  }

  @override
  void onClose() {
    _tenantSubscription?.cancel();
    super.onClose();
  }

  bool isAddonEnabled(String addonKey) {
    if (addonKey == 'certificates') {
      return certificatesEnabled.value;
    } else {
      return wasteManagementEnabled.value || wasteManagementPackEnabled.value;
    }
  }

  bool isAddonRequested(String addonKey) {
    if (addonKey == 'certificates') {
      return requestedCertificates.value;
    } else {
      return requestedWaste.value;
    }
  }

  Future<void> _initData() async {
    isLoading.value = true;
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) {
      isLoading.value = false;
      return;
    }

    _listenTenant(tenantId);
    await Future.wait([
      _checkPriorRequests(tenantId),
      _fetchPricing(),
    ]);

    isLoading.value = false;
  }

  void _listenTenant(String tenantId) {
    _tenantSubscription = _firestore
        .collection('tenants')
        .doc(tenantId)
        .snapshots()
        .listen(
      (doc) {
        if (doc.exists && doc.data() != null) {
          final data = doc.data()!;
          isTrial.value =
              (data['planType']?.toString().toLowerCase() == 'trial') ||
              (data['plan']?.toString().toLowerCase() == 'trial');

          final featuresInfo =
              data['features'] is Map ? data['features'] as Map : {};

          certificatesEnabled.value =
              featuresInfo['certificatesEnabled'] == true;
          wasteManagementEnabled.value =
              featuresInfo['wasteManagementEnabled'] == true;
          wasteManagementPackEnabled.value =
              featuresInfo['wasteManagementPackEnabled'] == true;
        }
      },
      onError: (e) {
        debugPrint("Error listening to tenant on AddonDiscovery: $e");
      },
    );
  }

  Future<void> _checkPriorRequests(String tenantId) async {
    try {
      final notifDoc =
          await _firestore.collection('notifications').doc(tenantId).get();
      if (notifDoc.exists && notifDoc.data() != null) {
        final list = notifDoc.data()!['notifications'];
        if (list is List) {
          for (final n in list) {
            if (n is Map && n['type'] == 'addon_access_requested') {
              final metadata = n['metadata'];
              if (metadata is Map) {
                final addon = metadata['addon']?.toString();
                if (addon == 'certificates') {
                  requestedCertificates.value = true;
                } else if (addon == 'waste') {
                  requestedWaste.value = true;
                }
              }
            }
          }
        }
      }
    } catch (e) {
      debugPrint("Error checking prior addon requests: $e");
    }
  }

  Future<void> _fetchPricing() async {
    try {
      final callable = _functions.httpsCallable('getSubscriptionPricing');
      final result = await callable.call();
      if (result.data != null && result.data is Map) {
        final data = result.data as Map;
        if (data['exists'] == true && data['pricing'] is Map) {
          final pricing = data['pricing'] as Map;
          final monthly = pricing['monthly'] is Map ? pricing['monthly'] as Map : null;
          final yearly = pricing['yearly'] is Map ? pricing['yearly'] as Map : null;

          if (monthly != null) {
            if (monthly['certificatePrice'] != null) {
              certMonthlyPrice.value =
                  (monthly['certificatePrice'] as num).toDouble();
            }
            if (monthly['wasteManagementPrice'] != null) {
              wasteMonthlyPrice.value =
                  (monthly['wasteManagementPrice'] as num).toDouble();
            }
          }

          if (yearly != null) {
            if (yearly['certificatePrice'] != null) {
              certYearlyPrice.value =
                  (yearly['certificatePrice'] as num).toDouble();
            }
            if (yearly['wasteManagementPrice'] != null) {
              wasteYearlyPrice.value =
                  (yearly['wasteManagementPrice'] as num).toDouble();
            }
          }
        }
      }
    } catch (e) {
      debugPrint("Error fetching dynamic subscription pricing: $e");
      // Fallback prices already initialized
    }
  }

  Future<void> requestAccess(String addonKey) async {
    if (requestingAddon.value != null) return;
    requestingAddon.value = addonKey;

    try {
      final callable = _functions.httpsCallable('requestAddonAccess');
      await callable.call({'addon': addonKey});

      if (addonKey == 'certificates') {
        requestedCertificates.value = true;
      } else {
        requestedWaste.value = true;
      }

      AppSnackbar().show(
        title: 'Request Sent',
        message: 'Request sent. Our team will be in touch shortly.',
        type: SnackType.success,
      );
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'already-exists') {
        if (addonKey == 'certificates') {
          requestedCertificates.value = true;
        } else {
          requestedWaste.value = true;
        }
        AppSnackbar().show(
          title: 'Already Enabled',
          message: 'This add-on is already enabled for your account.',
          type: SnackType.info,
        );
      } else {
        AppSnackbar().show(
          title: 'Request Failed',
          message: e.message ?? 'Could not send your request. Please try again.',
          type: SnackType.error,
        );
      }
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Could not send your request: $e',
        type: SnackType.error,
      );
    } finally {
      requestingAddon.value = null;
    }
  }

  void openAddon(String addonKey) {
    if (addonKey == 'certificates') {
      Get.toNamed(Routes.certificates);
    } else {
      Get.toNamed(Routes.wasteReport);
    }
  }

  void subscribeNow() {
    if (!Get.isRegistered<EditProfileController>()) {
      Get.put(EditProfileController());
    }
    Get.toNamed(Routes.profiledetailsscreen);
  }
}
