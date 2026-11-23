import 'package:day_done/controller/employees_side/employee_profile_controller.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../configure/color.dart';
import '../../../configure/frontfamily.dart';
import '../../../configure/theme_helper.dart';

class EditProfileEmployeeScreen extends GetView<EmployeeProfileController> {
  const EditProfileEmployeeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Scaffold(
      backgroundColor: theme.currentBgColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              _buildHeader(context),
              Expanded(
                child: Obx(() {
                  if (controller.isLoading.value) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  return SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 20),

                        // Full Name Field
                        Text(
                          "Full Name",
                          style: outfitRegular(
                            fontSize: 14,
                            color: theme.bodyColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: controller.nameTextController,
                          style: outfitTextStyle(
                            fontSize: 14,
                            color: theme.MprimaryText,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Enter your name',
                            hintStyle: outfitTextStyle(
                              fontSize: 14,
                              color: theme.MsecondaryText,
                            ),
                            filled: true,
                            fillColor: theme.McardBackground,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: theme.MstrokeColor),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: theme.MstrokeColor),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: primaryTheme,
                                width: 2,
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Email Field (Read Only)
                        Text(
                          "Email address",
                          style: outfitRegular(
                            fontSize: 14,
                            color: theme.bodyColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: controller.emailTextController,
                          readOnly: true,
                          style: outfitTextStyle(
                            fontSize: 14,
                            color: theme.MsecondaryText,
                          ),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: theme.McardBackground.withOpacity(0.5),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: theme.MstrokeColor),
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Contact Number Field
                        Text(
                          "Contact Number",
                          style: outfitRegular(
                            fontSize: 14,
                            color: theme.bodyColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: controller.phoneTextController,
                          style: outfitTextStyle(
                            fontSize: 14,
                            color: theme.MprimaryText,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Enter contact number',
                            hintStyle: outfitTextStyle(
                              fontSize: 14,
                              color: theme.MsecondaryText,
                            ),
                            filled: true,
                            fillColor: theme.McardBackground,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: theme.MstrokeColor),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(color: theme.MstrokeColor),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: const BorderSide(
                                color: primaryTheme,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 40),

                        // Save Changes Button
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () => controller.updateProfile(),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.activeColor,
                              foregroundColor: white,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              "Save Changes",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),

                        // Cancel Button
                        SizedBox(
                          width: double.infinity,
                          child: TextButton(
                            onPressed: () => Get.back(),
                            style: TextButton.styleFrom(
                              backgroundColor: theme.isDarkMode
                                  ? darkSecondaryBackground
                                  : accent4,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            child: Text(
                              "Cancel",
                              style: TextStyle(fontSize: 16, color: primary),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = ThemeConfig(context);
    return Row(
      children: [
        GestureDetector(
          onTap: () => Get.back(),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: theme.dividerColor),
              color: theme.cardBg,
            ),
            child: Icon(Icons.arrow_back, color: theme.titleColor, size: 20),
          ),
        ),
        37.width,
        Text(
          'Edit Profile',
          style: outfitBold(fontSize: 20, color: theme.MprimaryText),
        ),
      ],
    );
  }
}
