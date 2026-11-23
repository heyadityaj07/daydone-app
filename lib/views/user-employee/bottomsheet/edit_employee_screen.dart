import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/configure/widget/AppSwitch.dart';
import 'package:day_done/model/employee_model.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../configure/color.dart';
import '../../../configure/frontfamily.dart';
import '../../../configure/phone_formatter.dart';
import '../../../controller/employees_side/employees_controller.dart';

class EditEmployeeScreen extends GetView<EmployeesController> {
  final Employee employee;

  EditEmployeeScreen({super.key, required this.employee}) {
    // Pre-populate the controller's shared text fields
    controller.nameController.text = employee.fullName;
    controller.emailController.text = employee.email;
    controller.phoneController.text = employee.phoneNumber;
    controller.holidayAllowanceController.text = employee.holidayAllowance
        .toString();
    controller.canViewCustomers.value = employee.hasCustomerAccess;
    controller.canBeAssigned.value = employee.assignable;
    controller.selectedRole.value = employee.role.isNotEmpty
        ? employee.role
        : 'employee';
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    final currentUserRole = AppPreferences.getRole() ?? '';
    final currentUserEmail = AppPreferences.getEmail() ?? '';
    final bool isManagerEditingSelf =
        currentUserRole == 'manager' && currentUserEmail == employee.email;

    return Container(
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.only(left: 20, right: 20, top: 20),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Header ─────────────────────────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Edit Employee',
                    style: outfitMedium(
                      fontSize: 18,
                      color: theme.MprimaryText,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => Get.back(),
                    child: Container(
                      height: 20,
                      width: 20,
                      decoration: BoxDecoration(
                        color: theme.MprimaryText,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Icon(
                        Icons.close,
                        size: 16,
                        color: theme.McardBackground,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // ── Full Name ────────────────────────────────────────────────
              _label('Full Name', isRequired: false, theme: theme),
              const SizedBox(height: 8),
              _field(
                controller.nameController,
                'Enter full name',
                theme,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z\s]')),
                ],
              ),
              const SizedBox(height: 16),

              // ── Email (Read-only) ────────────────────────────────────────
              _label('Email (Read-only)', theme: theme),
              const SizedBox(height: 8),
              _field(
                controller.emailController,
                'Email',
                theme,
                readOnly: true,
              ),
              const SizedBox(height: 16),

              // ── Phone & Holiday Row ──────────────────────────────────────
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Phone', theme: theme),
                        const SizedBox(height: 8),
                        _field(
                          controller.phoneController,
                          'Phone',
                          theme,
                          keyboardType: TextInputType.phone,
                          inputFormatters: [SignupPhoneFormatter()],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label('Holiday Allowance', theme: theme),
                        const SizedBox(height: 8),
                        _field(
                          controller.holidayAllowanceController,
                          'e.g. 25',
                          theme,
                          keyboardType: TextInputType.number,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // ── Can view customers? ──────────────────────────────────────
              Obx(
                () => Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Can view customers?',
                      style: outfitMedium(
                        fontSize: 14,
                        color: theme.MprimaryText,
                      ),
                    ),
                    Opacity(
                      opacity: isManagerEditingSelf ? 0.5 : 1.0,
                      child: AppSwitch(
                        value: controller.canViewCustomers.value,
                        onChanged: isManagerEditingSelf
                            ? (val) {}
                            : (val) => controller.canViewCustomers.value = val,
                        activeColor: white,
                        activeTrackColor: theme.switchActiveTrack,
                        inactiveThumbColor: white,
                        inactiveTrackColor: theme.switchInactiveTrack,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // ── Allow jobs to be assigned ──────────────────────────────────────
              Obx(
                () => Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Allow jobs to be assigned to this employee',
                      style: outfitMedium(
                        fontSize: 14,
                        color: theme.MprimaryText,
                      ),
                    ),
                    Opacity(
                      opacity: isManagerEditingSelf ? 0.5 : 1.0,
                      child: AppSwitch(
                        value: controller.canBeAssigned.value,
                        onChanged: isManagerEditingSelf
                            ? (val) {}
                            : (val) => controller.canBeAssigned.value = val,
                        activeColor: white,
                        activeTrackColor: theme.switchActiveTrack,
                        inactiveThumbColor: white,
                        inactiveTrackColor: theme.switchInactiveTrack,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // ── Action Buttons ────────────────────────────────────────────
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: TextButton(
                        onPressed: () => Get.back(),
                        style: TextButton.styleFrom(
                          backgroundColor: theme.McardBackground,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                            side: BorderSide(color: theme.MstrokeColor),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: outfitMedium(
                            fontSize: 14,
                            color: theme.MprimaryText,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: controller.isLoading.value
                            ? null
                            : () {
                                final name = controller.nameController.text
                                    .trim();
                                final phone = controller.phoneController.text
                                    .trim();
                                final holidayText = controller
                                    .holidayAllowanceController
                                    .text
                                    .trim();

                                // Name Validation
                                if (name.isEmpty) {
                                  AppSnackbar().show(
                                    title: 'Error',
                                    message: 'Full name is required.',
                                    position: SnackPosition.BOTTOM,
                                    type: SnackType.error,
                                  );
                                  return;
                                }
                                if (name.length < 3) {
                                  AppSnackbar().show(
                                    title: 'Error',
                                    message:
                                        'Full name must be at least 3 characters.',
                                    position: SnackPosition.BOTTOM,
                                    type: SnackType.error,
                                  );
                                  return;
                                }

                                // Phone Validation
                                if (phone.isNotEmpty) {
                                  int digitCount = phone
                                      .replaceAll(RegExp(r'\D'), '')
                                      .length;
                                  if (digitCount < 10) {
                                    AppSnackbar().show(
                                      title: 'Error',
                                      message:
                                          'Please enter a valid phone number (at least 10 digits).',
                                      position: SnackPosition.BOTTOM,
                                      type: SnackType.error,
                                    );
                                    return;
                                  }
                                }

                                // Holiday Allowance Validation
                                if (holidayText.isEmpty) {
                                  AppSnackbar().show(
                                    title: 'Error',
                                    message: 'Holiday allowance is required.',
                                    position: SnackPosition.BOTTOM,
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
                                    position: SnackPosition.BOTTOM,
                                    type: SnackType.error,
                                  );
                                  return;
                                }

                                controller.editEmployee(
                                  employee,
                                  fullName: name,
                                  phoneNumber: phone == '+44' ? '' : phone,
                                  customerAccess:
                                      controller.canViewCustomers.value,
                                  assignable: controller.canBeAssigned.value,
                                  holidayAllowance: holiday,
                                  role: employee
                                      .role, // role is unchanged via edit
                                );
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4F46E5), // Indigo
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          elevation: 0,
                        ),
                        child: controller.isLoading.value
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                'Save Changes',
                                style: outfitMedium(
                                  fontSize: 14,
                                  color: Colors.white,
                                ),
                              ),
                      ),
                    ),
                  ),
                ],
              ),

              // Keyboard spacing
              SizedBox(height: 50),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Helpers ────────────────────────────────────────────────────────────────

  Widget _label(
    String text, {
    bool isRequired = false,
    required ThemeConfig theme,
  }) {
    return RichText(
      text: TextSpan(
        text: text,
        style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
        children: [
          if (isRequired)
            TextSpan(
              text: ' *',
              style: outfitMedium(fontSize: 14, color: errorRed),
            ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController ctrl,
    String hint,
    ThemeConfig theme, {
    TextInputType keyboardType = TextInputType.text,
    int? maxLength,
    List<TextInputFormatter>? inputFormatters,
    bool readOnly = false,
  }) {
    return TextField(
      controller: ctrl,
      keyboardType: keyboardType,
      maxLength: maxLength,
      inputFormatters: inputFormatters,
      readOnly: readOnly,
      decoration: InputDecoration(
        counterText: '', // Hide the character counter below the field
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
          borderSide: const BorderSide(
            color: Color.fromARGB(255, 180, 192, 218),
          ),
        ),
      ),
      style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
    );
  }
}
