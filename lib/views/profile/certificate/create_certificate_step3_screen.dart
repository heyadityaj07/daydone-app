import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/settings/certificate_controller.dart';
import 'package:day_done/routes/routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CreateCertificateStep3Screen extends GetView<CertificateController> {
  const CreateCertificateStep3Screen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Scaffold(
      backgroundColor: theme.MprimaryBackground,
      body: SafeArea(
        child: Obx(() {
          // 1. Safe Access to Certificate Type
          final selectedType = controller.certificateTypes.firstWhere(
            (t) => t['key'] == controller.selectedTypeKey.value,
            orElse: () => {'title': 'Unknown', 'key': 'unknown'},
          );

          // 2. Resolve Customer Data (Manual vs Job)
          Map<String, dynamic> customerData = {};
          if (controller.isManualEntry.value) {
            customerData = {
              'customerName': controller.nameController.text.isEmpty
                  ? 'N/A'
                  : controller.nameController.text,
              'location': controller.addressController.text.isEmpty
                  ? 'N/A'
                  : controller.addressController.text,
              'customerPostcode': controller.postcodeController.text.isEmpty
                  ? ''
                  : controller.postcodeController.text,
              'email': controller.emailController.text.isEmpty
                  ? 'N/A'
                  : controller.emailController.text,
            };
          } else if (controller.jobs.isNotEmpty &&
              controller.selectedJobIndex.value < controller.jobs.length) {
            customerData = controller.jobs[controller.selectedJobIndex.value];
          } else {
            customerData = {
              'customerName': 'No Job Selected',
              'location': 'N/A',
              'email': 'N/A',
            };
          }

          // 3. Resolve Engineer Data
          final engineerData =
              (controller.engineers.isNotEmpty &&
                  controller.selectedEngineerIndex.value <
                      controller.engineers.length)
              ? controller.engineers[controller.selectedEngineerIndex.value]
              : {'name': 'No Engineer Selected', 'regNumber': ''};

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
                        'Review & Continue',
                        style: outfitMedium(fontSize: 18, color: black),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Confirm the details before proceeding to the certificate form',
                        style: outfitRegular(fontSize: 13, color: textGray),
                      ),
                      const SizedBox(height: 24),

                      // Certificate Type Summary
                      _buildSummaryCard(
                        label: 'Certificate Type',
                        value: selectedType['title'] ?? "",
                        isPrimary: true,
                        context: context,
                      ),
                      const SizedBox(height: 16),

                      // Customer Details Summary
                      _buildCustomerSummary(customerData, context),
                      const SizedBox(height: 16),

                      // Engineer Details Summary
                      _buildEngineerSummary(engineerData, context),

                      const SizedBox(height: 32),
                      Center(
                        child: Column(
                          children: [
                            Text(
                              'Ready to proceed',
                              style: outfitRegular(
                                fontSize: 13,
                                color: textGray,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              "Click 'Create Certificate' to start filling\nout the certificate form",
                              textAlign: TextAlign.center,
                              style: outfitRegular(
                                fontSize: 13,
                                color: textGray,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
              ),
              _buildBottomButtons(context),
            ],
          );
        }),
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
    final theme = ThemeConfig(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40.0),
      child: Row(
        children: [
          _buildStepItem(
            1,
            'Certificate Type',
            true,
            isCompleted: true,
            context,
          ),
          _buildStepDivider(true, context),
          _buildStepItem(2, 'Job & Customer', true, isCompleted: true, context),
          _buildStepDivider(true, context),
          _buildStepItem(3, 'Review', true, context),
        ],
      ),
    );
  }

  Widget _buildStepItem(
    int step,
    String label,
    bool isActive,
    BuildContext context, {
    bool isCompleted = false,
  }) {
    final theme = ThemeConfig(context);
    return Column(
      children: [
        Container(
          height: 20,
          width: 20,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: isCompleted ? Colors.green : theme.MsecondaryText,
              width: 1,
            ),
            color: isCompleted ? Colors.green : theme.McardBackground,
          ),
          child: Center(
            child: (isCompleted || (isActive && step == 3))
                ? Icon(
                    Icons.check,
                    size: 14,
                    color: isCompleted ? white : theme.MsecondaryText,
                  )
                : const SizedBox(),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Step $step',
          style: outfitRegular(
            fontSize: 12,
            color: isCompleted ? Colors.green : theme.MsecondaryText,
          ),
        ),
        Text(
          label,
          style: outfitRegular(
            fontSize: 12,
            color: isCompleted ? Colors.green : theme.MsecondaryText,
          ),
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

  Widget _buildSummaryCard({
    required String label,
    required String value,
    bool isPrimary = false,
    required BuildContext context,
  }) {
    final theme = ThemeConfig(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isPrimary
            ? primary.withOpacity(0.05)
            : theme.isDarkMode
            ? darkSecondaryBackground
            : accent4,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: outfitMedium(
              fontSize: 15,
              color: isPrimary ? primary : theme.MprimaryText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerSummary(Map<String, dynamic> job, BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.isDarkMode ? darkSecondaryBackground : accent4,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Customer Details',
            style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
          ),
          const SizedBox(height: 12),
          _buildDetailRow('Name:', job['customerName']!, context),
          if (job['location'] != null && job['location'].isNotEmpty)
            _buildDetailRow('Address:', job['location']!, context),
          if (job['customerPostcode'] != null &&
              job['customerPostcode'].isNotEmpty)
            _buildDetailRow('Postcode:', job['customerPostcode']!, context),
          // _buildDetailRow(
          //   'Email:',
          //   (job['email'] != null && job['email'].toString().isNotEmpty)
          //       ? job['email']!
          //       : 'N/A',
          //   context,
          // ),
        ],
      ),
    );
  }

  Widget _buildEngineerSummary(
    Map<String, dynamic> engineer,
    BuildContext context,
  ) {
    final theme = ThemeConfig(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.isDarkMode ? darkSecondaryBackground : accent4,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Engineer Details',
            style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
          ),
          const SizedBox(height: 12),
          _buildDetailRow('Name:', engineer['name']!, context),
          if (engineer['regNumber'] != null && engineer['regNumber'].isNotEmpty)
            _buildDetailRow('Reg Number:', engineer['regNumber']!, context),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, BuildContext context) {
    final theme = ThemeConfig(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButtons(BuildContext context) {
    final theme = ThemeConfig(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.McardBackground,
        boxShadow: [
          BoxShadow(
            color: theme.MprimaryText.withOpacity(0.05),
            offset: const Offset(0, -4),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () => Get.back(),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: secondarybackground,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Back',
                  style: outfitMedium(fontSize: 16, color: primary),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 2,
            child: ElevatedButton(
              onPressed: () async {
                final certId = await controller.createCertificateFromFlow();
                if (certId != null) {
                  Get.offNamed(Routes.certificateForm);
                  AppSnackbar().show(
                    title: 'Success',
                    message: 'Certificate creation started',
                    position: SnackPosition.BOTTOM,
                    type: SnackType.success,
                  );
                }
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
                'Create Certificate',
                style: outfitMedium(fontSize: 16, color: white),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
