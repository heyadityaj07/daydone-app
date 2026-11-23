import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/configure/widget/AppSwitch.dart';
import 'package:day_done/controller/owner/customer/edit_customer_controller.dart';
import 'package:day_done/model/customer_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../configure/color.dart';
import '../../../configure/custom_snackbar.dart';
import '../../../configure/frontfamily.dart';
import '../../../configure/phone_formatter.dart';

class EditCustomerDialog extends GetView<EditCustomerController> {
  final Customer customer;
  final bool isnavigation;

  const EditCustomerDialog({
    super.key,
    required this.customer,
    required this.isnavigation,
  });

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
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header with Close Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Edit Customer Details',
                    style: outfitMedium(
                      fontSize: 18,
                      color: theme.MprimaryText,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => controller.cancel(),
                    child: Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: theme.MprimaryText,
                        borderRadius: BorderRadius.circular(5),
                      ),
                      child: Center(
                        child: Icon(
                          Icons.close,
                          size: 18,
                          color: theme.McardBackground,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              // Customer Status Toggle
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    spacing: 4,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Customer Status',
                        style: outfitRegular(
                          fontSize: 14,
                          color: theme.MprimaryText,
                        ),
                      ),

                      Obx(
                        () => Text(
                          controller.status.value,
                          style: outfitRegular(
                            fontSize: 12,
                            color: controller.status.value == 'Active'
                                ? successColor
                                : theme.MsecondaryText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Obx(
                    () => AppSwitch(
                      value: controller.status.value == 'Active',
                      onChanged: (_) => controller.toggleStatus(),
                      activeColor: white,
                      activeTrackColor: theme.switchActiveTrack,
                      inactiveThumbColor: white,
                      inactiveTrackColor: theme.switchInactiveTrack,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // VAT Exempt Toggle
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    spacing: 4,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'VAT Exempt',
                        style: outfitMedium(
                          fontSize: 12,
                          color: theme.MprimaryText,
                        ),
                      ),

                      Obx(
                        () => Text(
                          controller.isVATExempt.value == true ? "Yes" : "No",
                          style: outfitRegular(
                            fontSize: 12,
                            color: controller.isVATExempt.value == true
                                ? colorPrimary
                                : theme.MsecondaryText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Obx(
                    () => AppSwitch(
                      value: controller.isVATExempt.value,
                      onChanged: (_) => controller.toggleVATExempt(),
                      activeColor: white,
                      activeTrackColor: theme.switchActiveTrack,
                      inactiveThumbColor: white,
                      inactiveTrackColor: theme.switchInactiveTrack,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Name
              _buildLabel('Name', context),
              const SizedBox(height: 8),
              _buildTextField(
                controller: controller.nameController,
                hint: 'Enter full name',
                context: context,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(
                    RegExp(r'[a-zA-Z\s]'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Email Address
              _buildLabel('Email Address', context, isRequired: false),
              const SizedBox(height: 8),
              _buildTextField(
                controller: controller.emailController,
                hint: 'Enter email address',
                context: context,
              ),
              const SizedBox(height: 16),
              // Phone Number
              _buildLabel('Phone Number', context, isRequired: false),
              const SizedBox(height: 8),
              _buildTextField(
                controller: controller.phoneController,
                hint: 'Enter phone number (+44)',
                context: context,
                keyboardType: TextInputType.phone,
                inputFormatters: [
                  SignupPhoneFormatter(),
                  LengthLimitingTextInputFormatter(13),
                ],
              ),
              const SizedBox(height: 16),
              // Address
              _buildLabel('Address', context),
              const SizedBox(height: 8),
              _buildTextField(
                controller: controller.addressController,
                hint: 'Enter address',
                context: context,
              ),
              const SizedBox(height: 16),
              // Notes
              Text(
                'Notes (Optional)',
                style: outfitMedium(fontSize: 12, color: theme.MprimaryText),
              ),
              const SizedBox(height: 8),
              _buildTextField(
                controller: controller.notesController,
                hint: 'Additional customer information',
                maxLines: 3,
                context: context,
              ),
              const SizedBox(height: 24),

              // Properties Management Section
              const Divider(),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(Icons.home_outlined, color: colorPrimary, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'Properties / Site Addresses',
                        style: outfitMedium(
                          fontSize: 16,
                          color: theme.MprimaryText,
                        ),
                      ),
                    ],
                  ),
                  Obx(
                    () =>
                        !controller.isAddingProperty.value &&
                            controller.editingPropertyId.value.isEmpty
                        ? TextButton.icon(
                            onPressed: () => controller.startAddingProperty(),
                            icon: const Icon(Icons.add, size: 18),
                            label: const Text('Add Property'),
                            style: TextButton.styleFrom(
                              foregroundColor: colorPrimary,
                            ),
                          )
                        : const SizedBox(),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Obx(() {
                if (controller.isAddingProperty.value ||
                    controller.editingPropertyId.value.isNotEmpty) {
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: theme.isDarkMode
                          ? theme.McardBackground
                          : accent4.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: theme.MstrokeColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Property Address',
                          style: outfitMedium(
                            fontSize: 12,
                            color: theme.MsecondaryText,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _buildTextField(
                          controller: controller.propertyAddressController,
                          hint: 'Enter property address',
                          context: context,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Property Notes (Optional)',
                          style: outfitMedium(
                            fontSize: 12,
                            color: theme.MsecondaryText,
                          ),
                        ),
                        const SizedBox(height: 8),
                        _buildTextField(
                          controller: controller.propertyNotesController,
                          hint: 'e.g. Gate codes, parking info...',
                          context: context,
                          maxLines: 2,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () =>
                                    controller.cancelPropertyEdit(),
                                child: Text(
                                  'Cancel',
                                  style: outfitMedium(
                                    fontSize: 14,
                                    color: theme.MprimaryText,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: ElevatedButton(
                                onPressed: () {
                                  if (controller.propertyAddressController.text
                                      .trim()
                                      .isEmpty) {
                                    AppSnackbar().show(
                                      title: 'Error',
                                      message: 'Property address is required',
                                      type: SnackType.error,
                                    );
                                    return;
                                  }
                                  if (controller.propertyAddressController.text
                                          .trim()
                                          .length <
                                      1) {
                                    AppSnackbar().show(
                                      title: 'Error',
                                      message:
                                          'Property address must be at least 1 character',
                                      type: SnackType.error,
                                    );
                                    return;
                                  }
                                  controller.saveProperty();
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: colorPrimary,
                                ),
                                child: Text(
                                  controller.editingPropertyId.value.isNotEmpty
                                      ? 'Update'
                                      : 'Add Property',
                                  style: outfitMedium(
                                    fontSize: 14,
                                    color: white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }
                return const SizedBox();
              }),

              const SizedBox(height: 12),
              Obx(
                () => Column(
                  children: controller.properties.map((prop) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.McardBackground,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.MstrokeColor),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  prop.address,
                                  style: outfitMedium(
                                    fontSize: 14,
                                    color: theme.MprimaryText,
                                  ),
                                ),
                                if (prop.notes.isNotEmpty)
                                  Text(
                                    prop.notes,
                                    style: outfitRegular(
                                      fontSize: 12,
                                      color: theme.MsecondaryText,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () =>
                                controller.startEditingProperty(prop),
                            icon: const Icon(Icons.edit_outlined, size: 20),
                            color: theme.MsecondaryText,
                          ),
                          IconButton(
                            onPressed: () => controller.deleteProperty(prop.id),
                            icon: const Icon(Icons.delete_outline, size: 20),
                            color: errorRed,
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 24),
              // Save Changes Button (gradient, pill style)
              SizedBox(
                width: double.infinity,
                height: 48,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [gradientStart, colorPrimary],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: black.withOpacity(0.06),
                        offset: const Offset(0, -9),
                        blurRadius: 20,
                        spreadRadius: 0,
                      ),
                      BoxShadow(
                        color: black.withOpacity(0.05),
                        offset: const Offset(0, -37),
                        blurRadius: 37,
                        spreadRadius: 0,
                      ),
                      BoxShadow(
                        color: colorPrimary.withOpacity(0.12),
                        offset: const Offset(0, 4),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: ElevatedButton(
                    onPressed: () {
                      if (controller.nameController.text.trim().isEmpty) {
                        AppSnackbar().show(
                          title: 'Error',
                          message: 'Name is required',
                          type: SnackType.error,
                        );
                        return;
                      }
                      if (controller.nameController.text.trim().length <
                          3) {
                        AppSnackbar().show(
                          title: 'Error',
                          message: 'Name must be at least 3 characters',
                          type: SnackType.error,
                        );
                        return;
                      }
                      if (controller.emailController.text.trim().isEmpty &&
                          (controller.phoneController.text.trim() == '+44' ||
                              controller.phoneController.text.trim().isEmpty)) {
                        AppSnackbar().show(
                          title: 'Error',
                          message: 'Please provide either an Email Address or Phone Number',
                          type: SnackType.error,
                        );
                        return;
                      }

                      if (controller.phoneController.text.trim() != '+44' &&
                          controller.phoneController.text.trim().isNotEmpty &&
                          controller.phoneController.text.trim().length != 13) {
                        AppSnackbar().show(
                          title: 'Error',
                          message: 'Phone number must be +44 followed by 10 digits',
                          type: SnackType.error,
                        );
                        return;
                      }
                      if (controller.addressController.text.trim().isEmpty) {
                        AppSnackbar().show(
                          title: 'Error',
                          message: 'Address is required',
                          type: SnackType.error,
                        );
                        return;
                      }
                      if (controller.addressController.text.trim().length < 1) {
                        AppSnackbar().show(
                          title: 'Error',
                          message: 'Address must be at least 1 character',
                          type: SnackType.error,
                        );
                        return;
                      }
                      controller.updateCustomer(isnavigation);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      'Save Changes',
                      style: outfitMedium(fontSize: 16, color: white),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              // Cancel Button (rounded, light background)
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: () => controller.cancel(),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: theme.isDarkMode
                        ? darkSecondaryBackground
                        : accent4,
                    side: BorderSide(
                      color: theme.isDarkMode
                          ? darkSecondaryBackground
                          : accent4,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    'Cancel',
                    style: outfitMedium(fontSize: 16, color: colorPrimary),
                  ),
                ),
              ),
              SizedBox(height: 60),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String label, BuildContext context, {bool isRequired = true}) {
    final theme = ThemeConfig(context);
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: label,
            style: outfitRegular(fontSize: 12, color: theme.MprimaryText),
          ),
          if (isRequired)
            TextSpan(
              text: ' *',
              style: outfitRegular(fontSize: 12, color: errorRed),
            ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
    required BuildContext context,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
  }) {
    final theme = ThemeConfig(context);
    return TextField(
      controller: controller,
      onChanged: (value) {},
      maxLines: maxLines,
      minLines: maxLines == 1 ? 1 : (maxLines < 3 ? maxLines : 3),
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      style: outfitTextStyle(fontSize: 14, color: theme.MprimaryText),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: outfitTextStyle(fontSize: 14, color: theme.MsecondaryText),
        filled: true,
        fillColor: theme.McardBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: theme.MstrokeColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: theme.MstrokeColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: primary, width: 2),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
      ),
    );
  }
}
