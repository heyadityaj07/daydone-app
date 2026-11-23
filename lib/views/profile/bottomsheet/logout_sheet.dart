import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class LogoutSheet extends StatelessWidget {
  final VoidCallback onLogout;

  const LogoutSheet({super.key, required this.onLogout});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Align(
                alignment: Alignment.topRight,
                child: GestureDetector(
                  onTap: () => Get.back(),
                  child: Container(
                    height: 30,
                    width: 30,
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: theme.MprimaryText,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(
                      Icons.close,
                      color: theme.McardBackground,
                      size: 14,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 40),
              child: Column(
                children: [
                  Text(
                    'Log out?',
                    style: outfitBold(fontSize: 18, color: theme.MprimaryText),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'You\'ll be signed out of your account on this device.',
                    textAlign: TextAlign.center,
                    style: outfitRegular(
                      fontSize: 12,
                      color: theme.MsecondaryText,
                    ),
                  ),
                  Text(
                    'You can log back in anytime using your email and password.',
                    textAlign: TextAlign.center,
                    style: outfitRegular(
                      fontSize: 12,
                      color: theme.MsecondaryText,
                    ),
                  ),
                  const SizedBox(height: 24),
                  _buildLogoutButton(),
                  const SizedBox(height: 12),
                  _buildCancelButton(),
                  SizedBox(height: MediaQuery.of(context).padding.bottom + 50),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLogoutButton() {
    return GestureDetector(
      onTap: () {
        Get.back();
        onLogout();
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: errorColor, // Design-specific red
          borderRadius: BorderRadius.circular(20),
        ),
        child: Center(
          child: Text(
            'Log out',
            style: outfitMedium(fontSize: 18, color: white),
          ),
        ),
      ),
    );
  }

  Widget _buildCancelButton() {
    return GestureDetector(
      onTap: () => Get.back(),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: secondarybackground,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Center(
          child: Text(
            'Cancel',
            style: outfitMedium(fontSize: 18, color: primary),
          ),
        ),
      ),
    );
  }
}
