import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../configure/color.dart';
import '../../../configure/frontfamily.dart';
import '../../../configure/phone_formatter.dart';
import '../../../controller/employees_side/employees_controller.dart';

class AddEmployeeScreen extends GetView<EmployeesController> {
  AddEmployeeScreen({super.key}) {
    controller.clearForm();
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.only(left: 20, right: 20, top: 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Add New Employee",
                  style: outfitMedium(fontSize: 18, color: theme.MprimaryText),
                ),
                GestureDetector(
                  onTap: () => Get.back(),
                  child: Container(
                    height: 20,
                    width: 20,
                    decoration: BoxDecoration(
                      color: theme.isDarkMode ? Colors.white : Colors.black,
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Icon(
                      Icons.close,
                      size: 16,
                      color: theme.isDarkMode ? Colors.black : Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Full Name
            _buildLabel(context, "Full Name", isRequired: true),
            const SizedBox(height: 8),
            _buildTextField(
              context,
              controller.nameController,
              "Enter full name",
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s]')),
              ],
            ),
            const SizedBox(height: 16),

            // Email Address
            _buildLabel(context, "Email Address", isRequired: true),
            const SizedBox(height: 8),
            _buildTextField(
              context,
              controller.emailController,
              "Enter email address",
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 16),

            // Role Dropdown
            _buildLabel(context, "Role", isRequired: true),
            const SizedBox(height: 8),
            Obx(
              () => DropdownButtonFormField<String>(
                initialValue: controller.selectedRole.value,
                icon: Icon(
                  Icons.keyboard_arrow_down,
                  color: theme.MsecondaryText,
                ),
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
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
                    borderSide: BorderSide(color: primaryTheme),
                  ),
                  filled: true,
                  fillColor: theme.McardBackground,
                ),
                dropdownColor: theme.McardBackground,
                items: const [
                  DropdownMenuItem(value: 'employee', child: Text('Employee')),
                  DropdownMenuItem(value: 'manager', child: Text('Manager')),
                ],
                onChanged: (val) {
                  if (val != null) controller.selectedRole.value = val;
                },
                style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
              ),
            ),
            const SizedBox(height: 4),
            Obx(
              () => Text(
                controller.selectedRole.value == 'manager'
                    ? "Managers have access to view all team members and business data."
                    : "Employees only have access to their assigned jobs.",
                style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
              ),
            ),
            const SizedBox(height: 16),
            // Phone Number
            _buildLabel(context, "Phone Number", isRequired: true),
            const SizedBox(height: 8),
            _buildTextField(
              context,
              controller.phoneController,
              "Enter phone number (+44)",
              inputFormatters: [SignupPhoneFormatter()],
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 16),

            // Holiday Allowance
            _buildLabel(context, "Holiday Allowance", isRequired: true),
            const SizedBox(height: 8),
            _buildTextField(
              context,
              controller.holidayAllowanceController,
              "eg., 25",
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),

            // Can view customers?
            // Remove Can view customers toggle

            // Buttons
            Obx(() {
              final isLoading = controller.isLoading.value;
              return Container(
                width: double.infinity,
                height: 48,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [gradientStart, colorPrimary],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ElevatedButton(
                  onPressed: isLoading
                      ? null
                      : () {
                          final name = controller.nameController.text.trim();
                          final email = controller.emailController.text.trim();
                          final phone = controller.phoneController.text.trim();
                          final holidayText = controller
                              .holidayAllowanceController
                              .text
                              .trim();

                          // Name Validation
                          if (name.isEmpty) {
                            AppSnackbar().show(
                              title: 'Error',
                              message: 'Full name is required.',
                              position: SnackPosition.TOP,
                              type: SnackType.error,
                            );
                            return;
                          }
                          if (name.length < 3) {
                            AppSnackbar().show(
                              title: 'Error',
                              message:
                                  'Full name must be at least 3 characters.',
                              position: SnackPosition.TOP,
                              type: SnackType.error,
                            );
                            return;
                          }

                          // Email Validation
                          if (email.isEmpty) {
                            AppSnackbar().show(
                              title: 'Error',
                              message: 'Email address is required.',
                              position: SnackPosition.TOP,
                              type: SnackType.error,
                            );
                            return;
                          }
                          if (!GetUtils.isEmail(email)) {
                            AppSnackbar().show(
                              title: 'Invalid Email',
                              message: 'Please enter a valid email address.',
                              position: SnackPosition.TOP,
                              type: SnackType.error,
                            );
                            return;
                          }

                          // Phone Validation
                          if (phone == '+44' || phone.length < 13) {
                            AppSnackbar().show(
                              title: 'Error',
                              message:
                                  'Please enter a valid 10-digit phone number after +44.',
                              position: SnackPosition.TOP,
                              type: SnackType.error,
                            );
                            return;
                          }

                          // Holiday Allowance Validation
                          if (holidayText.isEmpty) {
                            AppSnackbar().show(
                              title: 'Error',
                              message: 'Holiday allowance is required.',
                              position: SnackPosition.TOP,
                              type: SnackType.error,
                            );
                            return;
                          }
                          final holiday = int.tryParse(holidayText);
                          if (holiday == null || holiday < 0) {
                            AppSnackbar().show(
                              title: 'Error',
                              message:
                                  'Please enter a valid number for holiday allowance.',
                              position: SnackPosition.TOP,
                              type: SnackType.error,
                            );
                            return;
                          }

                          controller.inviteEmployee(
                            name: name,
                            email: email,
                            phoneNumber: phone,
                            holidayAllowance: holiday,
                            role: controller.selectedRole.value,
                          );
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            color: white,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          "Send Invitation",
                          style: outfitMedium(fontSize: 16, color: white),
                        ),
                ),
              );
            }),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: TextButton(
                onPressed: () => Get.back(),
                style: TextButton.styleFrom(
                  backgroundColor: theme.isDarkMode
                      ? darkSecondaryBackground
                      : accent4,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: Text(
                  "Cancel",
                  style: outfitMedium(fontSize: 16, color: colorPrimary),
                ),
              ),
            ),
            // Handle Keyboard Spacing and Bottom Padding
            SizedBox(height: 50),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(
    BuildContext context,
    String text, {
    bool isRequired = false,
  }) {
    final theme = ThemeConfig(context);
    return RichText(
      text: TextSpan(
        text: text,
        style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
        children: [
          if (isRequired)
            TextSpan(
              text: " *",
              style: outfitMedium(fontSize: 14, color: errorRed),
            ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    BuildContext context,
    TextEditingController controller,
    String hint, {
    int? maxLength,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
  }) {
    final theme = ThemeConfig(context);
    return TextField(
      controller: controller,
      maxLength: maxLength,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(
        counterText: '', // Hides the length counter at the bottom edge
        hintText: hint,
        hintStyle: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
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
          borderSide: BorderSide(color: primaryTheme),
        ),
      ),
      style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
    );
  }
}
