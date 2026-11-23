import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/controller/subscription_controller.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/routes/routes.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:get/get.dart';

class SessionController extends GetxController {
  StreamSubscription? _sessionSubscription;

  StreamSubscription? _tenantSubscription;

  @override
  void onInit() {
    super.onInit();
    _startAuthListener();
  }

  void _startAuthListener() {
    FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user != null) {
        _startSessionListeners(user.uid);
      } else {
        _stopSessionListeners();
      }
    });
  }

  void _startSessionListeners(String uid) {
    _stopSessionListeners(); // Clear any existing listeners

    // 1. User Document Listener (Session + Status)
    _sessionSubscription = FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .snapshots()
        .listen((snapshot) {
          if (!snapshot.exists) return;

          final data = snapshot.data();
          if (data == null) return;

          // Multi-device session check removed to allow simultaneous logins

          // Account status check (Inactive)
          if (data['status'] == 'inactive') {
            _handleForceLogout(
              title: "Account Disabled",
              message:
                  "Your account has been deactivated. Please contact support.",
            );
          }
        });

    // 2. Tenant Document Listener (Subscription)
    final tenantId = AppPreferences.getTenantId();
    if (tenantId != null && tenantId.isNotEmpty) {
      _tenantSubscription = FirebaseFirestore.instance
          .collection('tenants')
          .doc(tenantId)
          .snapshots()
          .listen((snapshot) {
            if (!snapshot.exists) return;

            final role = AppPreferences.getRole();
            if (role?.toLowerCase() != 'employee')
              return; // Only kick employees

            // Calculate subscription status
            // Note: SubscriptionController.calculateStatus is static
            final status = SubscriptionController.calculateStatus(
              snapshot.data()!,
            );
            if (!status.isAllowed) {
              _handleForceLogout(
                title: "Access Restricted",
                message:
                    "Your business subscription has expired. Please contact your administrator.",
              );
            }
          });
    }
  }

  void _stopSessionListeners() {
    _sessionSubscription?.cancel();
    _tenantSubscription?.cancel();
    _sessionSubscription = null;
    _tenantSubscription = null;
  }

  Future<void> _handleForceLogout({
    required String title,
    required String message,
  }) async {
    _stopSessionListeners();

    // If the user hasn't fully logged in locally (e.g. SignInController is still processing
    // the initial sign-in validations), let SignInController handle the UI and logout.
    if (!AppPreferences.isLoggedIn()) {
      return;
    }

    // Clear local data
    await FirebaseAuth.instance.signOut();
    await AppPreferences.clearUserSession();

    // Show message to user
    AppSnackbar().show(title: title, message: message, type: SnackType.warning);

    // Redirect to login
    Get.offAllNamed(Routes.signIn);
  }

  @override
  void onClose() {
    _stopSessionListeners();
    super.onClose();
  }
}
