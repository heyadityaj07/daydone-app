import 'package:cloud_functions/cloud_functions.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/routes/routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ForgotPasswordController extends GetxController {
  // Text Controllers
  final emailController = TextEditingController();

  // Focus Nodes
  final emailFocusNode = FocusNode();

  // Observables
  final isLoading = false.obs;

  // Email validation regex
  static const String emailRegex =
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$';

  @override
  void onClose() {
    emailController.dispose();
    emailFocusNode.dispose();
    super.onClose();
  }

  // Validate email format
  bool isValidEmail(String email) {
    final RegExp emailRegExp = RegExp(emailRegex);
    return emailRegExp.hasMatch(email);
  }

  // Send reset link function
  Future<void> sendResetLink() async {
    final email = emailController.text.trim();

    // Check if email is empty
    if (email.isEmpty) {
      AppSnackbar().show(
        title: "Error",
        message: "Please enter your email address",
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

    isLoading.value = true;
    try {
      final functions = FirebaseFunctions.instanceFor(region: 'us-central1');
      final callable = functions.httpsCallable('sendPasswordResetEmail');
      await callable.call({'email': email.trim().toLowerCase()});

      AppSnackbar().show(
        title: "Success",
        message: "Reset link sent to your email",
        type: SnackType.success,
      );
      // Navigate to check your email screen
      Get.toNamed(Routes.checkYourEmail, arguments: {'email': email});
    } on FirebaseFunctionsException catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: 'An error occurred',
        type: SnackType.error,
      );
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
