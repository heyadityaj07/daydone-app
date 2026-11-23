import 'package:cached_network_image/cached_network_image.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/profile/editprofilecontroller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

import '../../../configure/color.dart';
import '../../../configure/frontfamily.dart';

class EditBusinessProfileSheet extends GetView<EditProfileController> {
  const EditBusinessProfileSheet({super.key});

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
                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Edit Business Profile",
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

                // Logo Upload
                Text(
                  "Business Logo",
                  style: outfitRegular(
                    fontSize: 12,
                    color: theme.MsecondaryText,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Stack(
                      children: [
                        Obx(
                          () => Container(
                            height: 60,
                            width: 60,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: theme.MsecondaryBackground,
                              border: Border.all(color: theme.MstrokeColor),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: controller.selectedImage.value != null
                                ? Image.file(
                                    controller.selectedImage.value!,
                                    fit: BoxFit.cover,
                                  )
                                : controller.logoUrl.value.isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: controller.logoUrl.value,
                                    fit: BoxFit.cover,
                                    placeholder: (context, url) => Center(
                                      child: SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: colorPrimary,
                                        ),
                                      ),
                                    ),
                                    errorWidget: (context, url, error) => Icon(
                                      Icons.add_a_photo_outlined,
                                      color: theme.isDarkMode
                                          ? Colors.white54
                                          : Colors.grey,
                                      size: 24,
                                    ),
                                  )
                                : Icon(
                                    Icons.add_a_photo_outlined,
                                    color: theme.isDarkMode
                                        ? Colors.white54
                                        : Colors.grey,
                                    size: 24,
                                  ),
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: () => _showImageSourceSheet(context),
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: colorPrimary,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.camera_alt,
                                size: 12,
                                color: white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Upload your business logo",
                          style: outfitRegular(
                            fontSize: 14,
                            color: theme.MsecondaryText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "JPG, PNG up to 5MB",
                          style: outfitRegular(
                            fontSize: 12,
                            color: theme.MsecondaryText.withOpacity(0.6),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Business Name
                _buildLabel(context, "Business Name", isRequired: true),
                const SizedBox(height: 8),
                _buildTextField(
                  context,
                  controller.nameController,
                  "Enter business name",
                ),
                const SizedBox(height: 16),

                // Business Phone
                _buildLabel(context, "Business Phone", isRequired: true),
                const SizedBox(height: 8),
                _buildTextField(
                  context,
                  controller.phoneController,
                  "Enter business phone",
                  keyboardType: TextInputType.phone,
                ),
                const SizedBox(height: 16),

                // Business Address
                _buildLabel(context, "Business Address", isRequired: true),
                const SizedBox(height: 8),
                _buildTextField(
                  context,
                  controller.addressController,
                  "Enter business address",
                  maxLines: 3,
                ),
                const SizedBox(height: 24),
                // Save Changes Button
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: Obx(
                    () => ElevatedButton(
                      onPressed: controller.isProfileSaving.value
                          ? null
                          : () async {
                              await controller.updateProfile();
                              // await controller.updateReminderSettings();
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: colorPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 0,
                        disabledBackgroundColor: colorPrimary.withOpacity(0.5),
                      ),
                      child: controller.isProfileSaving.value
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

                // Cancel Button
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
                SizedBox(height: 50),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showImageSourceSheet(BuildContext context) {
    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: ThemeConfig(context).McardBackground,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text("Gallery"),
              onTap: () {
                Get.back();
                controller.pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text("Camera"),
              onTap: () {
                Get.back();
                controller.pickImage(ImageSource.camera);
              },
            ),
            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(
    BuildContext context,
    String text, {
    required bool isRequired,
  }) {
    final theme = ThemeConfig(context);
    return RichText(
      text: TextSpan(
        text: text,
        style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
        children: [
          if (isRequired)
            TextSpan(
              text: " *",
              style: outfitRegular(fontSize: 14, color: errorRed),
            ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    BuildContext context,
    TextEditingController controller,
    String hint, {
    int maxLines = 1,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
  }) {
    final theme = ThemeConfig(context);
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      onChanged: (value) {
        controller.text = value;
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
      ),
      style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
    );
  }
}
