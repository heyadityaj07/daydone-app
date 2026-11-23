import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/configure/widget/AppSwitch.dart';
import 'package:day_done/controller/profile/editprofilecontroller.dart';
import 'package:day_done/widget/certificate_guard.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CertificateSettingsScreen extends GetView<EditProfileController> {
  const CertificateSettingsScreen({super.key});

  BoxDecoration _cardDecoration({required ThemeConfig theme}) {
    return BoxDecoration(
      color: theme.cardBg,
      borderRadius: BorderRadius.circular(16),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withOpacity(theme.isDarkMode ? 0.2 : 0.05),
          blurRadius: 10,
          offset: const Offset(0, 4),
        ),
      ],
      border: Border.all(color: theme.dividerColor),
    );
  }

  Widget _buildLabel(BuildContext context, String text, ThemeConfig theme) {
    return Text(
      text,
      style: outfitMedium(fontSize: 14, color: theme.titleColor),
    );
  }

  Widget _buildTextField(
    BuildContext context,
    TextEditingController textController,
    String hint,
    ThemeConfig theme, {
    TextInputType? keyboardType,
    int? maxLines = 1,
    int? maxLength,
    bool isUppercase = false,
  }) {
    return TextField(
      controller: textController,
      keyboardType: keyboardType,
      maxLines: maxLines,
      maxLength: maxLength,
      style: outfitRegular(fontSize: 14, color: theme.titleColor),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: outfitRegular(fontSize: 14, color: theme.bodyColor),
        filled: true,
        fillColor: theme.isDarkMode ? Colors.black12 : Colors.grey.shade50,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 12,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: theme.dividerColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: theme.dividerColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: theme.activeColor),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    if (!Get.isRegistered<EditProfileController>()) {
      Get.put(EditProfileController());
    }
    controller.fetchCertificateSettings();

    return CertificateGuard(
      child: Scaffold(
        backgroundColor: theme.currentBgColor,
        appBar: AppBar(
          backgroundColor: theme.currentBgColor,
          elevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back, color: theme.titleColor),
            onPressed: () => Get.back(),
          ),
          title: Text(
            'Certificate Settings',
            style: outfitMedium(fontSize: 20, color: theme.titleColor),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Action Bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "CERTIFICATE PREFERENCES",
                      style: outfitRegular(
                        fontSize: 12,
                        color: theme.bodyColor.withOpacity(0.7),
                      ),
                    ),
                    Obx(
                      () => ElevatedButton.icon(
                        onPressed: controller.isLoading.value
                            ? null
                            : () => controller.saveCertificateSettings(),
                        icon: controller.isLoading.value
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(
                                Icons.save,
                                size: 16,
                                color: Colors.white,
                              ),
                        label: Text(
                          "Save Settings",
                          style: outfitMedium(
                            fontSize: 12,
                            color: Colors.white,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: theme.activeColor,
                          minimumSize: const Size(120, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Certificate Numbering Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: _cardDecoration(theme: theme),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Certificate Numbering",
                        style: outfitMedium(
                          fontSize: 16,
                          color: theme.titleColor,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildLabel(context, "Business Code *", theme),
                      const SizedBox(height: 8),
                      _buildTextField(
                        context,
                        controller.certBusinessCodeController,
                        "e.g., DD or 123",
                        theme,
                        maxLength: 10,
                        isUppercase: false,
                      ),
                      const SizedBox(height: 4),
                      Obx(
                        () => Text(
                          "Used in certificate numbers: ${controller.certBusinessCode.value.isEmpty ? 'DD' : controller.certBusinessCode.value}-CP12-2025-00001",
                          style: outfitRegular(
                            fontSize: 12,
                            color: theme.bodyColor,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildLabel(context, "Gas Safe Register Number *", theme),
                      const SizedBox(height: 8),
                      _buildTextField(
                        context,
                        controller.certGasSafeNumberController,
                        "e.g., 123456 or G-123456",
                        theme,
                        keyboardType: TextInputType.text,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Your Gas Safe registration number (appears on certificates)",
                        style: outfitRegular(
                          fontSize: 12,
                          color: theme.bodyColor,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Engineers Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: _cardDecoration(theme: theme),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Engineers",
                            style: outfitMedium(
                              fontSize: 16,
                              color: theme.titleColor,
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: () => controller.showEngineerForm.value =
                                !controller.showEngineerForm.value,
                            icon: const Icon(
                              Icons.add,
                              size: 16,
                              color: Colors.white,
                            ),
                            label: Text(
                              "Add Engineer",
                              style: outfitMedium(
                                fontSize: 12,
                                color: Colors.white,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.activeColor,
                              minimumSize: const Size(110, 32),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Obx(() {
                        if (controller.showEngineerForm.value) {
                          return Container(
                            margin: const EdgeInsets.only(top: 16, bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: theme.isDarkMode
                                  ? Colors.black12
                                  : Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: theme.dividerColor),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildTextField(
                                  context,
                                  controller.newEngineerNameController,
                                  "Engineer Name",
                                  theme,
                                ),
                                const SizedBox(height: 8),
                                _buildTextField(
                                  context,
                                  controller.newEngineerRegNumberController,
                                  "Registration Number",
                                  theme,
                                ),
                                const SizedBox(height: 8),
                                _buildTextField(
                                  context,
                                  controller.newEngineerEmailController,
                                  "Email",
                                  theme,
                                  keyboardType: TextInputType.emailAddress,
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    ElevatedButton(
                                      onPressed: () => controller.addEngineer(),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: theme.activeColor,
                                        minimumSize: const Size(80, 36),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        "Add",
                                        style: outfitMedium(
                                          fontSize: 14,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    TextButton(
                                      onPressed: () =>
                                          controller.showEngineerForm.value =
                                              false,
                                      style: TextButton.styleFrom(
                                        backgroundColor: theme.isDarkMode
                                            ? Colors.grey.shade800
                                            : Colors.grey.shade200,
                                        minimumSize: const Size(80, 36),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        "Cancel",
                                        style: outfitMedium(
                                          fontSize: 14,
                                          color: theme.isDarkMode
                                              ? Colors.white
                                              : Colors.black87,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        }
                        return const SizedBox(height: 16);
                      }),
                      Obx(() {
                        if (controller.certEngineers.isEmpty) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            child: Center(
                              child: Text(
                                "No engineers added yet. Click \"Add Engineer\" to create one.",
                                style: outfitRegular(
                                  fontSize: 12,
                                  color: theme.bodyColor,
                                ),
                              ),
                            ),
                          );
                        }
                        return ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: controller.certEngineers.length,
                          itemBuilder: (context, index) {
                            final e = controller.certEngineers[index];
                            return Container(
                              margin: const EdgeInsets.only(bottom: 8),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: theme.isDarkMode
                                    ? Colors.black12
                                    : Colors.grey.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: theme.dividerColor),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${e['name']}',
                                          style: outfitMedium(
                                            fontSize: 14,
                                            color: theme.titleColor,
                                          ),
                                        ),
                                        Text(
                                          'Reg: ${e['regNumber']} • ${e['email']}',
                                          style: outfitRegular(
                                            fontSize: 12,
                                            color: theme.bodyColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () =>
                                        controller.removeEngineer(e['id']),
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.red,
                                      size: 20,
                                    ),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Default Appliance Types Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: _cardDecoration(theme: theme),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            "Default Appliance Types",
                            style: outfitMedium(
                              fontSize: 16,
                              color: theme.titleColor,
                            ),
                          ),
                          ElevatedButton.icon(
                            onPressed: () =>
                                controller.showApplianceForm.value =
                                    !controller.showApplianceForm.value,
                            icon: const Icon(
                              Icons.add,
                              size: 16,
                              color: Colors.white,
                            ),
                            label: Text(
                              "Add Type",
                              style: outfitMedium(
                                fontSize: 12,
                                color: Colors.white,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: theme.activeColor,
                              minimumSize: const Size(100, 32),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ],
                      ),
                      Obx(() {
                        if (controller.showApplianceForm.value) {
                          return Container(
                            margin: const EdgeInsets.only(top: 16, bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: theme.isDarkMode
                                  ? Colors.black12
                                  : Colors.grey.shade50,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: theme.dividerColor),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildTextField(
                                  context,
                                  controller.newApplianceTypeController,
                                  "Appliance Type",
                                  theme,
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: theme.dividerColor,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value:
                                          controller.newApplianceCategory.value,
                                      isExpanded: true,
                                      dropdownColor: theme.cardBg,
                                      style: outfitRegular(
                                        fontSize: 14,
                                        color: theme.titleColor,
                                      ),
                                      items: const [
                                        DropdownMenuItem(
                                          value: 'gas',
                                          child: Text("Gas"),
                                        ),
                                        DropdownMenuItem(
                                          value: 'electrical',
                                          child: Text("Electrical"),
                                        ),
                                      ],
                                      onChanged: (val) {
                                        if (val != null) {
                                          controller
                                                  .newApplianceCategory
                                                  .value =
                                              val;
                                        }
                                      },
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    ElevatedButton(
                                      onPressed: () =>
                                          controller.addAppliance(),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: theme.activeColor,
                                        minimumSize: const Size(80, 36),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        "Add",
                                        style: outfitMedium(
                                          fontSize: 14,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    TextButton(
                                      onPressed: () =>
                                          controller.showApplianceForm.value =
                                              false,
                                      style: TextButton.styleFrom(
                                        backgroundColor: theme.isDarkMode
                                            ? Colors.grey.shade800
                                            : Colors.grey.shade200,
                                        minimumSize: const Size(80, 36),
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                      ),
                                      child: Text(
                                        "Cancel",
                                        style: outfitMedium(
                                          fontSize: 14,
                                          color: theme.isDarkMode
                                              ? Colors.white
                                              : Colors.black87,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        }
                        return const SizedBox(height: 16);
                      }),
                      Obx(() {
                        if (controller.certApplianceTypes.isEmpty) {
                          return const SizedBox.shrink();
                        }
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 2,
                                childAspectRatio: 3.5,
                                crossAxisSpacing: 8,
                                mainAxisSpacing: 8,
                              ),
                          itemCount: controller.certApplianceTypes.length,
                          itemBuilder: (context, index) {
                            final a = controller.certApplianceTypes[index];
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                              ),
                              decoration: BoxDecoration(
                                color: theme.isDarkMode
                                    ? Colors.black12
                                    : Colors.grey.shade50,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: theme.dividerColor),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: RichText(
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      text: TextSpan(
                                        children: [
                                          TextSpan(
                                            text: '${a['type']} ',
                                            style: outfitMedium(
                                              fontSize: 14,
                                              color: theme.titleColor,
                                            ),
                                          ),
                                          TextSpan(
                                            text: '(${a['category']})',
                                            style: outfitRegular(
                                              fontSize: 10,
                                              color: theme.bodyColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () =>
                                        controller.removeAppliance(a['id']),
                                    icon: const Icon(
                                      Icons.delete_outline,
                                      color: Colors.red,
                                      size: 16,
                                    ),
                                    padding: EdgeInsets.zero,
                                    constraints: const BoxConstraints(),
                                  ),
                                ],
                              ),
                            );
                          },
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Email Settings Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: _cardDecoration(theme: theme),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Email Settings",
                        style: outfitMedium(
                          fontSize: 16,
                          color: theme.titleColor,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Colors.blue.withOpacity(0.3),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.info_outline,
                              color: Colors.blue,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                "Available placeholders:\n{customerName}, {certificateType}, {certificateNumber}, {inspectionDate}, {engineerName}, {companyName}",
                                style: outfitRegular(
                                  fontSize: 12,
                                  color: theme.isDarkMode
                                      ? Colors.blue.shade200
                                      : Colors.blue.shade800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _buildLabel(context, "Email Subject", theme),
                      const SizedBox(height: 8),
                      _buildTextField(
                        context,
                        controller.certEmailSubjectController,
                        "Subject",
                        theme,
                      ),
                      const SizedBox(height: 16),
                      _buildLabel(context, "Email Body", theme),
                      const SizedBox(height: 8),
                      _buildTextField(
                        context,
                        controller.certEmailBodyController,
                        "Body",
                        theme,
                        maxLines: 8,
                      ),
                      const SizedBox(height: 16),
                      Obx(
                        () => Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                "CC business owner on all certificate emails",
                                style: outfitMedium(
                                  fontSize: 14,
                                  color: theme.titleColor,
                                ),
                              ),
                            ),
                            AppSwitch(
                              value: controller.certEmailCcOwner.value,
                              onChanged: (v) =>
                                  controller.certEmailCcOwner.value = v,
                              activeColor: Colors.white,
                              activeTrackColor: theme.switchActiveTrack,
                              inactiveThumbColor: Colors.white,
                              inactiveTrackColor: theme.switchInactiveTrack,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Obx(
                        () => Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                "Automatically send certificate to customer on completion",
                                style: outfitMedium(
                                  fontSize: 14,
                                  color: theme.titleColor,
                                ),
                              ),
                            ),
                            AppSwitch(
                              value: controller
                                  .certEmailAutoSendOnCompletion
                                  .value,
                              onChanged: (v) =>
                                  controller
                                          .certEmailAutoSendOnCompletion
                                          .value =
                                      v,
                              activeColor: Colors.white,
                              activeTrackColor: theme.switchActiveTrack,
                              inactiveThumbColor: Colors.white,
                              inactiveTrackColor: theme.switchInactiveTrack,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
