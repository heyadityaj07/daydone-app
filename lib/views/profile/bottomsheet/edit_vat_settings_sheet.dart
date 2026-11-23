import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/profile/editprofilecontroller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../configure/color.dart';
import '../../../configure/frontfamily.dart';
import '../../../configure/widget/AppSwitch.dart';

class EditVatSettingsSheet extends StatefulWidget {
  const EditVatSettingsSheet({super.key});

  @override
  _EditVatSettingsSheetState createState() => _EditVatSettingsSheetState();
}

class _EditVatSettingsSheetState extends State<EditVatSettingsSheet> {
  final EditProfileController controller = Get.find<EditProfileController>();
  late bool isVatRegistered;

  @override
  void initState() {
    super.initState();
    isVatRegistered = controller.isVatRegistered.value;
  }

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
                      "Edit VAT Settings",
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "VAT Registered",
                      style: outfitMedium(
                        fontSize: 14,
                        color: theme.MprimaryText,
                      ),
                    ),
                    AppSwitch(
                      value: isVatRegistered,
                      onChanged: (v) => setState(() => isVatRegistered = v),
                      activeColor: Colors.white,
                      activeTrackColor: theme.switchActiveTrack,
                      inactiveThumbColor: Colors.white,
                      inactiveTrackColor: theme.switchInactiveTrack,
                    ),
                  ],
                ),
                if (isVatRegistered) ...[
                  const SizedBox(height: 16),
                  _buildLabel(context, "VAT Number"),
                  const SizedBox(height: 8),
                  _buildTextField(
                    context,
                    controller.vatNumberController,
                    "e.g. GB123456789 (9 or 12 digits)",
                    keyboardType: TextInputType.text,
                    isUppercase: true,
                    maxLength: 14,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Format: GB followed by 9 or 12 digits",
                    style: outfitRegular(
                      fontSize: 12,
                      color: theme.MsecondaryText,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildLabel(context, "Default VAT Rate (%)"),
                  const SizedBox(height: 8),
                  _buildTextField(
                    context,
                    controller.defaultVatRateController,
                    "e.g. 20.0",
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: Obx(
                    () => ElevatedButton(
                      onPressed: controller.isLoading.value
                          ? null
                          : () => controller.updateVatSettings(isVatRegistered),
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
    TextEditingController textController,
    String hint, {
    TextInputType? keyboardType,
    bool isUppercase = false,
    int? maxLength,
  }) {
    final theme = ThemeConfig(context);
    return TextField(
      controller: textController,
      keyboardType: keyboardType,
      maxLength: maxLength,
      textCapitalization: isUppercase
          ? TextCapitalization.characters
          : TextCapitalization.none,
      onChanged: (val) {
        if (isUppercase && val != val.toUpperCase()) {
          textController.text = val.toUpperCase();
          textController.selection = TextSelection.fromPosition(
            TextPosition(offset: textController.text.length),
          );
        }
      },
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
        counterText: "", // Hide the character counter for a cleaner look
      ),
      style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
    );
  }
}
