import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/controller/subscription_controller.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/services/fcm_service.dart';
import 'package:day_done/services/secure_storage_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SignInController extends GetxController {
  // Text Controllers
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  // Focus Nodes
  final emailFocusNode = FocusNode();
  final passwordFocusNode = FocusNode();

  // Observables
  final isPasswordVisible = false.obs;
  final isLoading = false.obs;

  // Email validation regex
  static const String emailRegex =
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$';

  final isBiometricAvailable = false.obs;
  @override
  void onClose() {
    emailController.dispose();
    passwordController.dispose();
    emailFocusNode.dispose();
    passwordFocusNode.dispose();
    super.onClose();
  }

  // Toggle password visibility
  void togglePasswordVisibility() {
    isPasswordVisible.value = !isPasswordVisible.value;
  }

  // Validate email format
  bool isValidEmail(String email) {
    final RegExp emailRegExp = RegExp(emailRegex);
    return emailRegExp.hasMatch(email);
  }

  // Sign in function
  Future<void> signIn() async {
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    // Check if fields are empty
    if (email.isEmpty || password.isEmpty) {
      AppSnackbar().show(
        title: "Error",
        message: "Please fill in all fields",
        type: SnackType.error,
      );
      return;
    }

    // Check if email format is valid
    if (!isValidEmail(email)) {
      AppSnackbar().show(
        title: "Error",
        message: "Please enter a valid email address",
        type: SnackType.error,
      );
      return;
    }

    // Check password length
    if (password.length < 6) {
      AppSnackbar().show(
        title: "Error",
        message: "Password must be at least 6 characters",
        type: SnackType.error,
      );
      return;
    }

    isLoading.value = true;
    try {
      UserCredential userCredential = await FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: password);

      User? user = userCredential.user;

      if (user == null) {
        throw Exception("Authentication failed: User is null");
      }

      // Mark navigation as handled IMMEDIATELY after sign-in succeeds.
      // authStateChanges() fires during the awaits below, so this flag
      // must be set NOW before any async gap allows AuthGate to navigate.
      AppPreferences.markNavigationHandled();

      // ================= FETCH & VALIDATE TENANT ID =================
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (!userDoc.exists ||
          userDoc.data()?['tenantId'] == null ||
          (userDoc.data()?['tenantId'].toString().isEmpty ?? false)) {
        // Sign out if tenantId is missing
        await FirebaseAuth.instance.signOut();
        AppSnackbar().show(
          title: "Access Denied",
          message:
              "No tenant ID found for this account. Please contact support.",
          type: SnackType.error,
        );
        return;
      }

      // Check if account is inactive
      if (userDoc.data()?['status'] == 'inactive') {
        await FirebaseAuth.instance.signOut();
        AppSnackbar().show(
          title: "Account Inactive",
          message: "Your account has been deactivated. Please contact support.",
          type: SnackType.error,
        );
        return;
      }

      String tenantId = userDoc.data()!['tenantId'];
      String role = userDoc.data()?['role'] ?? 'employee';

      // Extract profile name from Firestore document
      String? firestoreName =
          userDoc.data()?['fullName'] ?? userDoc.data()?['name'];
      String displayName =
          (firestoreName != null && firestoreName.trim().isNotEmpty)
          ? firestoreName
          : (user.displayName ?? "");

      // ================= SAVE SESSION =================
      String sessionId =
          "${DateTime.now().millisecondsSinceEpoch}_${user.uid.substring(0, 5)}";
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update(
        {'sessionId': sessionId},
      );

      await AppPreferences.setSessionId(sessionId);
      await AppPreferences.setLoginStatus(true);
      await AppPreferences.setUserId(user.uid);
      await AppPreferences.setEmail(user.email ?? "");
      await AppPreferences.setDisplayName(displayName);
      await AppPreferences.setTenantId(tenantId);
      await AppPreferences.setRole(role);

      // ================= VALIDATE TENANT SUBSCRIPTION =================
      final subController = Get.find<SubscriptionController>();
      final subStatus = await subController.getTenantStatus(tenantId);

      if (!subStatus.isAllowed && role.toLowerCase() == 'employee') {
        // Block employees if tenant is expired
        await FirebaseAuth.instance.signOut();
        AppSnackbar().show(
          title: "Access Restricted",
          message:
              "Your business subscription needs attention. Please contact your administrator.",
          type: SnackType.error,
        );
        return;
      }

      // Refresh subscription listener with new tenantId for owners (or allowed employees)
      subController.refreshStatus();

      // Save credentials for biometric auto-login
      await SecureStorageService.saveCredentials(email, password);

      // Save FCM token non-blocking — don't await, let it run in background
      FCMService.instance.refreshAndSaveToken();

      // Navigate based on role
      if (role.toLowerCase() == "employee") {
        Get.offAllNamed(Routes.empNav);
      } else {
        Get.offAllNamed(Routes.mainNav);
      }
    } on FirebaseAuthException catch (e) {
      String message = 'An error occurred';
      if (e.code == 'user-not-found') {
        message = 'No user found for that email.';
      } else if (e.code == 'wrong-password' || e.code == 'invalid-credential') {
        message = 'Invalid email or password.';
      } else {
        message = 'Authentication failed. Please try again.';
      }
      AppSnackbar().show(
        title: 'Error',
        message: message,
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
    } catch (e) {
      AppSnackbar().show(
        title: 'Error',
        message: e.toString(),
        position: SnackPosition.BOTTOM,
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  // Forgot password function
  void forgotPassword() {
    Get.toNamed(Routes.forgotPassword);
  }
}
