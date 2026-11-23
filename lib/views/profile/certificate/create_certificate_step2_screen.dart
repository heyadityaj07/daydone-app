import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/settings/certificate_controller.dart';
import 'package:day_done/routes/routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CreateCertificateStep2Screen extends GetView<CertificateController> {
  const CreateCertificateStep2Screen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);
    return Scaffold(
      backgroundColor: theme.McardBackground,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            const SizedBox(height: 20),
            _buildStepper(context),
            const SizedBox(height: 24),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(
                  left: 16,
                  right: 16,
                  bottom: 100,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Select Job & Customer',
                      style: outfitMedium(fontSize: 18, color: black),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Link to an existing job or enter customer details manually',
                      style: outfitRegular(fontSize: 13, color: textGray),
                    ),
                    const SizedBox(height: 20),
                    _buildModeToggle(context),
                    const SizedBox(height: 24),
                    Obx(() {
                      if (controller.isManualEntry.value) {
                        return _buildManualEntryForm(context);
                      } else {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildJobList(context),
                          ],
                        );
                      }
                    }),
                    const SizedBox(height: 20),
                    Divider(color: theme.MstrokeColor, thickness: 1),
                    const SizedBox(height: 20),
                    _buildLabel('Select Engineer', context),
                    const SizedBox(height: 12),
                    _buildEngineerList(context),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
            _buildBottomButtons(context),
          ],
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
          _buildStepItem(2, 'Job & Customer', true, context),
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
              color: isCompleted ? Colors.green : theme.MstrokeColor,
              width: 1,
            ),
            color: isCompleted
                ? Colors.green
                : isActive
                ? primary
                : theme.McardBackground,
          ),
          child: Center(
            child: isCompleted
                ? const Icon(Icons.check, size: 12, color: white)
                : isActive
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
          style: outfitRegular(
            fontSize: 12,
            color: isCompleted ? successColor : theme.MsecondaryText,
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

  Widget _buildModeToggle(BuildContext context) {
    final theme = ThemeConfig(context);
    return Obx(() {
      final isManual = controller.isManualEntry.value;
      return Container(
        padding: EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: theme.McardBackground,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => controller.setManualEntry(false),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: !isManual
                        ? primary.withOpacity(0.7)
                        : theme.McardBackground,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: !isManual
                          ? primary.withOpacity(0.7)
                          : theme.MsecondaryText,
                    ),
                  ),
                  child: Text(
                    'Existing Job',
                    style: outfitMedium(
                      fontSize: 14,
                      color: !isManual ? white : theme.MsecondaryText,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: GestureDetector(
                onTap: () => controller.setManualEntry(true),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isManual
                        ? primary.withOpacity(0.7)
                        : theme.McardBackground,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isManual
                          ? primary.withOpacity(0.7)
                          : theme.MsecondaryText,
                    ),
                  ),
                  child: Text(
                    'Manual Entry',
                    style: outfitMedium(
                      fontSize: 14,
                      color: isManual ? white : theme.MsecondaryText,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildLabel(String text, BuildContext context) {
    final theme = ThemeConfig(context);
    return RichText(
      text: TextSpan(
        children: [
          TextSpan(
            text: text,
            style: outfitMedium(fontSize: 14, color: theme.MprimaryText),
          ),
          const TextSpan(
            text: ' *',
            style: TextStyle(color: Colors.red),
          ),
        ],
      ),
    );
  }

  Widget _buildJobList(BuildContext context) {
    final theme = ThemeConfig(context);
    return Obx(() {
      final totalJobs = controller.jobs.length;
      final filteredList = controller.filteredJobs;

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildLabel('Select Job', context),
              if (totalJobs > 0)
                Text(
                  'Showing ${filteredList.length} of $totalJobs Jobs',
                  style: outfitRegular(
                    fontSize: 12,
                    color: theme.MsecondaryText,
                  ),
                ),
            ],
          ),
          if (totalJobs > 0) ...[
            const SizedBox(height: 12),
            Container(
              decoration: BoxDecoration(
                color: theme.McardBackground,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: theme.MstrokeColor),
              ),
              child: TextField(
                onChanged: controller.updateJobSearchQuery,
                style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
                decoration: InputDecoration(
                  hintText: 'Search jobs by title, customer, address...',
                  hintStyle: outfitRegular(
                    fontSize: 14,
                    color: theme.MsecondaryText.withOpacity(0.5),
                  ),
                  prefixIcon: Icon(
                    Icons.search,
                    color: theme.MsecondaryText,
                    size: 20,
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (controller.jobs.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.McardBackground.withOpacity(0.5),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.MstrokeColor),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.work_off_outlined,
                    color: theme.MsecondaryText,
                    size: 40,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No jobs available',
                    style: outfitMedium(fontSize: 16, color: theme.MprimaryText),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Please create a job first or use Manual Entry.',
                    textAlign: TextAlign.center,
                    style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
                  ),
                ],
              ),
            )
          else if (filteredList.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.McardBackground.withOpacity(0.5),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: theme.MstrokeColor),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.search_off_outlined,
                    color: theme.MsecondaryText,
                    size: 40,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No jobs found',
                    style: outfitMedium(fontSize: 16, color: theme.MprimaryText),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Try adjusting your search criteria.',
                    textAlign: TextAlign.center,
                    style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
                  ),
                ],
              ),
            )
          else
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 250),
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: filteredList.length,
                separatorBuilder: (context, index) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final job = filteredList[index];
                  return Obx(() {
                    // Match by job ID rather than index to preserve selection across filters
                    final originalIndex = controller.jobs.indexWhere((j) => j['jobId'] == job['jobId']);
                    final isSelected = controller.selectedJobIndex.value == originalIndex;

                    return GestureDetector(
                      onTap: () => controller.selectJob(originalIndex),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: theme.McardBackground,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected
                                ? primary
                                : theme.MstrokeColor.withOpacity(0.8),
                            width: isSelected ? 1.5 : 1,
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: primary.withOpacity(0.05),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : [],
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    job['title'] ?? job['jobId'] ?? 'N/A',
                                    style: outfitMedium(
                                      fontSize: 16,
                                      color: theme.MprimaryText,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    job['customerName'] ?? 'No Customer',
                                    style: outfitMedium(
                                      fontSize: 14,
                                      color: theme.MsecondaryText,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    job['location'] ?? 'No Address',
                                    style: outfitRegular(
                                      fontSize: 13,
                                      color: theme.MsecondaryText.withOpacity(0.7),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (isSelected)
                              const Icon(Icons.check_circle, color: primary, size: 22)
                            else
                              Icon(
                                Icons.circle_outlined,
                                color: theme.MstrokeColor,
                                size: 22,
                              ),
                          ],
                        ),
                      ),
                    );
                  });
                },
              ),
            ),
        ],
      );
    });
  }

  Widget _buildEngineerList(BuildContext context) {
    final theme = ThemeConfig(context);
    return Obx(() {
      if (controller.engineers.isEmpty) {
        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: theme.McardBackground.withOpacity(0.5),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.MstrokeColor),
          ),
          child: Column(
            children: [
              Icon(
                Icons.person_off_outlined,
                color: theme.MsecondaryText,
                size: 40,
              ),
              const SizedBox(height: 12),
              Text(
                'No engineers found',
                style: outfitMedium(fontSize: 16, color: theme.MprimaryText),
              ),
              const SizedBox(height: 4),
              Text(
                'Add engineers in Employee settings.',
                textAlign: TextAlign.center,
                style: outfitRegular(fontSize: 12, color: theme.MsecondaryText),
              ),
            ],
          ),
        );
      }
      return ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 250),
        child: ListView.separated(
          shrinkWrap: true,
          itemCount: controller.engineers.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final engineer = controller.engineers[index];
            return Obx(() {
              final isSelected =
                  controller.selectedEngineerIndex.value == index;

              return GestureDetector(
                onTap: () => controller.selectEngineer(index),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: theme.McardBackground,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isSelected
                          ? primary
                          : theme.MstrokeColor.withOpacity(0.8),
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: primary.withOpacity(0.1),
                        child: Text(
                          engineer['name']![0].toUpperCase(),
                          style: outfitMedium(fontSize: 14, color: primary),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              engineer['name']!,
                              style: outfitMedium(
                                fontSize: 15,
                                color: theme.MprimaryText,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              engineer['email']!,
                              style: outfitRegular(
                                fontSize: 13,
                                color: theme.MsecondaryText,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isSelected)
                        const Icon(Icons.check_circle, color: primary, size: 22)
                      else
                        Icon(
                          Icons.circle_outlined,
                          color: theme.MstrokeColor,
                          size: 22,
                        ),
                    ],
                  ),
                ),
              );
            });
          },
        ),
      );
    });
  }

  Widget _buildManualEntryForm(BuildContext context) {
    final theme = ThemeConfig(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel('Customer Name', context),
        const SizedBox(height: 8),
        _buildManualTextField(
          controller: controller.nameController,
          hint: 'Enter full name',
          context: context,
        ),
        const SizedBox(height: 20),
        _buildLabel('Address', context),
        const SizedBox(height: 8),
        _buildManualTextField(
          controller: controller.addressController,
          hint: 'Enter property address',
          maxLines: 2,
          context: context,
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLabel('Postcode', context),
                  const SizedBox(height: 8),
                  _buildManualTextField(
                    controller: controller.postcodeController,
                    hint: 'Enter postcode',
                    context: context,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildLabel('Phone Number', context),
                  const SizedBox(height: 8),
                  _buildManualTextField(
                    controller: controller.phoneController,
                    hint: 'Enter phone',
                    context: context,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _buildLabel('Email Address', context),
        const SizedBox(height: 8),
        _buildManualTextField(
          controller: controller.emailController,
          hint: 'Enter email (for sending certificate)',
          context: context,
        ),
      ],
    );
  }

  Widget _buildManualTextField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
    required BuildContext context,
  }) {
    final theme = ThemeConfig(context);
    return TextField(
      controller: controller,
      maxLines: maxLines,
      style: outfitRegular(fontSize: 14, color: theme.MprimaryText),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: outfitRegular(fontSize: 14, color: theme.MsecondaryText),
        filled: true,
        fillColor: theme.McardBackground,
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
          borderSide: BorderSide(color: primary, width: 1.5),
        ),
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
                  color: theme.isDarkMode
                      ? darkSecondaryBackground
                      : secondarybackground,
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
            child: Obx(() {
              final bool canProceed = controller.canProceedToStep3;
              return ElevatedButton(
                onPressed: canProceed
                    ? () async {
                        if (controller.isManualEntry.value) {
                          final exists = await controller.checkCustomerExists(
                            controller.emailController.text,
                          );
                          if (!exists) {
                            AppSnackbar().show(
                              title: 'Error',
                              message:
                                  'Customer email does not exist in our database.',
                              type: SnackType.error,
                            );
                            return;
                          }
                        }
                        Get.offNamed(Routes.createCertStep3);
                      }
                    : null, // Disable if cannot proceed
                style: ElevatedButton.styleFrom(
                  backgroundColor: canProceed ? primary : theme.MstrokeColor,
                  disabledBackgroundColor: theme.MstrokeColor.withOpacity(0.3),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  'Next',
                  style: outfitMedium(
                    fontSize: 16,
                    color: canProceed ? white : theme.MsecondaryText,
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }
}
