import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/settings/certificate_controller.dart';
import 'package:day_done/routes/routes.dart';
import 'package:day_done/widget/certificate_guard.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CreateCertificateStep1Screen extends GetView<CertificateController> {
  const CreateCertificateStep1Screen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return CertificateGuard(
      child: Scaffold(
        backgroundColor: theme.MprimaryBackground,
        body: SafeArea(
          child: Obx(() {
            return Column(
              children: [
                _buildHeader(context),
                const SizedBox(height: 20),
                _buildStepper(context),
                const SizedBox(height: 24),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          controller.certificatesEnabled.value
                              ? 'Select Certificate Type'
                              : 'Waste Management',
                          style: outfitMedium(
                            fontSize: 18,
                            color: theme.MprimaryText,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          controller.certificatesEnabled.value
                              ? 'Choose the type of certificate you want to create'
                              : 'Create a waste transfer note for your job',
                          style: outfitRegular(
                            fontSize: 13,
                            color: theme.MsecondaryText,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildTypeList(context),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 10),
                _buildBottomButtons(context),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final theme = ThemeConfig(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Get.back(),
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.MstrokeColor),
                color: theme.McardBackground,
              ),
              child: Icon(
                Icons.arrow_back,
                color: theme.MprimaryText,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 20),
          Text(
            'Create New Certificate',
            style: outfitMedium(fontSize: 20, color: theme.MprimaryText),
          ),
        ],
      ),
    );
  }

  Widget _buildStepper(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40.0),
      child: Row(
        children: [
          _buildStepItem(1, 'Certificate Type', true, context),
          _buildStepDivider(true, context),
          _buildStepItem(2, 'Job & Customer', false, context),
          _buildStepDivider(false, context),
          _buildStepItem(3, 'Review', false, context),
        ],
      ),
    );
  }

  Widget _buildStepItem(
    int step,
    String label,
    bool isActive,
    BuildContext context,
  ) {
    final theme = ThemeConfig(context);
    return Column(
      children: [
        Container(
          height: 20,
          width: 20,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: isActive ? primary : theme.MstrokeColor,
              width: 1,
            ),
            color: isActive ? primary : theme.McardBackground,
          ),
          child: Center(
            child: isActive
                ? Text(
                    step.toString(),
                    style: outfitMedium(fontSize: 12, color: white),
                  )
                : Text(
                    step.toString(),
                    style: outfitMedium(
                      fontSize: 12,
                      color: theme.MsecondaryText,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Step $step',
          style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
        ),
        Text(
          label,
          style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
        ),
      ],
    );
  }

  Widget _buildStepDivider(bool isActive, BuildContext context) {
    final theme = ThemeConfig(context);
    return Expanded(
      child: Container(
        height: 2,
        margin: const EdgeInsets.only(bottom: 24),
        color: isActive ? Colors.green : theme.MstrokeColor.withOpacity(0.5),
      ),
    );
  }

  Widget _buildTypeList(BuildContext context) {
    final theme = ThemeConfig(context);
    return Obx(() {
      final types = controller.filteredCertificateTypes;
      return ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: types.length,
        separatorBuilder: (context, index) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final type = types[index];
          return Obx(() {
            final isSelected = controller.selectedTypeKey.value == type['key'];

            return GestureDetector(
              onTap: () => controller.selectType(type['key']!),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.McardBackground,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? primary : theme.MstrokeColor,
                    width: 1,
                  ),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: primary.withOpacity(0.05),
                            blurRadius: 10,
                            spreadRadius: 2,
                          ),
                        ]
                      : [],
                ),
                child: Row(
                  children: [
                    Container(
                      height: 40,
                      width: 40,
                      alignment: Alignment.center,
                      child: Text(
                        type['icon']!,
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            type['title']!,
                            style: outfitMedium(
                              fontSize: 15,
                              color: theme.MprimaryText,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            type['description']!,
                            style: outfitRegular(
                              fontSize: 12,
                              color: theme.MsecondaryText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      height: 20,
                      width: 20,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isSelected ? primary : theme.MstrokeColor,
                          width: isSelected ? 1.5 : 1,
                        ),
                        color: isSelected ? primary : theme.McardBackground,
                      ),
                      child: isSelected
                          ? const Icon(Icons.check, color: white, size: 14)
                          : null,
                    ),
                  ],
                ),
              ),
            );
          });
        },
      );
    });
  }

  Widget _buildBottomButtons(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        boxShadow: [
          BoxShadow(
            color: black.withOpacity(0.05),
            offset: const Offset(0, -4),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: TextButton(
              onPressed: () => Get.back(),
              child: Text(
                'Back',
                style: outfitMedium(fontSize: 16, color: theme.MsecondaryText),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: () {
                Get.offNamed(Routes.createCertStep2);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: primary,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangle.circular(12),
                elevation: 0,
              ),
              child: Text(
                'Next',
                style: outfitMedium(fontSize: 16, color: white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

extension RoundedRectangle on RoundedRectangleBorder {
  static RoundedRectangleBorder circular(double radius) =>
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));
}
