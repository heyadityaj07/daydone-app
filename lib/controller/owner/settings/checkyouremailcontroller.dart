import 'package:cloud_functions/cloud_functions.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:get/get.dart';

class CheckYourEmailController extends GetxController {
  final isLoading = false.obs;

  String get email => Get.arguments?['email'] ?? '';

  void backtologin() {
    Get.back();
    Get.back();
  }

  /// Simulated resend link logic
  Future<void> resendLink() async {
    if (isLoading.value) return;

    try {
      isLoading.value = true;

      final functions = FirebaseFunctions.instanceFor(region: 'us-central1');
      final callable = functions.httpsCallable('sendPasswordResetEmail');
      await callable.call({'email': email.trim().toLowerCase()});

      AppSnackbar().show(
        title: "Success",
        message: "Reset link resent to your email",
        type: SnackType.success,
      );

      Get.back();
      Get.back();
    } on FirebaseFunctionsException catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to resend link. Try again.",
        type: SnackType.error,
      );
    } catch (e) {
      AppSnackbar().show(
        title: "Error",
        message: "Failed to resend link. Try again.",
        type: SnackType.error,
      );
    } finally {
      isLoading.value = false;
    }
  }
}
