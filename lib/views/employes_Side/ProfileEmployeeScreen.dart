import 'package:day_done/controller/employees_side/employee_profile_controller.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/views/employes_Side/EditProfileEmployeeScreen.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../configure/color.dart';
import '../../../configure/frontfamily.dart';
import '../../../configure/theme_helper.dart';

class ProfileEmployeeScreen extends GetView<EmployeeProfileController> {
  const ProfileEmployeeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Ensuring the controller is put into the memory if not already there
    Get.put(EmployeeProfileController());

    return Scaffold(
      // Using Obx here to ensure background color updates when theme changes
      backgroundColor: Colors.transparent,
      body: Obx(() {
        final theme = ThemeConfig(context);

        return Container(
          color: theme.currentBgColor,
          child: SafeArea(
            child: controller.isLoading.value
                ? const Center(child: CircularProgressIndicator())
                : Column(
                    children: [
                      // Header with "Profile" and "Edit Profile"
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "Profile",
                              style: outfitBold(
                                fontSize: 20,
                                color: theme.titleColor,
                              ),
                            ),
                            GestureDetector(
                              onTap: () {
                                Get.to(() => const EditProfileEmployeeScreen());
                              },
                              child: Text(
                                "Edit Profile",
                                style: outfitMedium(
                                  fontSize: 16,
                                  color: theme.linkColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Scrollable content
                      Expanded(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 8),

                              // User Info Card (Name, Email, Phone, Status)
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: theme.isDarkMode
                                        ? [
                                            const Color(0xFF162A4D),
                                            const Color(0xFF0A111F),
                                          ]
                                        : [
                                            const Color(0xFFECF6FF),
                                            Colors.white,
                                          ],
                                    stops: const [0.1, 1.0],
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                  ),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Row(
                                  children: [
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              Text(
                                                controller.fullName.value,
                                                style: outfitBold(
                                                  fontSize: 18,
                                                  color: theme.titleColor,
                                                ),
                                              ),
                                              const Spacer(),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 2,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: theme.badgeBg,
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Text(
                                                  controller.status.value,
                                                  style: outfitRegular(
                                                    fontSize: 10,
                                                    color: theme.badgeText,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.email_outlined,
                                                color: theme.MsecondaryText,
                                                size: 18,
                                              ),
                                              12.width,
                                              Text(
                                                controller.email.value,
                                                style: outfitRegular(
                                                  fontSize: 14,
                                                  color: theme.bodyColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8),
                                          Row(
                                            children: [
                                              Icon(
                                                Icons.call,
                                                color: theme.MsecondaryText,
                                                size: 18,
                                              ),
                                              12.width,
                                              Text(
                                                controller
                                                        .phoneNumber
                                                        .value
                                                        .isEmpty
                                                    ? "No contact number"
                                                    : controller
                                                          .phoneNumber
                                                          .value,
                                                style: outfitRegular(
                                                  fontSize: 14,
                                                  color: theme.bodyColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),

                              // WORK INFORMATION Section
                              _buildSectionHeader(
                                "WORK INFORMATION",
                                theme: theme,
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: _cardDecoration(theme),
                                child: Column(
                                  children: [
                                    _buildInfoRow(
                                      "Company",
                                      controller.companyName.value,
                                      theme,
                                    ),
                                    const SizedBox(height: 12),
                                    _buildInfoRow(
                                      "Jobs Assigned",
                                      "${controller.jobsAssigned.value}",
                                      theme,
                                    ),
                                    const SizedBox(height: 12),
                                    _buildInfoRow(
                                      "Customer Access",
                                      controller.customerAccess.value
                                          ? "Yes"
                                          : "No",
                                      theme,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),

                              // APPEARANCE Section
                              _buildSectionHeader("APPEARANCE", theme: theme),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: _cardDecoration(theme),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceAround,
                                  children: [
                                    _appearanceOption(
                                      "Light",
                                      theme,
                                      ThemeMode.light,
                                    ),
                                    _appearanceOption(
                                      "Dark",
                                      theme,
                                      ThemeMode.dark,
                                    ),
                                    _appearanceOption(
                                      "System",
                                      theme,
                                      ThemeMode.system,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),

                              // SECURITY Section
                              _buildSectionHeader("SECURITY", theme: theme),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(16),
                                decoration: _cardDecoration(theme),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            "Enable Biometric Lock (Face ID / Fingerprint)",
                                            style: outfitBold(
                                              fontSize: 14,
                                              color: theme.titleColor,
                                            ),
                                          ),
                                        ),
                                        Switch.adaptive(
                                          value: controller
                                              .isBiometricsEnabled
                                              .value,
                                          onChanged: (v) =>
                                              controller.toggleBiometrics(v),
                                          activeColor: theme.activeColor,
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      "When enabled, DayDone will ask for Face ID or Fingerprint each time you open the app for quick and secure access.",
                                      style: outfitRegular(
                                        fontSize: 12,
                                        color: theme.MsecondaryText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 24),

                              // LEGAL Section
                              _buildSectionHeader("LEGAL", theme: theme),
                              const SizedBox(height: 12),
                              Container(
                                decoration: _cardDecoration(theme),
                                clipBehavior: Clip
                                    .antiAlias, // Ensures InkWell ripple matches border radius
                                child: Column(
                                  children: [
                                    Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        onTap: () =>
                                            Get.toNamed(Routes.termsConditions),
                                        child: Padding(
                                          padding: const EdgeInsets.all(16),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                "Terms & Conditions",
                                                style: outfitMedium(
                                                  fontSize: 14,
                                                  color: theme.MprimaryText,
                                                ),
                                              ),
                                              Icon(
                                                Icons.chevron_right,
                                                size: 20,
                                                color: theme.MsecondaryText,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                      ),
                                      child: Divider(
                                        height: 1,
                                        color: theme.dividerColor.withOpacity(
                                          0.5,
                                        ),
                                      ),
                                    ),
                                    Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        onTap: () =>
                                            Get.toNamed(Routes.privacyPolicy),
                                        child: Padding(
                                          padding: const EdgeInsets.all(16),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                "Privacy Policy",
                                                style: outfitMedium(
                                                  fontSize: 14,
                                                  color: theme.MprimaryText,
                                                ),
                                              ),
                                              Icon(
                                                Icons.chevron_right,
                                                size: 20,
                                                color: theme.MsecondaryText,
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 32),

                              // Logout Button
                              Center(
                                child: GestureDetector(
                                  onTap: () => _showLogoutSheet(context),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                      horizontal: 32,
                                    ),
                                    decoration: BoxDecoration(
                                      color: errorRed.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: errorRed.withOpacity(0.3),
                                      ),
                                    ),
                                    child: Text(
                                      "Logout",
                                      style: outfitMedium(
                                        fontSize: 16,
                                        color: errorRed,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 40),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
          ),
        );
      }),
    );
  }

  // Section header
  Widget _buildSectionHeader(String title, {required ThemeConfig theme}) {
    return Text(
      title,
      style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
    );
  }

  // Card decoration
  BoxDecoration _cardDecoration(ThemeConfig theme) {
    return BoxDecoration(
      color: theme.McardBackground,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: theme.MstrokeColor),
    );
  }

  // Info row with label and value
  Widget _buildInfoRow(String label, String value, ThemeConfig theme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: outfitRegular(fontSize: 14, color: theme.bodyColor)),
        Text(
          value,
          style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
        ),
      ],
    );
  }

  // Appearance option tile (selectable)
  Widget _appearanceOption(String label, ThemeConfig theme, ThemeMode mode) {
    // We use the controller's reactive theme mode to ensure it redraws instantly
    final bool isSelected = controller.currentThemeMode.value == mode;

    return GestureDetector(
      onTap: () {
        // Set the theme mode and force a rebuild
        Get.changeThemeMode(mode);
        // We call update() or rely on the fact that Get.changeThemeMode
        // triggers a global rebuild, but adding a small delay or local
        // reactive state helps in some GetX versions.
        controller.updateThemeMode(mode);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
        decoration: BoxDecoration(
          color: isSelected ? theme.activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? theme.activeColor : theme.dividerColor,
          ),
        ),
        child: Text(
          label,
          style: outfitMedium(
            fontSize: 12,
            color: isSelected ? white : theme.bodyColor,
          ),
        ),
      ),
    );
  }

  // Logout confirmation bottom sheet
  void _showLogoutSheet(BuildContext context) {
    final theme = ThemeConfig(context);
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: theme.isDarkMode ? darkSecondaryBackground : white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Log out?",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: theme.MprimaryText,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              "You'll be signed out of your account on this device.\nYou can log back in anytime using your email and password.",
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.MsecondaryText, fontSize: 14),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  Get.back();
                  controller.logout();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: errorRed,
                  foregroundColor: white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: const Text("Logout"),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: Container(
                decoration: BoxDecoration(
                  color: theme.isDarkMode ? darkSecondaryBackground : accent4,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TextButton(
                  onPressed: () => Get.back(),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.grey[700],
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                  child: const Text("Cancel"),
                ),
              ),
            ),
            const SizedBox(height: 60),
          ],
        ),
      ),
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
    );
  }
}
