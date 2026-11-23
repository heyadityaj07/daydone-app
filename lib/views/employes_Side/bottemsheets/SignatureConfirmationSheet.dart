import 'package:day_done/routes/routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../configure/color.dart';
import '../../../configure/theme_helper.dart';
import '../../../controller/owner/settings/certificate_controller.dart';

class SignatureConfirmationSheet extends StatelessWidget {
  const SignatureConfirmationSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: theme.isDarkMode ? darkSecondaryBackground : white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            "Collect signatures to complete?",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: theme.MprimaryText,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            "You and the customer must sign to finish this certificate.",
            textAlign: TextAlign.center,
            style: TextStyle(color: theme.bodyColor, fontSize: 14),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: GestureDetector(
              onTap: () {
                final certController = Get.find<CertificateController>();
                final id = certController.pendingCertificateId;
                Get.back(); // close sheet
                if (id != null) {
                  //   Get.toNamed('/engineer-signature', arguments: id);
                  Get.toNamed(Routes.engineerSignature, arguments: id);
                }
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF58ACFE), Color(0xFF1E5DE7)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(
                  child: Text(
                    "Continue",
                    style: TextStyle(
                      color: inverseText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () => Get.back(),
              style: TextButton.styleFrom(
                backgroundColor: theme.isDarkMode
                    ? darkSecondaryBackground
                    : accent4,
                foregroundColor: primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text("Cancel"),
            ),
          ),
          const SizedBox(height: 60),
        ],
      ),
    );
  }
}
