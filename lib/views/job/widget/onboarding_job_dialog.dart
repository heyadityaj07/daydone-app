import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/custom_snackbar.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/interactive_tour_controller.dart';
import 'package:day_done/controller/owner/job/AddJobController.dart';
import 'package:day_done/controller/owner/job/first_job_modal_controller.dart';
import 'package:day_done/offlinedata/sharepreferencedata.dart';
import 'package:day_done/routes/routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class OnboardingJobDialog extends GetView<AddJobController> {
  const OnboardingJobDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    // Pre-load the auto-created customer when the dialog opens
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final customerId = AppPreferences.getOnboardingCustomerId();
      if (customerId != null && customerId.isNotEmpty) {
        try {
          final doc = await FirebaseFirestore.instance
              .collection('customers')
              .doc(customerId)
              .get();
          if (doc.exists) {
            final data = doc.data()!;
            data['id'] = doc.id;
            await controller.selectCustomer(data);

            // Advance the tour when ready
            if (Get.isRegistered<InteractiveTourController>() &&
                InteractiveTourController.to.isActive.value) {
              InteractiveTourController.to.advanceTo(
                InteractiveTourStep.createJobBtn,
              );
              InteractiveTourController.to.showTutorial(
                context: context,
                targets: [
                  InteractiveTourController.to.buildTarget(
                    identify: "createJobBtn",
                    key: InteractiveTourController.to.createJobBtnKey,
                    title: "Add Job",
                    description:
                        "Tap here to save your first job and continue.",
                  ),
                ],
              );
            }
          }
        } catch (e) {
          debugPrint('OnboardingJobDialog: failed to pre-load customer – $e');
        }
      }
    });

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: theme.McardBackground,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  height: 44,
                  width: 44,
                  decoration: BoxDecoration(
                    color: primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.work_outline_rounded,
                    color: primary,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    'Create Your First Job',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: theme.titleColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              'Customer',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: theme.MsecondaryText,
              ),
            ),
            const SizedBox(height: 8),
            Obx(() {
              final name = controller.selectedCustomerName.value;
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: primary.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: primary.withOpacity(0.25)),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.person_outline_rounded,
                      size: 18,
                      color: primary.withOpacity(0.8),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        name.isNotEmpty ? name : 'Loading customer…',
                        style: TextStyle(
                          color: name.isNotEmpty
                              ? theme.MprimaryText
                              : theme.MsecondaryText,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.check_circle_rounded,
                      size: 16,
                      color: name.isNotEmpty ? Colors.green : Colors.grey,
                    ),
                  ],
                ),
              );
            }),
            const SizedBox(height: 20),
            Text(
              'Job Reference',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: theme.MsecondaryText,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: controller.jobReferenceController,
              style: TextStyle(color: theme.MprimaryText, fontSize: 15),
              decoration: InputDecoration(
                hintText: 'e.g. SMITH-001',
                hintStyle: TextStyle(color: theme.MsecondaryText, fontSize: 14),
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
                  borderSide: const BorderSide(color: primary, width: 2),
                ),
              ),
            ),
            const SizedBox(height: 28),
            Obx(() {
              final isLoading = controller.isLoading.value;
              return SizedBox(
                key: (Get.isRegistered<InteractiveTourController>())
                    ? InteractiveTourController.to.createJobBtnKey
                    : null,
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: isLoading ? null : () => _onAddJob(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: isLoading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2.5,
                          ),
                        )
                      : const Text(
                          'Add Job',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Future<void> _onAddJob(BuildContext context) async {
    final tenantId = AppPreferences.getTenantId() ?? '';
    final uid = AppPreferences.getUserId() ?? '';

    if (controller.selectedCustomerId.value.isEmpty) {
      AppSnackbar().show(
        title: 'Not Ready',
        message: 'Customer is still loading, please wait a moment.',
        type: SnackType.error,
      );
      return;
    }

    if (controller.jobReferenceController.text.trim().isEmpty) {
      final ref = await controller.generateJobReference(
        controller.selectedCustomerName.value,
      );
      controller.jobReferenceController.text = ref;
    }

    try {
      controller.noDateRequired.value = true;
      final jobId = await controller.submitJob();

      if (jobId != null) {
        // If we have a FirstJobModalController, tell it to fetch jobs
        if (Get.isRegistered<FirstJobModalController>()) {
          Get.find<FirstJobModalController>().onJobCreatedCallback?.call();
          Get.find<FirstJobModalController>().close();
        }

        Get.back(); // close the OnboardingJobDialog

        // Advance tour state before navigation
        if (Get.isRegistered<InteractiveTourController>() &&
            InteractiveTourController.to.isActive.value) {
          InteractiveTourController.to.advanceTo(InteractiveTourStep.quoteTab);
        }

        // Navigate to JobDetailsScreen where the tour will continue
        Get.toNamed(Routes.jobDetails, arguments: {'jobId': jobId});
      }
    } catch (e) {
      controller.isLoading.value = false;
      AppSnackbar().show(
        title: 'Error',
        message: 'Failed to create job: $e',
        type: SnackType.error,
      );
    }
  }
}
