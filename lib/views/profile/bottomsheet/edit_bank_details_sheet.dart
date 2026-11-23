import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/profile/editprofilecontroller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../../configure/color.dart';
import '../../../configure/frontfamily.dart';

class EditBankDetailsSheet extends GetView<EditProfileController> {
  const EditBankDetailsSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: 20),
      child: Stack(
        children: [
          SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Edit Bank Details",
                      style: outfitBold(
                        fontSize: 18,
                        color: theme.MprimaryText,
                      ),
                    ),
                    GestureDetector(
                      onTap: () => Get.back(),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: theme.MprimaryText,
                          shape: BoxShape.circle,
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
                _buildLabel(context, "Account Name"),
                const SizedBox(height: 8),
                _buildTextField(
                  context,
                  controller.accountNameController,
                  "Enter account holder name",
                ),
                const SizedBox(height: 16),
                _buildLabel(context, "Bank Name"),
                const SizedBox(height: 8),
                _buildTextField(
                  context,
                  controller.bankNameController,
                  "Enter bank name",
                ),
                const SizedBox(height: 16),
                _buildLabel(context, "Account Number"),
                const SizedBox(height: 8),
                _buildTextField(
                  context,
                  controller.accountNumberController,
                  "Enter account number",
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(10),
                  ],
                ),
                const SizedBox(height: 16),
                _buildLabel(context, "Sort Code"),
                const SizedBox(height: 8),
                _buildTextField(
                  context,
                  controller.sortCodeController,
                  "XX-XX-XX",
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9-]')),
                    SortCodeFormatter(),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: Obx(
                    () => ElevatedButton(
                      onPressed: controller.isLoading.value
                          ? null
                          : () => controller.updateBankDetails(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                        disabledBackgroundColor: colorPrimary.withOpacity(0.5),
                      ),
                      child: controller.isLoading.value
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                color: white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              "Save Changes",
                              style: outfitMedium(fontSize: 16, color: white),
                            ),
                    ),
                  ),
                ),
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
                SizedBox(height: MediaQuery.of(context).padding.bottom + 50),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(BuildContext context, String text) {
    return Text(
      text,
      style: outfitRegular(
        fontSize: 14,
        color: ThemeConfig(context).MprimaryText,
      ),
    );
  }

  Widget _buildTextField(
    BuildContext context,
    TextEditingController controller,
    String hint, {
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
  }) {
    final theme = ThemeConfig(context);
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(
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
          borderSide: const BorderSide(color: primary),
        ),
      ),
      style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
    );
  }
}

class SortCodeFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    String newText = newValue.text.replaceAll('-', '');

    if (newText.length > 6) {
      newText = newText.substring(0, 6);
    }

    String formattedText = '';
    for (int i = 0; i < newText.length; i++) {
      formattedText += newText[i];
      if ((i == 1 || i == 3) && i != newText.length - 1) {
        formattedText += '-';
      }
    }

    return TextEditingValue(
      text: formattedText,
      selection: TextSelection.collapsed(offset: formattedText.length),
    );
  }
}
