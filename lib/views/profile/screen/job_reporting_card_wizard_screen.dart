import 'package:day_done/configure/color.dart';
import 'package:day_done/configure/frontfamily.dart';
import 'package:day_done/configure/theme_helper.dart';
import 'package:day_done/controller/owner/job/job_reporting_card_wizard_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class JobReportingCardWizardScreen
    extends GetView<JobReportingCardWizardController> {
  const JobReportingCardWizardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = ThemeConfig(context);

    return Scaffold(
      backgroundColor: theme.currentBgColor,
      appBar: AppBar(
        backgroundColor: theme.currentBgColor,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: theme.titleColor,
          ),
          onPressed: () => Get.back(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Create Job Reporting Card',
              style: outfitMedium(fontSize: 18, color: theme.titleColor),
            ),
            const SizedBox(height: 2),
            Text(
              'Select a job, confirm engineers, then review before creating the card',
              style: outfitRegular(fontSize: 12, color: theme.bodyColor),
            ),
          ],
        ),
        centerTitle: false,
      ),
      body: Column(
        children: [
          _buildStepper(theme),
          Expanded(
            child: Obx(() {
              switch (controller.currentStep.value) {
                case 1:
                  return _buildStep1Jobs(context, theme);
                case 2:
                  return _buildStep2Engineers(theme);
                case 3:
                  return _buildStep3Review(theme);
                default:
                  return const SizedBox.shrink();
              }
            }),
          ),
          _buildBottomNav(theme),
        ],
      ),
    );
  }

  // ── Stepper Header ───────────────────────────────────────────────────────

  Widget _buildStepper(ThemeConfig theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Obx(() {
        final step = controller.currentStep.value;
        return Row(
          children: [
            _buildStepIndicator(1, 'Select Job', step >= 1, step > 1, theme),
            _buildStepConnector(step > 1, theme),
            _buildStepIndicator(
              2,
              'Select Engineers',
              step >= 2,
              step > 2,
              theme,
            ),
            _buildStepConnector(step > 2, theme),
            _buildStepIndicator(3, 'Review', step >= 3, step > 3, theme),
          ],
        );
      }),
    );
  }

  Widget _buildStepIndicator(
    int index,
    String label,
    bool isActive,
    bool isCompleted,
    ThemeConfig theme,
  ) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isCompleted
                  ? const Color(0xFF10B981)
                  : isActive
                  ? primary
                  : Colors.transparent,
              shape: BoxShape.circle,
              border: isActive || isCompleted
                  ? null
                  : Border.all(color: theme.dividerColor),
            ),
            child: Center(
              child: isCompleted
                  ? const Icon(Icons.check, color: Colors.white, size: 20)
                  : Icon(
                      index == 1
                          ? Icons.cases_outlined
                          : index == 2
                              ? Icons.people_outline
                              : Icons.assignment_outlined,
                      color: isActive ? Colors.white : theme.bodyColor,
                      size: 20,
                    ),
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                  'Step $index',
                  style: outfitMedium(
                    fontSize: 11,
                    color: isActive ? theme.titleColor : theme.bodyColor,
                  ),
                ),
                Text(
                  label,
                  style: outfitRegular(
                    fontSize: 12,
                    color: isActive ? theme.titleColor : theme.bodyColor,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
        ],
      );
  }

  Widget _buildStepConnector(bool isActive, ThemeConfig theme) {
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16),
        height: 2,
        color: isActive ? const Color(0xFF10B981) : theme.dividerColor,
      ),
    );
  }

  // ── Step 1: Jobs ─────────────────────────────────────────────────────────

  Widget _buildStep1Jobs(BuildContext context, ThemeConfig theme) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select Job',
            style: outfitBold(fontSize: 18, color: theme.titleColor),
          ),
          const SizedBox(height: 4),
          Text(
            'Choose the job this reporting card belongs to',
            style: outfitRegular(fontSize: 14, color: theme.bodyColor),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller.jobSearchCtrl,
                  style: outfitRegular(fontSize: 14, color: theme.titleColor),
                  decoration: InputDecoration(
                    hintText: 'Search by job ref, customer, or title...',
                    hintStyle: outfitRegular(
                      fontSize: 14,
                      color: theme.bodyColor,
                    ),
                    prefixIcon: Icon(
                      Icons.search,
                      color: theme.bodyColor,
                      size: 20,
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
                      borderSide: const BorderSide(color: primary),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Obx(
                () => OutlinedButton.icon(
                  onPressed: controller.toggleFilters,
                  icon: Icon(
                    Icons.filter_list,
                    color: controller.showFilters.value
                        ? primary
                        : theme.titleColor,
                  ),
                  label: Text(
                    'Filters',
                    style: TextStyle(
                      color: controller.showFilters.value
                          ? primary
                          : theme.titleColor,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: controller.showFilters.value
                        ? primary
                        : theme.titleColor,
                    side: BorderSide(
                      color: controller.showFilters.value
                          ? primary
                          : theme.dividerColor,
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 16,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Obx(() {
            if (!controller.showFilters.value) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Created From',
                          style: outfitMedium(
                            fontSize: 12,
                            color: theme.bodyColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate:
                                  controller.filterStartDate.value ??
                                  DateTime.now(),
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                            );
                            if (date != null) {
                              controller.setFilterStartDate(date);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(color: theme.dividerColor),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.calendar_today_outlined,
                                  size: 16,
                                  color: theme.bodyColor,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    controller.filterStartDate.value != null
                                        ? DateFormat('yyyy-MM-dd').format(
                                            controller.filterStartDate.value!,
                                          )
                                        : 'Select date',
                                    style: outfitRegular(
                                      fontSize: 14,
                                      color:
                                          controller.filterStartDate.value !=
                                              null
                                          ? theme.titleColor
                                          : theme.bodyColor,
                                    ),
                                  ),
                                ),
                                if (controller.filterStartDate.value != null)
                                  GestureDetector(
                                    onTap: () =>
                                        controller.setFilterStartDate(null),
                                    child: Icon(
                                      Icons.close,
                                      size: 16,
                                      color: theme.bodyColor,
                                    ),
                                  )
                                else
                                  Icon(
                                    Icons.keyboard_arrow_down,
                                    size: 16,
                                    color: theme.bodyColor,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Created To',
                          style: outfitMedium(
                            fontSize: 12,
                            color: theme.bodyColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: () async {
                            final date = await showDatePicker(
                              context: context,
                              initialDate:
                                  controller.filterEndDate.value ??
                                  DateTime.now(),
                              firstDate: DateTime(2000),
                              lastDate: DateTime(2100),
                            );
                            if (date != null) {
                              controller.setFilterEndDate(date);
                            }
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(color: theme.dividerColor),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.calendar_today_outlined,
                                  size: 16,
                                  color: theme.bodyColor,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    controller.filterEndDate.value != null
                                        ? DateFormat('yyyy-MM-dd').format(
                                            controller.filterEndDate.value!,
                                          )
                                        : 'Select date',
                                    style: outfitRegular(
                                      fontSize: 14,
                                      color:
                                          controller.filterEndDate.value != null
                                          ? theme.titleColor
                                          : theme.bodyColor,
                                    ),
                                  ),
                                ),
                                if (controller.filterEndDate.value != null)
                                  GestureDetector(
                                    onTap: () =>
                                        controller.setFilterEndDate(null),
                                    child: Icon(
                                      Icons.close,
                                      size: 16,
                                      color: theme.bodyColor,
                                    ),
                                  )
                                else
                                  Icon(
                                    Icons.keyboard_arrow_down,
                                    size: 16,
                                    color: theme.bodyColor,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
          const SizedBox(height: 20),
          Expanded(
            child: Obx(() {
              if (controller.isLoadingJobs.value) {
                return const Center(child: CircularProgressIndicator());
              }
              if (controller.filteredJobs.isEmpty) {
                return Center(
                  child: Text(
                    'No jobs found',
                    style: outfitMedium(fontSize: 14, color: theme.bodyColor),
                  ),
                );
              }
              return ListView.separated(
                itemCount: controller.filteredJobs.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final job = controller.filteredJobs[index];

                  return Obx(() {
                    final isSelected = controller.selectedJob.value?.id == job.id;
                    return GestureDetector(
                      onTap: () => controller.selectJob(job),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? primary.withValues(alpha: 0.05)
                              : theme.cardBg,
                          border: Border.all(
                            color: isSelected ? primary : theme.dividerColor,
                            width: isSelected ? 1.2 : 1,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  job.jobReference.isNotEmpty
                                      ? job.jobReference
                                      : job.jobid,
                                  style: outfitBold(
                                    fontSize: 15,
                                    color: theme.titleColor,
                                  ),
                                ),
                                if (isSelected)
                                  const Icon(
                                    Icons.check,
                                    color: primary,
                                    size: 20,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              job.customerName,
                              style: outfitRegular(
                                fontSize: 14,
                                color: theme.bodyColor,
                              ),
                            ),
                            Text(
                              job.title,
                              style: outfitRegular(
                                fontSize: 13,
                                color: theme.bodyColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  });
                },
              );
            }),
          ),
        ],
      ),
    );
  }

  // ── Step 2: Engineers ────────────────────────────────────────────────────

  Widget _buildStep2Engineers(ThemeConfig theme) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select Engineers',
            style: outfitBold(fontSize: 18, color: theme.titleColor),
          ),
          const SizedBox(height: 4),
          Text(
            'Engineers already assigned to this job have been pre-selected',
            style: outfitRegular(fontSize: 14, color: theme.bodyColor),
          ),
          const SizedBox(height: 20),
          Expanded(
            child: Obx(() {
              if (controller.isLoadingEngineers.value) {
                return const Center(child: CircularProgressIndicator());
              }
              if (controller.allEngineers.isEmpty) {
                return Center(
                  child: Text(
                    'No engineers found',
                    style: outfitMedium(fontSize: 14, color: theme.bodyColor),
                  ),
                );
              }
              return ListView.separated(
                itemCount: controller.allEngineers.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final emp = controller.allEngineers[index];
                  final id = emp['id'] as String;
                  final email = emp['email'] as String? ?? '';
                  final isCurrentUser = email == controller.currentUserEmail;

                  String name =
                      (emp['displayName'] as String?)?.isNotEmpty == true
                          ? emp['displayName'] as String
                          : '${emp['firstName'] ?? ''} ${emp['lastName'] ?? ''}'
                              .trim();

                  if (name.isEmpty && email.isNotEmpty) {
                    name = email.split('@').first;
                  }

                  final displayName = isCurrentUser
                      ? (name.isNotEmpty ? '$name (You)' : 'You')
                      : (name.isNotEmpty ? name : 'Unknown');

                  return Obx(() {
                    final isSelected = controller.isEngineerSelected(id);
                    return GestureDetector(
                      onTap: () => controller.toggleEngineer(emp),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? primary.withValues(alpha: 0.05)
                              : theme.cardBg,
                          border: Border.all(
                            color: isSelected ? primary : theme.dividerColor,
                            width: isSelected ? 1.5 : 1,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: theme.secondaryBg,
                                shape: BoxShape.circle,
                              ),
                              child: Center(
                                child: Text(
                                  name.isNotEmpty ? name[0].toUpperCase() : 'U',
                                  style: outfitMedium(
                                    fontSize: 16,
                                    color: theme.bodyColor,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    displayName,
                                    style: outfitMedium(
                                      fontSize: 15,
                                      color: theme.titleColor,
                                    ),
                                  ),
                                  if (email.isNotEmpty)
                                    Text(
                                      email,
                                      style: outfitRegular(
                                        fontSize: 13,
                                        color: theme.bodyColor,
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            if (isSelected)
                              const Icon(Icons.check, color: primary, size: 24),
                          ],
                        ),
                      ),
                    );
                  });
                },
              );
            }),
          ),
        ],
      ),
    );
  }

  // ── Step 3: Review ───────────────────────────────────────────────────────

  Widget _buildStep3Review(ThemeConfig theme) {
    final job = controller.selectedJob.value;
    if (job == null) return const SizedBox.shrink();

    final engineers = controller.selectedEngineers;
    final engineerNames = engineers
        .map((e) {
          final n = e['displayName'] as String?;
          return (n != null && n.isNotEmpty)
              ? n
              : '${e['firstName'] ?? ''} ${e['lastName'] ?? ''}'.trim();
        })
        .join('\n');

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Review & Continue',
            style: outfitBold(fontSize: 18, color: theme.titleColor),
          ),
          const SizedBox(height: 4),
          Text(
            'Confirm these details before creating the reporting card',
            style: outfitRegular(fontSize: 14, color: theme.bodyColor),
          ),
          const SizedBox(height: 24),

          // Job Reference Box
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: primary.withValues(alpha: 0.2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Job Reference',
                  style: outfitMedium(fontSize: 12, color: theme.bodyColor),
                ),
                const SizedBox(height: 4),
                Text(
                  job.jobReference.isNotEmpty ? job.jobReference : job.jobid,
                  style: outfitBold(fontSize: 16, color: primary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 3 Columns Grid
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildInfoBox(
                  'Job Details',
                  '${job.jobReference}\n${job.scheduledAt != null ? DateFormat('yyyy-MM-dd').format(job.scheduledAt!) : 'No date'}\n£${job.totalAmount.toStringAsFixed(2)}',
                  theme,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildInfoBox(
                  'Customer Details',
                  '${job.customerName}\n${job.customerAddress}',
                  theme,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildInfoBox('Engineer Details', engineerNames, theme),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Ready to create Box
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: const Color(0xFF10B981).withValues(alpha: 0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.check, color: Color(0xFF10B981), size: 18),
                    const SizedBox(width: 8),
                    Text(
                      'Ready to create',
                      style: outfitMedium(
                        fontSize: 15,
                        color: const Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Click "Create Job Card" to start filling out the job card.',
                  style: outfitRegular(
                    fontSize: 13,
                    color: const Color(0xFF059669),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoBox(String title, String content, ThemeConfig theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: outfitMedium(fontSize: 12, color: theme.bodyColor),
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: outfitRegular(fontSize: 14, color: theme.titleColor),
          ),
        ],
      ),
    );
  }

  // ── Bottom Navigation ────────────────────────────────────────────────────

  Widget _buildBottomNav(ThemeConfig theme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardBg,
        border: Border(top: BorderSide(color: theme.dividerColor)),
      ),
      child: Obx(() {
        final step = controller.currentStep.value;
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            OutlinedButton.icon(
              onPressed: controller.prevStep,
              icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 14),
              label: Text(step == 1 ? 'Cancel' : 'Back'),
              style: OutlinedButton.styleFrom(
                foregroundColor: theme.titleColor,
                side: BorderSide(color: theme.dividerColor),
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            ElevatedButton(
              onPressed: controller.nextStep,
              style: ElevatedButton.styleFrom(
                backgroundColor: step == 3 ? const Color(0xFF10B981) : primary,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                elevation: 0,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (step == 3)
                    const Icon(
                      Icons.assignment_outlined,
                      size: 18,
                      color: Colors.white,
                    ),
                  if (step == 3) const SizedBox(width: 8),
                  Text(
                    step == 3 ? 'Create Job Card' : 'Next',
                    style: outfitMedium(fontSize: 15, color: Colors.white),
                  ),
                  if (step < 3) const SizedBox(width: 8),
                  if (step < 3)
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}
