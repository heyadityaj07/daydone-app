import 'dart:convert';

import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/settings/SignatureControlleremp.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:signature/signature.dart'
    as sig; // Use prefix to avoid name conflicts

class EngineerSignatureScreen extends GetView<SignatureemployeController> {
  const EngineerSignatureScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    // Create a SignatureController from the package
    final signaturePad = sig.SignatureController(
      penStrokeWidth: 3,
      penColor: Colors.black,
      exportBackgroundColor: Colors.white,
    );

    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: theme.titleColor),
          onPressed: () => Get.back(),
        ),
        title: Text(
          "Engineer Signature",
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
              style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
            ),
            const SizedBox(height: 24),
            Container(
              height: 200,
              decoration: BoxDecoration(
                border: Border.all(color: theme.dividerColor),
                borderRadius: BorderRadius.circular(12),
              ),
              child: sig.Signature(
                controller: signaturePad,
                height: 190,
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
            SizedBox(
              width: double.infinity,
              child: GestureDetector(
                onTap: () async {
                  if (signaturePad.isNotEmpty) {
                    final signature = await signaturePad.toPngBytes();
                    if (signature != null) {
                      final base64String = base64Encode(signature);
                      await controller.finalizeWithEngineerSignature(
                        base64String,
                      );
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
