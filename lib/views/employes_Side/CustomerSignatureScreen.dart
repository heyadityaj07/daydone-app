import 'dart:convert';

import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/controller/owner/settings/SignatureControlleremp.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:signature/signature.dart';

import '../../../configure/color.dart';
import '../../../configure/frontfamily.dart';
import '../../../configure/theme_helper.dart';

class CustomerSignatureScreen extends GetView<SignatureemployeController> {
  const CustomerSignatureScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    final signaturePad = SignatureController(
      penStrokeWidth: 3,
      penColor: Colors.black,
      exportBackgroundColor: Colors.white,
    );

    return Scaffold(
      backgroundColor: theme.currentBgColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.titleColor),
          onPressed: () => Get.back(),
        ),
        title: Text(
          "Customer Signature",
          style: outfitBold(fontSize: 20, color: theme.titleColor),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Please sign to confirm the work has been completed.",
              style: outfitRegular(fontSize: 16, color: theme.bodyColor),
            ),
            const SizedBox(height: 24),
            Container(
              height: 200,
              decoration: BoxDecoration(
                border: Border.all(color: theme.dividerColor),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Signature(
                controller: signaturePad,
                height: 200,
                backgroundColor: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => signaturePad.clear(),
                  child: Text(
                    "Clear",
                    style: outfitMedium(fontSize: 16, color: theme.linkColor),
                  ),
                ),
              ],
            ),
            const Spacer(),
            Obx(
              () => Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: primary.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: primary.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      height: 24,
                      width: 24,
                      child: Checkbox(
                        value: controller.sendEmailToCustomer.value,
                        onChanged: (val) {
                          if (val != null) {
                            controller.sendEmailToCustomer.value = val;
                          }
                        },
                        activeColor: primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Send certificate to customer via email",
                            style: outfitMedium(
                              fontSize: 14,
                              color: theme.titleColor,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            "A PDF of the completed certificate will be emailed.",
                            style: outfitRegular(fontSize: 12, color: primary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDFA),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFCCFBF1)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.info,
                        size: 16,
                        color: Color(0xFF0F766E),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "Important Notice",
                        style: outfitMedium(
                          fontSize: 14,
                          color: const Color(0xFF0F766E),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    "• Signatures are legally binding declarations\n• Certificates are stored in your records for compliance\n• This certificate is valid for 12 months from the inspection date",
                    style: outfitRegular(
                      fontSize: 12,
                      color: const Color(0xFF0F766E),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: GestureDetector(
                onTap: () async {
                  if (signaturePad.isNotEmpty) {
                    final signature = await signaturePad.toPngBytes();
                    if (signature != null) {
                      final base64String = base64Encode(signature);
                      controller.finalizeWithCustomerSignature(base64String);
                    }
                  } else {
                    AppSnackbar().show(
                      title: 'Error',
                      message: 'Please provide your signature',
                      position: SnackPosition.BOTTOM,
                      type: SnackType.error,
                    );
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
                      "Confirm Signature",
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
            Container(
              width: double.infinity,
              height: 48,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: theme.isDarkMode ? darkSecondaryBackground : accent4,
              ),
              child: TextButton(
                onPressed: () => Get.back(),
                style: TextButton.styleFrom(
                  foregroundColor: primary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text("Cancel"),
              ),
            ),
            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }
}
