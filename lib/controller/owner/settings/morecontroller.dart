import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/services/fcm_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';

class Morecontroller extends GetxController {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  var logoUrl = "".obs;
  var userName = "".obs;
  var userEmail = "".obs;
  var appVersion = "".obs;
  var jobReportingCardsEnabled = false.obs;
  var isTrial = false.obs;

  StreamSubscription<DocumentSnapshot>? tenantListener;
  StreamSubscription<DocumentSnapshot>? userListener;

  logout() async {
    // Clear local session immediately so AuthGate/Splash doesn't bounce back
    await AppPreferences.clearUserSession();

    // Clear FCM token and sign out (don't await FCM to avoid delay)
    FCMService.instance.clearTokenOnLogout();
    await FirebaseAuth.instance.signOut();

    Get.offAllNamed(Routes.splash);
    AppSnackbar().show(
      title: 'Logout',
      message: 'Logged out successfully',
      position: SnackPosition.BOTTOM,
      type: SnackType.success,
    );
  }

  Future<void> deleteAccount() async {
    try {
      User? user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        String uid = user.uid;

        // 1. Soft delete user document by setting status to inactive
        await _db.collection('users').doc(uid).update({'status': 'inactive'});

        // 2. Clear local session and redirect
        // We don't call user.delete() anymore to keep the Auth record for soft delete
        await AppPreferences.clearUserSession();
        FCMService.instance.clearTokenOnLogout();
        await FirebaseAuth.instance.signOut();
        Get.offAllNamed(Routes.splash);

        AppSnackbar().show(
          title: 'Success',
          message: 'Account deleted successfully',
          type: SnackType.success,
        );
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        AppSnackbar().show(
          title: 'Authentication Required',
          message:
              'This operation requires a recent login. Please log out and log in again to delete your account.',
          type: SnackType.error,
        );
      } else {
        AppSnackbar().show(
          title: 'Error',
          message: e.message ?? 'Failed to deactivate account',
          type: SnackType.error,
        );
      }
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to deactivate account: $e',
        type: SnackType.error,
      );
    }
  }

  @override
  void onInit() {
    super.onInit();
    userName.value = AppPreferences.getDisplayName() ?? "";
    userEmail.value = AppPreferences.getEmail() ?? "";
    listenTenantLogo();
    listenUserProfile();
    _loadAppVersion();
  }

  Future<void> _loadAppVersion() async {
    try {
      PackageInfo packageInfo = await PackageInfo.fromPlatform();
      appVersion.value = "Version ${packageInfo.version} (${packageInfo.buildNumber})";
    } catch (e) {
      appVersion.value = "";
    }
  }

  @override
  void onClose() {
    tenantListener?.cancel();
    userListener?.cancel();
    super.onClose();
  }

  void listenTenantLogo() async {
    String? tenantId = AppPreferences.getTenantId();
    if (tenantId == null || tenantId.isEmpty) return;

    tenantListener = _db.collection('tenants').doc(tenantId).snapshots().listen(
      (doc) {
        if (doc.exists) {
          var data = doc.data() as Map<String, dynamic>;
          logoUrl.value = data['logoUrl'] ?? "";
          isTrial.value = (data['planType']?.toString().toLowerCase() == 'trial') ||
              (data['plan']?.toString().toLowerCase() == 'trial');
          
          final featuresInfo = data['features'] is Map ? data['features'] : {};
          jobReportingCardsEnabled.value = featuresInfo['jobReportingCardsEnabled'] ?? false;
        }
      },
    );
  }

  void listenUserProfile() async {
    String? userId = AppPreferences.getUserId();
    if (userId == null || userId.isEmpty) return;

    userListener = _db.collection('users').doc(userId).snapshots().listen(
      (doc) {
        if (doc.exists) {
          var data = doc.data() as Map<String, dynamic>;
          String firestoreName = data['fullName'] ?? data['name'] ?? "";
          if (firestoreName.isNotEmpty) {
            userName.value = firestoreName;
            AppPreferences.setDisplayName(firestoreName);
          }
          userEmail.value = data['email'] ?? AppPreferences.getEmail() ?? "";
        }
      },
    );
  }
}

