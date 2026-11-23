import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CertificateGuard extends StatefulWidget {
  final Widget child;
  const CertificateGuard({super.key, required this.child});

  @override
  State<CertificateGuard> createState() => _CertificateGuardState();
}

class _CertificateGuardState extends State<CertificateGuard> {
  bool? _isAvailable;
  bool _isLoading = true;
  StreamSubscription? _subscription;

  @override
  void initState() {
    super.initState();
    _checkAccess();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void _checkAccess() {
    final tenantId = AppPreferences.getTenantId();
    if (tenantId == null) {
      if (mounted) setState(() => _isLoading = false);
      return;
    }

    _subscription = FirebaseFirestore.instance
        .collection('tenants')
        .doc(tenantId)
        .snapshots()
        .listen(
          (doc) {
            if (doc.exists) {
              final data = doc.data()!;
              final features = data['features'] as Map<String, dynamic>? ?? {};
              final certificatesEnabled =
                  features['certificatesEnabled'] ?? false;
              final wasteManagementEnabled =
                  features['wasteManagementEnabled'] ?? false;

              if (mounted) {
                setState(() {
                  _isAvailable = certificatesEnabled || wasteManagementEnabled;
                  _isLoading = false;
                });
              }
            } else {
              if (mounted) {
                setState(() {
                  _isAvailable = false;
                  _isLoading = false;
                });
              }
            }
          },
          onError: (e) {
            debugPrint("Error checking certificate access: $e");
            if (mounted) {
              setState(() {
                _isAvailable = false;
                _isLoading = false;
              });
            }
          },
        );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(
                "Checking access...",
                style: outfitRegular(fontSize: 14, color: Colors.grey),
              ),
            ],
          ),
        ),
      );
    }

    if (_isAvailable == false) {
      return _AccessDeniedScreen();
    }

    return widget.child;
  }
}

class _AccessDeniedScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Scaffold(
      backgroundColor: theme.currentBgColor,
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.errorBg,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.cancel_outlined,
                color: theme.errorText,
                size: 64,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              "Feature Not Available",
              style: outfitBold(fontSize: 24, color: theme.titleColor),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              "The certificate management feature is not enabled for your account.",
              style: outfitRegular(fontSize: 16, color: theme.bodyColor),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.activeColor.withOpacity(0.05),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.activeColor.withOpacity(0.1)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.shield_outlined,
                    color: theme.activeColor,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Want to use certificates?",
                          style: outfitMedium(
                            fontSize: 14,
                            color: theme.titleColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Contact your administrator or our support team to enable this feature for your account.",
                          style: outfitRegular(
                            fontSize: 13,
                            color: theme.bodyColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Get.back(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.activeColor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  "Go Back",
                  style: outfitMedium(fontSize: 16, color: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              "Need help? Contact support at support@daydone.co.uk",
              style: outfitRegular(fontSize: 12, color: theme.bodyColor),
            ),
          ],
        ),
      ),
    );
  }
}
