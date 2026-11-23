import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/configure/widget/AppSwitch.dart';
import 'package:day_done/model/certificate_model.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ApplianceDetailSheet extends StatelessWidget {
  final ApplianceDetail appliance;
  final int index;

  const ApplianceDetailSheet({
    super.key,
    required this.appliance,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      height: Get.height * 0.9,
      decoration: BoxDecoration(
        color: theme.MprimaryBackground,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: Column(
        children: [
          _buildHeader(context),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildToggleRow(
                    'Appliance Safe to Use',
                    appliance.isSafeToUse,
                    context,
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          label: 'Location',
                          hint: 'eg., Kitchen',
                          controller: TextEditingController(
                            text: appliance.location.value,
                          ),
                          onChanged: (v) => appliance.location.value = v,
                          isRequired: true,
                          context: context,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          children: [
                            Obx(
                              () => _buildDropdown(
                                label: 'Appliance Type',
                                hint: 'Select...',
                                value: appliance.applianceType.value.isEmpty
                                    ? null
                                    : appliance.applianceType.value,
                                items: [
                                  'Boiler',
                                  'Fire',
                                  'Cooker',
                                  'Water Heater',
                                  'Other',
                                ],
                                onChanged: (v) {
                                  if (v != null) {
                                    appliance.applianceType.value = v;
                                  }
                                },
                                isRequired: true,
                                context: context,
                              ),
                            ),
                            Obx(() {
                              if (appliance.applianceType.value == 'Other') {
                                return Padding(
                                  padding: const EdgeInsets.only(top: 12.0),
                                  child: _buildTextField(
                                    label: 'Specify Type',
                                    hint: 'Enter type',
                                    controller: TextEditingController(
                                      text: appliance.otherApplianceType.value,
                                    ),
                                    onChanged: (v) =>
                                        appliance.otherApplianceType.value = v,
                                    context: context,
                                  ),
                                );
                              }
                              return const SizedBox();
                            }),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildToggleRow(
                    'Is Appliance Flued?',
                    appliance.isApplianceFlued,
                    context,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          label: 'Make',
                          hint: 'Enter Make',
                          controller: TextEditingController(
                            text: appliance.make.value,
                          ),
                          onChanged: (v) => appliance.make.value = v,
                          isRequired: true,
                          context: context,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Obx(
                          () => _buildDropdown(
                            label: 'Model',
                            hint: 'Enter Model',
                            value: appliance.model.value,
                            items: ['Model A', 'Model B'],
                            onChanged: (v) => appliance.model.value = v!,
                            isRequired: true,
                            context: context,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildToggleRow(
                    'Flue Visual Inspection Satisfactory',
                    appliance.flueVisualInspection,
                    context,
                  ),
                  _buildToggleRow(
                    'Termination Satisfactory',
                    appliance.terminationSatisfactory,
                    context,
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Obx(
                          () => _buildDropdown(
                            label: 'Flue Type',
                            hint: 'Select',
                            value: appliance.flueType.value,
                            items: ['Type 1', 'Type 2'],
                            onChanged: (v) => appliance.flueType.value = v,
                            isRequired: true,
                            context: context,
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Obx(
                          () => _buildDropdown(
                            label: 'Flue Flow Test',
                            hint: 'Select',
                            value: appliance.flueFlowTest.value,
                            items: ['Pass', 'Fail'],
                            onChanged: (v) => appliance.flueFlowTest.value = v,
                            isRequired: true,
                            context: context,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  _buildToggleRow(
                    'Safety Devices Operating Correctly',
                    appliance.safetyDevicesCorrect,
                    context,
                  ),
                  const SizedBox(height: 16),
                  _buildToggleRow(
                    'Ventilation Satisfactory',
                    appliance.ventilationSatisfactory,
                    context,
                  ),
                  const SizedBox(height: 24),
                  _buildTextField(
                    label: 'Operating Pressure (mbars and/or kW/h)',
                    hint: '20mbar or 24kW',
                    controller: TextEditingController(
                      text: appliance.operatingPressure.value,
                    ),
                    onChanged: (v) => appliance.operatingPressure.value = v,
                    isRequired: true,
                    context: context,
                  ),
                  const SizedBox(height: 32),
                  _buildSectionHeader('Combustion Analysis', context),
                  const SizedBox(height: 16),
                  _buildCombustionSection(context),
                  const SizedBox(height: 32),
                  _buildSectionHeader('Defects & Remedial Actions', context),
                  const SizedBox(height: 16),
                  _buildDefectsSection(context),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
          _buildBottomButtons(context),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = ThemeConfig(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Appliance Detail #${index + 1}',
            style: outfitMedium(fontSize: 18, color: theme.MprimaryText),
          ),
          GestureDetector(
            onTap: () => Get.back(),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: theme.MprimaryText,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Icon(Icons.close, color: theme.McardBackground, size: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, BuildContext context) {
    final theme = ThemeConfig(context);
    return Text(
      title,
      style: outfitRegular(fontSize: 13, color: theme.MsecondaryText),
    );
  }

  Widget _buildToggleRow(String label, RxBool value, BuildContext context) {
    final theme = ThemeConfig(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildRequiredLabel(label, context),
        Obx(
          () => AppSwitch(
            value: value.value,
            onChanged: (v) => value.value = v,
            activeColor: white,
            activeTrackColor: theme.switchActiveTrack,
            inactiveThumbColor: white,
            inactiveTrackColor: theme.switchInactiveTrack,
          ),
        ),
      ],
    );
  }

  Widget _buildRequiredLabel(String text, BuildContext context) {
    final theme = ThemeConfig(context);

    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: text,
            style: outfitMedium(
              fontSize: 14,
              color: theme.MprimaryText.withOpacity(0.8),
            ),
          ),
          const TextSpan(
            text: ' *',
            style: TextStyle(color: errorRed),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
    required Function(String) onChanged,
    bool isRequired = false,
    required BuildContext context,
  }) {
    final theme = ThemeConfig(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        isRequired
            ? _buildRequiredLabel(label, context)
            : Text(
                label,
                style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
              ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          onChanged: onChanged,
          style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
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
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown({
    required String label,
    required String hint,
    required String? value,
    required List<String> items,
    required Function(String?) onChanged,
    bool isRequired = false,
    required BuildContext context,
  }) {
    final theme = ThemeConfig(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        isRequired
            ? _buildRequiredLabel(label, context)
            : Text(
                label,
                style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
              ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: theme.MstrokeColor),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              value: items.contains(value) ? value : null,
              hint: Text(
                hint,
                style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
              ),
              isExpanded: true,
              icon: Icon(Icons.expand_more, color: theme.MsecondaryText),
              items: items.map((e) {
                return DropdownMenuItem(
                  value: e,
                  child: Text(
                    e,
                    style: outfitRegular(
                      fontSize: 14,
                      color: theme.MprimaryText,
                    ),
                  ),
                );
              }).toList(),
              onChanged: onChanged,
              //   style: TextStyle(color: theme.MprimaryText),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCombustionSection(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.MstrokeColor.withOpacity(0.5)),
      ),
      child: Column(
        children: [
          _buildReadingRow(
            '1st Reading',
            appliance.co1,
            appliance.co2_1,
            appliance.ratio1,
            context,
          ),
          const SizedBox(height: 24),
          _buildReadingRow(
            '2nd Reading',
            appliance.co2,
            appliance.co2_2,
            appliance.ratio2,
            context,
          ),
          const SizedBox(height: 24),
          _buildReadingRow(
            '3rd Reading',
            appliance.co3,
            appliance.co2_3,
            appliance.ratio3,
            context,
          ),
        ],
      ),
    );
  }

  Widget _buildReadingRow(
    String title,
    RxString co,
    RxString co2,
    RxString ratio,
    BuildContext context,
  ) {
    final theme = ThemeConfig(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildSmallField('CO', 'ppm', co, context)),
            const SizedBox(width: 12),
            Expanded(child: _buildSmallField('CO₂', '%', co2, context)),
            const SizedBox(width: 12),
            Expanded(child: _buildSmallField('Ratio', 'QT-', ratio, context)),
          ],
        ),
      ],
    );
  }

  Widget _buildSmallField(
    String label,
    String suffix,
    RxString value,
    BuildContext context,
  ) {
    final theme = ThemeConfig(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: outfitMedium(fontSize: 12, color: theme.MprimaryText),
        ),
        const SizedBox(height: 8),
        TextField(
          onChanged: (v) => value.value = v,
          textAlign: TextAlign.center,
          style: outfitRegular(fontSize: 13, color: theme.MprimaryText),
          decoration: InputDecoration(
            hintText: suffix,
            hintStyle: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
            contentPadding: const EdgeInsets.symmetric(vertical: 10),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: theme.MstrokeColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(color: theme.MstrokeColor),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDefectsSection(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: theme.MstrokeColor.withOpacity(0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Defects Identified',
            style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
          ),
          const SizedBox(height: 8),
          TextField(
            maxLines: 3,
            onChanged: (v) => appliance.defectsIdentified.value = v,
            style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
            decoration: InputDecoration(
              hintText: 'Describe any defects found',
              hintStyle: outfitRegular(
                fontSize: 14,
                color: theme.MsecondaryText,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: theme.MstrokeColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: theme.MstrokeColor),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Action Taken',
            style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
          ),
          const SizedBox(height: 8),
          TextField(
            maxLines: 3,
            onChanged: (v) => appliance.actionTaken.value = v,
            style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
            decoration: InputDecoration(
              hintText: 'Remedial action taken',
              hintStyle: outfitRegular(
                fontSize: 14,
                color: theme.MsecondaryText,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: theme.MstrokeColor),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: theme.MstrokeColor),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Warning Notice Issued',
                style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
              ),
              Obx(
                () => AppSwitch(
                  value: appliance.warningNoticeIssued.value,
                  onChanged: (v) => appliance.warningNoticeIssued.value = v,
                  activeColor: white,
                  activeTrackColor: theme.switchActiveTrack,
                  inactiveThumbColor: white,
                  inactiveTrackColor: theme.switchInactiveTrack,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButtons(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                // Validation
                if (appliance.applianceType.value.isEmpty) {
                  AppSnackbar().show(
                    title: 'Validation Error',
                    message: 'Please select an appliance type',
                    type: SnackType.error,
                  );
                  return;
                }

                if (appliance.location.value.trim().isEmpty) {
                  AppSnackbar().show(
                    title: 'Validation Error',
                    message: 'Please enter appliance location',
                    type: SnackType.error,
                  );
                  return;
                }

                // If appliance is unsafe, defects and actions are required
                if (!appliance.isSafeToUse.value) {
                  if (appliance.defectsIdentified.value.trim().isEmpty) {
                    AppSnackbar().show(
                      title: 'Validation Error',
                      message:
                          'Defects must be identified for unsafe appliances',
                      type: SnackType.error,
                    );
                    return;
                  }
                  if (appliance.actionTaken.value.trim().isEmpty) {
                    AppSnackbar().show(
                      title: 'Validation Error',
                      message:
                          'Remedial action must be specified for unsafe appliances',
                      type: SnackType.error,
                    );
                    return;
                  }
                }

                Get.back();
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: Text(
                'Save Changes',
                style: outfitMedium(fontSize: 16, color: white),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: TextButton(
              onPressed: () => Get.back(),
              style: TextButton.styleFrom(
                backgroundColor: theme.isDarkMode
                    ? darkSecondaryBackground
                    : accent4,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Cancel',
                style: outfitMedium(fontSize: 16, color: primary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
