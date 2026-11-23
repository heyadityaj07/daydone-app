import 'package:day_done/configure/app_style.dart';
import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/AddJobController.dart';
import 'package:day_done/controller/owner/job/job_tour_controller.dart';
import 'package:day_done/extenstion/size_box.dart';
import 'package:day_done/views/job/widget/add_job_tab_view/add_job_details_tab.dart';
import 'package:day_done/views/job/widget/add_job_tab_view/add_job_expenses_tab.dart';
import 'package:day_done/views/job/widget/add_job_tab_view/add_job_notes_tab.dart';
import 'package:day_done/views/job/widget/add_job_tab_view/add_job_payment_tab.dart';
import 'package:day_done/views/job/widget/add_job_tab_view/add_job_photos_tab.dart';
import 'package:day_done/views/job/widget/add_job_tab_view/add_job_placeholder_tab.dart';
import 'package:day_done/views/job/widget/add_job_tab_view/add_job_quote_tab.dart';
import 'package:day_done/views/job/widget/add_job_tab_view/add_job_report_tab.dart';
import 'package:day_done/views/job/widget/add_job_tab_view/add_job_service_tab.dart';
import 'package:day_done/views/job/widget/add_job_tab_view/add_job_todo_tab.dart';
import 'package:day_done/views/job/widget/job_guided_tour.dart';
import 'package:day_done/views/job/widget/publish_job_buttons.dart';
import 'package:day_done/views/job/widget/tab_view/waste_management_tab_view.dart';
import 'package:day_done/widget/key_board_disable.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class AddJobsScreen extends GetView<AddJobController> {
  const AddJobsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Ensure tour controller is available
    if (!Get.isRegistered<JobTourController>()) {
      Get.put(JobTourController());
    }

    final theme = ThemeConfig(context);

    return JobGuidedTourWrapper(
      child: KeyBoardDisable(
        child: Scaffold(
          backgroundColor: theme.MprimaryBackground,
          appBar: AppBar(
            backgroundColor: theme.MprimaryBackground,
            elevation: 0,
            titleSpacing: 0,
            centerTitle: false,
            leading: IconButton(
              icon: Icon(Icons.arrow_back, color: theme.MprimaryText),
              onPressed: () => Get.back(),
            ),
            title: Obx(() {
              final referenceText =
                  controller.jobReferenceController.text.isNotEmpty
                  ? controller.jobReferenceController.text
                  : "Add Job";
              final statusText = controller.jobStatus.value.isNotEmpty
                  ? controller.jobStatus.value
                  : "Created";

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          referenceText,
                          style: AppStyle.tx16W500White.copyWith(
                            fontSize: 14,
                            color: theme.MprimaryText,
                            fontWeight: FontWeight.bold,
                          ),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1,
                        ),
                      ),
                      // const SizedBox(width: 4),
                      // Container(
                      //   padding: const EdgeInsets.symmetric(
                      //     horizontal: 6,
                      //     vertical: 2,
                      //   ),
                      //   decoration: BoxDecoration(
                      //     color: const Color(0xFFF3E8FF), // Light purple
                      //     borderRadius: BorderRadius.circular(10),
                      //   ),
                      //   child: Text(
                      //     statusText,
                      //     style: const TextStyle(
                      //       color: Color(0xFF7E22CE), // Purple text
                      //       fontSize: 10,
                      //       fontWeight: FontWeight.w600,
                      //     ),
                      //   ),
                      // ),
                    ],
                  ),
                  if (controller.selectedCustomerName.value.isNotEmpty) ...[
                    const SizedBox(height: 1),
                    Text(
                      controller.selectedCustomerName.value,
                      style: AppStyle.tx14W4001111.copyWith(
                        fontSize: 11,
                        color: theme.MsecondaryText,
                      ),
                      overflow: TextOverflow.ellipsis,
                      maxLines: 1,
                    ),
                  ],
                ],
              );
            }),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Center(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Job Actions Button
                      InkWell(
                        onTap: () {
                          _showJobActionsDialog(context, theme);
                        },
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1D4ED8), // Blue-700
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.calendar_today_outlined,
                                size: 12,
                                color: Colors.white,
                              ),
                              SizedBox(width: 4),
                              Text(
                                "Job Actions",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      // Delete Job Card Button
                      InkWell(
                        onTap: () {
                          controller.deleteJobCard();
                        },
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEE2E2), // Light red-100
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: const Color(0xFFFCA5A5)),
                          ),
                          child: const Text(
                            "Delete Job Card",
                            style: TextStyle(
                              color: Color(0xFFDC2626), // Red-600
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              _buildTabBar(theme),
              Expanded(
                child: Stack(
                  children: [
                    SingleChildScrollView(
                      controller: controller.scrollController,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 20,
                      ),
                      child: Obx(() {
                        final currentTab = controller.selectedTab.value;
                        final isLegacyPreview =
                            controller.isLegacyPreview.value;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (isLegacyPreview)
                              Container(
                                margin: const EdgeInsets.only(bottom: 24),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFFBEB), // Amber-50
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFFDE68A),
                                  ), // Amber-200
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        const Icon(
                                          Icons.warning_amber_rounded,
                                          color: Color(0xFFD97706),
                                        ),
                                        const SizedBox(width: 8),
                                        const Text(
                                          "Legacy Draft",
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                            color: Color(
                                              0xFF92400E,
                                            ), // Amber-900
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 12),
                                    const Text(
                                      "This draft was created in a previous workflow. Legacy drafts are read-only. Converting creates a modern Job Card where you can continue working.\n\nThe following will be preserved ->\n\nThe converted Job Card will start in Created status.",
                                      style: TextStyle(
                                        color: Color(0xFFB45309), // Amber-700
                                        fontSize: 13,
                                        height: 1.5,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(
                                          0xFFD97706,
                                        ), // Amber-600
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 20,
                                          vertical: 12,
                                        ),
                                      ),
                                      onPressed: () {
                                        controller.isLegacyPreview.value =
                                            false;
                                      },
                                      child: const Text(
                                        "Continue in New Job Card",
                                        style: TextStyle(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            AbsorbPointer(
                              absorbing: isLegacyPreview,
                              child: Opacity(
                                opacity: isLegacyPreview ? 0.6 : 1.0,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (currentTab == 'Details')
                                      const AddJobDetailsTab()
                                    else if (currentTab == 'Description')
                                      const AddJobServiceTab()
                                    else if (currentTab == 'Pricing')
                                      const AddJobQuoteTab()
                                    else if (currentTab == 'To-Do')
                                      const AddJobTodoTab()
                                    else if (currentTab == 'Photos')
                                      const AddJobPhotosTab()
                                    else if (currentTab == 'Job Notes')
                                      const AddJobNotesTab()
                                    else if (currentTab == 'Expenses')
                                      const AddJobExpensesTab()
                                    else if (currentTab == 'Report')
                                      const AddJobReportTab()
                                    else if (currentTab == 'Payment')
                                      const AddJobPaymentTab()
                                    else if (currentTab == 'Waste Management')
                                      const WasteManagementTabView(
                                        isAddJob: true,
                                      )
                                    else
                                      AddJobPlaceholderTab(tabName: currentTab),
                                  ],
                                ),
                              ),
                            ),
                            40.height,
                            if (!isLegacyPreview) const PublishJobButtons(),
                            SizedBox(
                              height:
                                  16 + MediaQuery.of(context).padding.bottom,
                            ),
                          ],
                        );
                      }),
                    ),
                    Obx(() {
                      if (controller.isLoading.value) {
                        return Container(
                          color: Colors.black.withOpacity(0.35),
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 32,
                                vertical: 24,
                              ),
                              decoration: BoxDecoration(
                                color: theme.McardBackground,
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.1),
                                    blurRadius: 20,
                                  ),
                                ],
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const CircularProgressIndicator(
                                    strokeWidth: 3,
                                    color: primary,
                                  ),
                                  const SizedBox(height: 20),
                                  Text(
                                    controller.sendQuote.value
                                        ? "Sending Quote..."
                                        : "Creating Job...",
                                    style: AppStyle.tx16W500White.copyWith(
                                      color: theme.MprimaryText,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabBar(ThemeConfig theme) {
    return Obx(() {
      final tabs = [
        'Details',
        'Description',
        'Pricing',
        'Payment',
        'To-Do',
        'Report',
        'Photos',
        'Job Notes',
        'Documents',
      ];
      if (controller.wasteManagementEnabled.value &&
          controller.requiresWasteManagement.value) {
        tabs.add('Waste Management');
      }
      tabs.add('Expenses');

      return Container(
        color: theme.MprimaryBackground,
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Wrap(
          spacing: 8,
          runSpacing: 12,
          children: tabs.map((tab) {
            final isSelected = controller.selectedTab.value == tab;
            final isQuote = tab == 'Pricing';

            String displayLabel = tab;
            int count = 0;
            if (tab == 'Pricing') {
              final cleanTasks = controller.tasks
                  .where((t) => t.name.trim().isNotEmpty)
                  .toList();
              count = cleanTasks.length;
            } else if (tab == 'To-Do') {
              count = controller.todos.length;
            } else if (tab == 'Photos') {
              count =
                  controller.generalPhotos.length +
                  controller.beforePhotos.length +
                  controller.afterPhotos.length;
            } else if (tab == 'Job Notes') {
              final hasNotes =
                  controller.customerNotesController.text.trim().isNotEmpty ||
                  controller.internalNotesController.text.trim().isNotEmpty;
              if (hasNotes) count = 1;
            }

            if (count > 0) {
              if (tab == 'Job Notes') {
                displayLabel = '$tab •';
              } else {
                displayLabel = '$tab ($count)';
              }
            }

            return GestureDetector(
              key: isQuote ? controller.lineItemsKey : null,
              behavior: HitTestBehavior.opaque,
              onTap: () => controller.selectedTab.value = tab,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: isSelected ? primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  border: isSelected
                      ? null
                      : Border.all(color: theme.MstrokeColor),
                ),
                child: Text(
                  displayLabel,
                  style: AppStyle.tx14W4001111.copyWith(
                    fontWeight: isSelected ? FontWeight.w500 : FontWeight.w400,
                    color: isSelected ? Colors.white : theme.MsecondaryText,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      );
    });
  }

  void _showJobActionsDialog(BuildContext context, ThemeConfig theme) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: theme.McardBackground,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Job Actions",
                      style: TextStyle(
                        fontSize: 18,
                        color: theme.MprimaryText,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: theme.MsecondaryText),
                      onPressed: () => Get.back(),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // Send Quotation Button
                Obx(() {
                  final status = controller.jobStatus.value.toLowerCase();
                  final bool hasNoValidTasks = controller.tasks
                      .where((t) => t.name.trim().isNotEmpty)
                      .isEmpty;
                  final bool isQuoteSendDisabled =
                      status == 'waiting' ||
                      status == 'scheduled' ||
                      status == 'completed' ||
                      status == 'complete' ||
                      status == 'cancelled' ||
                      hasNoValidTasks;

                  return InkWell(
                    onTap: isQuoteSendDisabled
                        ? null
                        : () {
                            Get.back();
                            controller.sendQuote.value = true;
                            if (!controller.isLoading.value) {
                              controller.submitJob();
                            }
                          },
                    borderRadius: BorderRadius.circular(12),
                    child: Opacity(
                      opacity: isQuoteSendDisabled ? 0.5 : 1.0,
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(color: theme.MstrokeColor),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: isQuoteSendDisabled
                                    ? Colors.grey.withOpacity(0.1)
                                    : Colors.green.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(
                                Icons.send_outlined,
                                color: isQuoteSendDisabled
                                    ? Colors.grey
                                    : Colors.green,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Send Quotation",
                                    style: TextStyle(
                                      color: isQuoteSendDisabled
                                          ? theme.MsecondaryText
                                          : theme.MprimaryText,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    isQuoteSendDisabled
                                        ? (hasNoValidTasks
                                              ? "Create a quotation before sending it."
                                              : "Quotation cannot be sent in ${controller.jobStatus.value} status.")
                                        : "Send quotation to your customer.",
                                    style: TextStyle(
                                      color: theme.MsecondaryText,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 12),
                // Schedule Job Button
                InkWell(
                  onTap: () {
                    Get.back();
                    controller.jobStatus.value = 'Scheduled';
                    if (!controller.isLoading.value) {
                      controller.submitJob();
                    }
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      border: Border.all(color: theme.MstrokeColor),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFF1D4ED8,
                            ).withOpacity(0.1), // Blue tinted
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.calendar_today_outlined,
                            color: Color(0xFF1D4ED8),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Schedule Job",
                                style: TextStyle(
                                  color: theme.MprimaryText,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                "Assign employees and schedule this job.",
                                style: TextStyle(
                                  color: theme.MsecondaryText,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    onPressed: () => Get.back(),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(color: theme.MstrokeColor),
                      ),
                    ),
                    child: Text(
                      "Cancel",
                      style: TextStyle(color: theme.MprimaryText),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
