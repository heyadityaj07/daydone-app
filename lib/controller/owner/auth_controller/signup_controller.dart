import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/controller/subscription_controller.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/routes/routes.dart';
import 'package:facebook_app_events/facebook_app_events.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class SignupController extends GetxController {
  final fullNameController = TextEditingController();
  final businessNameController = TextEditingController();
  final emailController = TextEditingController();
  final phoneController = TextEditingController(text: '+44');
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  var step = 1.obs;
  var isLoading = false.obs;
  var agreeToTerms = false.obs;
  var showPassword = false.obs;
  var showConfirmPassword = false.obs;

  // OTP logic
  final otpControllers = List.generate(6, (index) => TextEditingController());
  var otpTimer = 600.obs;
  var canResend = false.obs;
  Timer? _timer;

  final _functions = FirebaseFunctions.instance;
  final _auth = FirebaseAuth.instance;

  @override
  void onClose() {
    _timer?.cancel();
    fullNameController.dispose();
    businessNameController.dispose();
    emailController.dispose();
    phoneController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    for (var c in otpControllers) {
      c.dispose();
    }
    super.onClose();
  }

  void startOtpTimer() {
    _timer?.cancel();
    otpTimer.value = 600;
    canResend.value = false;
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (otpTimer.value > 0) {
        otpTimer.value--;
      } else {
        canResend.value = true;
        timer.cancel();
      }
    });
  }

  String formatTime(int seconds) {
    int mins = seconds ~/ 60;
    int secs = seconds % 60;
    return '$mins:${secs.toString().padLeft(2, '0')}';
  }

  Future<void> sendOtp() async {
    if (fullNameController.text.trim().isEmpty) {
      AppSnackbar().show(
        title: "Error",
        message: "Please enter your full name",
        type: SnackType.error,
      );
      return;
    }
    if (emailController.text.trim().isEmpty ||
        !GetUtils.isEmail(emailController.text.trim())) {
      AppSnackbar().show(
        title: "Error",
        message: "Please enter a valid email",
        type: SnackType.error,
      );
      return;
    }
    if (phoneController.text.trim().isEmpty) {
      AppSnackbar().show(
        title: "Error",
        message: "Please enter your phone number",
        type: SnackType.error,
      );
      return;
    }

    // UK Phone validation: +44 followed by exactly 10 digits
    final phoneRegex = RegExp(r'^\+44\d{10}$');
    if (!phoneRegex.hasMatch(phoneController.text.trim())) {
      AppSnackbar().show(
        title: "Error",
        message:
            "Please enter a valid UK phone number: +44 followed by 10 digits (e.g., +447123456789)",
        type: SnackType.error,
      );
      return;
    }
    if (passwordController.text.length < 6) {
      AppSnackbar().show(
        title: "Error",
        message: "Password must be at least 6 characters",
        type: SnackType.error,
      );
      return;
    }
    if (passwordController.text != confirmPasswordController.text) {
      AppSnackbar().show(
        title: "Error",
        message: "Passwords do not match",
        type: SnackType.error,
      );
      return;
    }
    if (!agreeToTerms.value) {
      AppSnackbar().show(
        title: "Error",
        message: "You must agree to the Terms & Privacy Policy",
        type: SnackType.error,
      );
      return;
    }

    isLoading.value = true;
    try {
      final callable = _functions.httpsCallable('sendSignupOTP');
      final result = await callable.call({
        'email': emailController.text.trim(),
        'fullName': fullNameController.text.trim(),
      });

      if (result.data['success'] == true) {
        AppSnackbar().show(
          title: "Success",
          message: "Verification code sent to your email",
          type: SnackType.success,
        );
        step.value = 2;
        startOtpTimer();
      }
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: 'User Account Exist in Database Please check it',
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> verifyOtp() async {
    String otp = otpControllers.map((e) => e.text).join();
    if (otp.length != 6) {
      AppSnackbar().show(
        title: "Error",
        message: "Please enter the complete 6-digit code",
        type: SnackType.error,
      );
      return;
    }

    isLoading.value = true;
    try {
      final callable = _functions.httpsCallable('verifySignupOTP');
      final result = await callable.call({
        'email': emailController.text.trim(),
        'otp': otp,
        'password': passwordController.text,
        'businessName': businessNameController.text.trim().isEmpty
            ? fullNameController.text.trim()
            : businessNameController.text.trim(),
        'phone': phoneController.text.trim(),
      });

      if (result.data['success'] == true) {
        // Sign in automatically
        UserCredential userCredential = await _auth.signInWithEmailAndPassword(
          email: emailController.text.trim(),
          password: passwordController.text,
        );

        User? user = userCredential.user;
        if (user != null) {
          // Mark navigation as handled to prevent AuthGate race conditions
          AppPreferences.markNavigationHandled();

          // Fetch the user document to get tenantId and role
          final userDoc = await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .get();

          if (userDoc.exists) {
            final data = userDoc.data()!;
            String tenantId = data['tenantId'] ?? '';
            String role = data['role'] ?? 'owner';
            String firestoreName = data['fullName'] ?? data['name'] ?? '';
            String displayName = firestoreName.isNotEmpty
                ? firestoreName
                : (user.displayName ?? "");

            // Save to preferences
            await AppPreferences.setLoginStatus(true);
            await AppPreferences.setUserId(user.uid);
            await AppPreferences.setEmail(user.email ?? "");
            await AppPreferences.setDisplayName(displayName);
            await AppPreferences.setTenantId(tenantId);
            await AppPreferences.setRole(role);
          }
        }

        final facebookAppEvents = FacebookAppEvents();
        await facebookAppEvents.logCompletedRegistration(
          registrationMethod: 'email',
        );

        if (Get.isRegistered<SubscriptionController>()) {
          Get.find<SubscriptionController>().refreshStatus();
        }

        // ── Auto-create an onboarding customer so the user doesn't have to ──
        // Uses Company Name (or Full Name if no company) + signup email.
        try {
          final tenantId = AppPreferences.getTenantId() ?? '';
          final uid = AppPreferences.getUserId() ?? '';
          if (tenantId.isNotEmpty && uid.isNotEmpty) {
            final customerName = businessNameController.text.trim().isNotEmpty
                ? businessNameController.text.trim()
                : fullNameController.text.trim();
            final customerEmail = emailController.text.trim();

            final custRef = await FirebaseFirestore.instance
                .collection('customers')
                .add({
                  'fullName': customerName,
                  'email': customerEmail,
                  'tenantId': tenantId,
                  'source': 'auto-onboarding',
                  'createdAt': FieldValue.serverTimestamp(),
                  'createdBy': uid,
                  'phone': phoneController.text.trim(),
                  'address': '',
                  'notes': '',
                });
            // Update the doc with its own ID for consistency
            await custRef.update({'id': custRef.id});
            // Store in SharedPreferences so the onboarding dialog can pre-select it
            await AppPreferences.setOnboardingCustomerId(custRef.id);
          }
        } catch (e) {
          debugPrint('SignupController: auto-customer creation failed – $e');
          // Non-critical – onboarding can still continue without pre-selection
        }

        AppSnackbar().show(
          title: "Welcome",
          message: "Account created successfully!",
          type: SnackType.success,
        );
        Get.offAllNamed(Routes.mainNav);
      }
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: e.toString(),
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> resendOtp() async {
    if (!canResend.value) return;

    isLoading.value = true;
    try {
      final callable = _functions.httpsCallable('resendSignupOTP');
      final result = await callable.call({
        'email': emailController.text.trim(),
      });

      if (result.data['success'] == true) {
        AppSnackbar().show(
          title: "Success",
          message: "New verification code sent!",
          type: SnackType.success,
        );
        startOtpTimer();
        for (var c in otpControllers) {
          c.clear();
        }
      }
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: e.toString(),
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }
}
